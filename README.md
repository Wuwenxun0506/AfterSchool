# 放学以后 · 新郑实验高中

Godot 4.4.1 三维校园漫游。18 位角色、可选校园 NPC、14 枚纪念章。非官方个人练习作品。启动时会向 GitHub 查询最新正式版，离线可正常游玩。

[下载最新版本](https://github.com/Wuwenxun0506/AfterSchool/releases/latest) · [操作说明](操作说明.txt)

| 平台 | 文件 | 运行 |
|---|---|---|
| Windows x64 | AfterSchool-Windows.zip | 解压后打开 AfterSchool.exe |
| 安卓 ARM64、x86_64 | AfterSchool-Android.apk | 安装后横屏运行。左侧移动，推到底跑，右侧滑动转向 |
| Mac Apple 芯片、Intel | AfterSchool-macOS.zip | 解压后打开 .app。未做 Apple 公证，系统可能拦截 |

![触屏操作预览](preview/touch.png)

三个客户端本地运行，不需要原网站。各平台存档相互独立。更新时在 Releases 下载新版，安卓保留原应用并覆盖安装。仓库和安装包已公开，无需登录即可下载。请尊重同学隐私。

## 从源码运行

安装 Python 3.12、NumPy、Godot 4.4.1 和对应的官方导出模板。在仓库根目录运行以下命令。首次运行以及修改建筑后都要生成 Campus/data。

```sh
python -m pip install numpy
python build.py
godot --headless --path Campus --import
godot --path Campus
```

## 构建

先创建 output 文件夹。Windows、macOS 和 Android 预设在 Campus/export_presets.cfg。安卓需要 JDK 17 和 Android SDK，编辑器中需设置这两项路径。手机端使用 Campus/campus.ttf 子集字体，新增汉字时需补充对应字形。第三方许可在 licenses。

```sh
godot --headless --path Campus --export-release Windows
godot --headless --path Campus --export-release macOS
godot --headless --path Campus --export-release Android
```

安卓预设先导出 unsigned.apk。在原签名电脑以原 Windows 用户设置 ANDROID_HOME 后执行 tools/sign.ps1，生成并验证签名 APK。签名文件位于本机 LocalAppData 下的 AfterSchool-Signing，切勿提交。换机前需安全备份密钥和可恢复的密码，Windows 加密的 XML 不能直接跨机使用。新密钥无法覆盖原应用。发版需递增 Android version/code 和版本号。

可选网页构建使用 Web/build_web.py 和 Web/offline.py。将 GODOT 环境变量设为引擎路径后依次运行，产物仅保存到本地。

测试触屏可运行 godot --path Campus --script res://../tools/touch_test.gd -- touch 。Windows 可执行文件带 -- cast 参数可逐一验证角色。
