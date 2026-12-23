# Keep Awake

[中文](README.md) · [English](README.en.md)

macOS 菜单栏应用。盖子开着时，开始一段有上限的「保持清醒」：屏幕仍可按系统设置变暗、睡眠、锁屏，系统不因空闲进入睡眠。时间到了、手动结束、退出或崩溃后，防休眠随之解除。

适合在本机跑 AI 任务时，人离开电脑也不希望机器因为空闲睡着。

合上盖子并且不插电，不在这个版本的能力里。机器如果因此睡着，唤醒后不会再显示「保持清醒」。

官网：https://fft-fft.github.io/keep-awake-for-ai/

## 下载安装

当前版本 1.1.2，需要 macOS 14 或更新。安装包同时支持 Apple Silicon 和 Intel。

- 安装文件：https://github.com/fft-fft/keep-awake-for-ai/releases/download/v1.1.2/KeepAwake-1.1.2.dmg
- 全部版本：https://github.com/fft-fft/keep-awake-for-ai/releases

1. 下载并打开 `KeepAwake-1.1.2.dmg`
2. 把 `KeepAwake.app` 拖到「应用程序」
3. 打开 Keep Awake。它只出现在屏幕顶部菜单栏，没有 Dock 图标

这一版是临时签名，没有经过 Apple 公证。如果系统提示无法打开，请在访达里右键 `KeepAwake.app`，选择「打开」，再确认一次。

SHA-256：`2c2c374782704e103bf2646a368b006c0e22405e7d4f303a5dffd283630e6620`

## 使用

点菜单栏图标，选择 30 分钟、1 小时、2 小时、4 小时，或自定义时长、直到某个钟点、直到我关掉。会话进行中可以打开「屏幕保持常亮」，也可以随时结束保持。

「直到我关掉」仍会遵守电量下限，默认 20%。登录时启动默认关闭。即便打开，登录后也只留在菜单栏，不会自己开始会话。

打开面板后，第一屏顶部标签右侧可以直接在中文和 English 之间切换。菜单栏、会话、设置、关于和通知都会跟着变。

关于页可以打开此仓库，以及开发者「我叫方方土」的主页。

## 从源码构建

需要 macOS 14 或更新，以及 Xcode Command Line Tools。

```bash
make
open KeepAwake.app
```

`make check` 会跑会话文案测试，并确认空闲睡眠断言可以创建后立刻释放。

打安装包：

```bash
make dmg
```

生成的文件在 `dist/KeepAwake-1.1.2.dmg`。

## 反馈

- GitHub：https://github.com/fft-fft/keep-awake-for-ai
- X：https://x.com/iamfft
- 抖音：https://www.douyin.com/user/MS4wLjABAAAAId0pvgraUL2MkjsNdGXAzYONcGzvJ6MpXg0lkh5bubf3KAMJL7e52Cpavz5F6gox
- 小红书：https://www.xiaohongshu.com/user/profile/6ae72f94000000000c02f002

全平台账号：我叫方方土

## 许可证

以 [MIT License](LICENSE) 发布。
