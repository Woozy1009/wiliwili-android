# wiliwili-android

wiliwili 的 Android 移植版本，让 B 站第三方客户端 wiliwili 能在 Android 手机上运行。

## 项目来源

本项目基于 [wiliwili](https://github.com/xfangfang/wiliwili)（yoga 分支）移植，
UI 框架来自 [borealis](https://github.com/XITRIX/borealis)。

感谢原作者 [xfangfang](https://github.com/xfangfang) 及 borealis 作者
[XITRIX](https://github.com/XITRIX) 开源的作品。wiliwili 本身没有 Android
计划，本仓库是社区移植版本。

## 移植内容

- 使用 SDL2 作为窗口与输入层，borealis 渲染界面
- 视频播放使用预编译的 [mpv](https://github.com/jason-yau/mpv-prebuilt)
- 网络请求使用 curl + mbedTLS
- 界面资源在首次启动时从 APK 解包到应用私有目录

## 构建

环境要求：

- JDK 17
- Android SDK（NDK 26.1，CMake 3.22+）
- Gradle 8.7

```sh
# 首次构建前准备 jni 目录（创建到源码的链接）
./app/jni/setup.ps1

# 构建
./gradlew assembleDebug
```

产物位于 `app/build/outputs/apk/debug/`。

## 已知限制

- 仅支持 arm64
- 需要 Android 7.0（API 24）以上

## 许可

GPL-3.0，与上游 wiliwili 一致。