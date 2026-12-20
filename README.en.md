# Keep Awake

[中文](README.md) · [English](README.en.md)

A macOS menu bar app. With the lid open, start a time-limited Keep Awake session: the display can still dim, sleep, and lock with your system settings, and the Mac does not go to sleep just because it is idle. When time is up, you stop the session, you quit, or the app crashes, the sleep prevention is released.

Use it when you run AI work on this Mac and do not want the machine to fall asleep after you walk away.

Closing the lid while unplugged is outside this version. If the Mac sleeps because of that, it will not still show Keep Awake after wake.

Website: https://fft-fft.github.io/keep-awake-for-ai/

## Download and install

The current version is 1.1.1 and needs macOS 14 or later. The installer supports both Apple Silicon and Intel.

- Installer: https://github.com/fft-fft/keep-awake-for-ai/releases/download/v1.1.1/KeepAwake-1.1.1.dmg
- All releases: https://github.com/fft-fft/keep-awake-for-ai/releases

1. Download and open `KeepAwake-1.1.1.dmg`
2. Drag `KeepAwake.app` into Applications
3. Open Keep Awake. It appears only in the menu bar at the top of the screen, with no Dock icon

This build is temporarily signed and is not notarized by Apple. If macOS says it cannot be opened, right-click `KeepAwake.app` in Finder, choose Open, and confirm once more.

SHA-256: `7125e37c258a14828a92bed6d5187c31d8685fee2be2cd05ad2a7ce25d42da49`

## Use

Click the menu bar icon and choose 30 minutes, 1 hour, 2 hours, 4 hours, a custom duration, until a clock time, or until you stop. While a session is running you can turn on Keep display on, or stop the session at any time.

Until I stop still respects the battery floor, 20% by default. Launch at login is off by default. Even when it is on, Keep Awake only stays in the menu bar after login and does not start a session by itself.

The first screen after opening the panel has 中文 and English at the top, to the right of the tabs. The menu bar, Session, Settings, About, and notifications all follow that choice.

About can open this repository and the developer profiles for 我叫方方土.

## Build from source

You need macOS 14 or later, and the Xcode Command Line Tools.

```bash
make
open KeepAwake.app
```

`make check` runs the session copy tests and confirms that idle-sleep assertions can be created and released immediately.

To build the installer:

```bash
make dmg
```

The file is written to `dist/KeepAwake-1.1.1.dmg`.

## Feedback

- GitHub: https://github.com/fft-fft/keep-awake-for-ai
- X: https://x.com/iamfft
- Douyin: https://www.douyin.com/user/MS4wLjABAAAAId0pvgraUL2MkjsNdGXAzYONcGzvJ6MpXg0lkh5bubf3KAMJL7e52Cpavz5F6gox
- Xiaohongshu: https://www.xiaohongshu.com/user/profile/6ae72f94000000000c02f002

Same name on every platform: 我叫方方土

## License

Released under the [MIT License](LICENSE).
