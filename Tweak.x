#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <version.h>
#import <dlfcn.h>
#import <sys/stat.h>

@interface SFAirDropDiscoveryController : NSObject
- (BOOL)isTimeLimitedEveryoneMode;
- (NSString *)discoverableModeToString:(NSInteger)mode;
- (void)setDiscoverableMode:(NSInteger)mode;
@end

@interface SDStatusMonitor : NSObject
- (NSString *)discoverableMode;
- (void)setDiscoverableMode:(NSString *)mode;
@end

#define kWantsEveryoneKey CFSTR("AirDropEveryoneAlwaysWantsEveryone")

#ifdef AIRDROPEVERYONEALWAYS_DEBUG
static void ADEALog(NSString *format, ...) NS_FORMAT_FUNCTION(1, 2);
static void ADEALog(NSString *format, ...) {
    va_list args;
    va_start(args, format);
    NSString *message = [[NSString alloc] initWithFormat:format arguments:args];
    va_end(args);

    mkdir("/var/mobile/tmp", 0755);
    NSString *path = [NSString stringWithFormat:@"/var/mobile/tmp/AirDropEveryoneAlways-%@.log",
                      [NSProcessInfo processInfo].processName];
    FILE *file = fopen(path.fileSystemRepresentation, "a");
    // sharingd's sandbox refuses /var/mobile/tmp.
    if (!file) {
        path = [NSTemporaryDirectory() stringByAppendingPathComponent:path.lastPathComponent];
        file = fopen(path.fileSystemRepresentation, "a");
    }
    if (!file) return;
    fprintf(file, "%s [%d] %s\n", [NSDate date].description.UTF8String, getpid(), message.UTF8String);
    fclose(file);
}
#else
#define ADEALog(...) do {} while (0)
#endif

%group Daemon

%hook SDStatusMonitor

- (void)_checkEveryoneModeExpiry {
    SDStatusMonitor *monitor = (SDStatusMonitor *)self;
    // Do not call -discoverableMode directly here: it re-enters this method.
    ADEALog(@"expiry check skipped");

    // Without the jailbreak, stock sharingd falls back to Contacts Only: restore the last choice.
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
            Boolean found = false;
            Boolean wants = CFPreferencesGetAppBooleanValue(kWantsEveryoneKey, CFSTR("com.apple.sharingd"), &found);
            ADEALog(@"restore: key found=%d wants=%d mode=%@", found, wants, [monitor discoverableMode]);
            if (wants) {
                [monitor setDiscoverableMode:@"Everyone"];
                ADEALog(@"restore: done, mode=%@", [monitor discoverableMode]);
            }
        });
    });
}

- (void)_updateEveryoneModeExpiryDateOnChange:(__unused id)mode {
    ADEALog(@"expiry date update skipped, mode=%@", mode);
}

%end

%end

%group Menu

%hook SFAirDropDiscoveryController

- (BOOL)isTimeLimitedEveryoneMode {
    return NO;
}

- (void)setDiscoverableMode:(NSInteger)mode {
    NSString *name = [self discoverableModeToString:mode];
    BOOL everyone = [name isEqualToString:@"Everyone"];
    CFPreferencesSetAppValue(kWantsEveryoneKey, everyone ? kCFBooleanTrue : kCFBooleanFalse, CFSTR("com.apple.sharingd"));
    __unused Boolean saved = CFPreferencesAppSynchronize(CFSTR("com.apple.sharingd"));
    ADEALog(@"menu picked mode=%ld (%@), saved=%d", (long)mode, name, saved);
    %orig;
}

%end

%end

%ctor {
    BOOL isSharingd = [[NSProcessInfo processInfo].processName isEqualToString:@"sharingd"];
    ADEALog(@"loaded, CoreFoundation %.2f", kCFCoreFoundationVersionNumber);

    // iOS 17 honors this preference natively, even without the jailbreak.
    if (IS_IOS_OR_NEWER(iOS_17_0)) {
        if (!isSharingd) return;
        CFPreferencesSetAppValue(CFSTR("OverrideTimeLimitEveryoneMode"), kCFBooleanTrue, CFSTR("com.apple.sharingd"));
        __unused Boolean saved = CFPreferencesAppSynchronize(CFSTR("com.apple.sharingd"));
        ADEALog(@"OverrideTimeLimitEveryoneMode written, saved=%d", saved);
        return;
    }

    if (!isSharingd) {
        __unused void *sharingUI = dlopen("/System/Library/PrivateFrameworks/SharingUI.framework/SharingUI", RTLD_LAZY);
        ADEALog(@"menu hooks: SharingUI=%d class=%d", sharingUI != NULL, %c(SFAirDropDiscoveryController) != nil);
        %init(Menu);
        return;
    }

    Class monitor = %c(SDStatusMonitor);
    if (!monitor ||
        !class_getInstanceMethod(monitor, @selector(_checkEveryoneModeExpiry)) ||
        !class_getInstanceMethod(monitor, @selector(_updateEveryoneModeExpiryDateOnChange:)) ||
        !class_getInstanceMethod(monitor, @selector(discoverableMode)) ||
        !class_getInstanceMethod(monitor, @selector(setDiscoverableMode:))) {
        ADEALog(@"SDStatusMonitor methods unavailable; hooks skipped");
        return;
    }

    %init(Daemon, SDStatusMonitor = monitor);
    ADEALog(@"daemon hooks initialized");
}
