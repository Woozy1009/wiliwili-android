# 构建说明（wiliwili-android）

## 目录结构

C++ 源码位于项目内 `src\`，通过 `app/jni/` 下的 junction 链接进构建：

```
wiliwili-android\
├── src\                    ← C++ 源码（构建必需，勿删/勿移动；不进 git）
│   ├── wiliwili\           ← wiliwili 主仓库（yoga 分支 + 移植补丁）
│   ├── borealis\           ← borealis UI 框架（wiliwili 分支 + 移植补丁）
│   ├── curl\               ← curl 8.10.1（源码编译）
│   ├── mbedtls36\          ← mbedTLS 3.6.4（源码编译）
│   └── mpv32\              ← 32 位 libmpv 下载缓存
├── app\
│   ├── jni\
│   │   ├── SDL\            → junction 到 src\borealis\library\lib\extern\SDL
│   │   ├── borealis\       → junction 到 src\borealis
│   │   ├── wiliwili\       → junction 到 src\wiliwili
│   │   └── mpv-prebuilt\   ← libmpv 预编译（arm64 + armv7，入库）
│   └── src\                ← Android 工程（Java/XML/资源，入库）
└── tools 依赖（项目外）：
    D:\DSH\tools\android-sdk   ← SDK/NDK（local.properties 指向）
    D:\DSH\tools\gradle-dist   ← Gradle 8.7
```

**清理工作区时：`src\`、`tools\`、本项目目录必须保留。**
junction 失效时用 `app\jni\setup.ps1` 重建。

## 构建环境

- JDK 17：`C:\Program Files\Microsoft\jdk-17.0.21.103-hotspot`
- Android SDK/NDK：`D:\DSH\tools\android-sdk`（NDK 26.1.10909125，CMake 3.30.4）
- Gradle 8.7：`D:\DSH\tools\gradle-dist\gradle-8.7`

## 构建命令

```powershell
$env:JAVA_HOME='C:\Program Files\Microsoft\jdk-17.0.21.103-hotspot'
$env:Path="$env:JAVA_HOME\bin;$env:Path"
$env:TEMP='D:\DSH\tmp'; $env:TMP='D:\DSH\tmp'   # adb/gradle 需要可写 TEMP
cd D:\DSH\wiliwili-android
D:\DSH\tools\gradle-dist\gradle-8.7\bin\gradle.bat assembleDebug --no-daemon
```

- 全量重编约 6-10 分钟（双架构），增量约 20 秒
- 产物：`app\build\outputs\apk\debug\app-debug.apk`（arm64 + armv7）
- 强制全量：删除 `app\.cxx\` 后重建

## 注意事项

- GitHub 直连不稳定：git 操作需 `-c http.sslBackend=openssl` + 重试循环
- 发布：`gh release upload v1.6.0-android <apk> --clobber`（版本号不变，直接覆盖）
- 应用内检查更新指向本仓库 releases（`config_helper.hpp` 的 RELEASE_API，仅 ANDROID 分支）
- `src\` 不进 git（.gitignore 已排除）；`fetch-repo.ps1`/`fetch-submodules.ps1` 仅在需要重新拉取上游源码时使用