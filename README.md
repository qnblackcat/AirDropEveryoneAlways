# AirDropEveryoneAlways

Keeps AirDrop on **Everyone** instead of falling back to Contacts Only after 10 minutes, and shows plain **"Everyone"** in the menus.

- **iOS 16**: Everyone is turned back on after you re-jailbreak, if it was your last choice. Pick **Everyone** once after installing so the tweak remembers it.
- **iOS 17**: uses a preference that iOS reads by itself, so it should stay on even without the jailbreak.

The idea comes from [Nugget](https://github.com/leminlimez/Nugget).

## Build

<details>
<summary>Build instructions</summary>

Build with Theos (roothide fork).

```sh
make clean package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless
make clean package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=roothide
```

</details>

## License

AirDropEveryoneAlways is licensed under the MIT License. See [LICENSE](LICENSE).

© 2026 Qn (Đạt Nguyễn)
