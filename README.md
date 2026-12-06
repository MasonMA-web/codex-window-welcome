# Codex Window Welcome

让原来的 ChatGPT / Codex 图标，多一个属于自己的开场。

macOS 本地启动动画：彩虹色的 **Hello, Mason.** 逐字写入，收拢成蓝紫色 Codex 风格标志，最后以层层扩散的透明波纹，直接露出真实的软件窗口。

![动画预览](docs/preview.gif)

**从官方原图标启动，无需换快捷方式。动画贴着应用窗口播放，跟随移动与缩放，不占满整块屏幕。**

这是非官方的独立后台程序，不修改官方客户端。通过 macOS 的应用启动通知触发，在目标窗口上方绘制临时覆盖层。不是注入客户端，也不是把视频放进软件的网页内容中。

## 安装

需要 macOS 14+、Apple Command Line Tools，以及 bundle ID 为 `com.openai.codex` 的 ChatGPT / Codex 桌面客户端。无 API Key、付费服务或 AI 调用。Intel 可从源码编译，但目前仅在 Apple Silicon 上实机验证。

如果没有编译工具，先运行 `xcode-select --install`，完成系统安装提示。

```bash
git clone https://github.com/MasonMA-web/codex-window-welcome.git
cd codex-window-welcome
bash Scripts/install.sh
```

安装器在 `~/Applications/Mason Welcome.app` 放置程序，并在 `~/Library/LaunchAgents/local.mason.welcome.plist` 注册登录后运行的监听项。无需 sudo。若 macOS 提示允许后台项目，请在系统设置中允许 Mason Welcome。

安装后，**用 ⌘Q 完全退出 ChatGPT / Codex，再点击原来的应用图标打开。** 仅关闭窗口、最小化或切回已经运行的应用不会重播。

菜单栏 **M** 提供当前窗口预览、关闭本次动画和退出监听。退出监听仅停止当前会话；要永久停用请卸载。

```bash
bash Scripts/preview.sh
```

## 卸载

```bash
bash Scripts/uninstall.sh
```

只移除本项目的程序和登录项，保留官方软件、账号和聊天数据。

## 同步音效

默认开启轻量科技音效：文字写入时的电子轻触、标志成形时的清亮提示音，以及透明波纹展开时的空间扫频。程序以 35% 播放音量输出，遵从系统音量和静音设置。

菜单栏 **M → 音效（低音量）** 可以随时开关，选择会在重启后保留。切换应用或停止动画时，声音随画面一起停止。音效结束于 9.31 秒前，避免转场关闭时突然切断。

音效通过本地代码合成，不使用第三方音乐、音效采样或 AI 服务。开发者可运行 `python Scripts/render_sound.py` 重新生成 `Resources/soundtrack.m4a`，再运行视频生成器合入音轨。安装和日常播放仍无需 Python、FFmpeg 或网络。

## 换成你的名字

默认视频写着 “Hello, Mason.”。只安装或播放不需要 Python、FFmpeg 或网络；重新制作视频才需要下列工具：

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements-render.txt
# 安装 FFmpeg，例如使用 Homebrew：brew install ffmpeg
python Scripts/render_intro.py --name Alex
bash Scripts/install.sh
```

重新渲染会替换 `Resources/intro.mp4`。文字使用 macOS 自带 San Francisco 字体。建议使用简短的拉丁字母名字；较长名字可能超出画面。自定义整段视频时，必须保留当前 8.15 秒的透明转场接点，或同步修改 Swift 中的时序。

## 原理与隐私

- `NSWorkspace` 监听目标进程启动；25 秒内等待其可见前台窗口。
- `CGWindowListCopyWindowInfo` 只查询窗口所属进程、层级与位置尺寸，不截屏、不读取聊天文字。
- 无需辅助功能、屏幕录制或 API 权限；实际系统行为可能受 macOS 版本及管理策略影响。
- 不抢键盘焦点、不拦截点击；切换到其他应用或关闭目标窗口会停止动画。
- 前段播放本地视频；结尾切到原生绘图，以真正透明的开口和多层轮廓揭示下面的应用。
- 空闲时依赖系统事件，没有常驻轮询；播放时才按帧刷新。无网络请求，不消耗 Token。

## 已知限制

覆盖层必须等真实窗口出现后才能定位，首次启动可能短暂闪现原界面。启动时序、多窗口、多个显示器、全屏 Space 和系统更新可能影响效果。当前选择前台应用的第一个符合尺寸条件的可见窗口；不是所有窗口布局都已实机验证。后台启动后长时间才切到前台，可能超过 25 秒触发期限。

本项目没有 Apple 开发者公证；推荐在自己的 Mac 上从源码构建，不需要关闭系统安全保护。默认动画末尾的白屏只是视频预览：安装后的运行版本使用透明开口，露出实际软件主题和内容。

## 开发与验证

```bash
bash Scripts/build.sh
# 输出：dist/Mason-Welcome-arm64.zip 或 dist/Mason-Welcome-x86_64.zip
```

构建时会运行冷启动状态机测试，并检查本地签名。`--self-test` 不需要图形会话；已安装程序的 `--probe` 检查目标窗口，`--inspect` 查看本项目覆盖层边界。实际窗口播放已在 macOS / Apple Silicon 测试，尚未覆盖所有硬件与系统版本。

源码：`Sources/Welcome.swift`；可选视频生成器：`Scripts/render_intro.py`；标志轮廓：`Resources/shape.json`。

代码使用 MIT 许可。OpenAI / Codex 品牌素材不在 MIT 授权范围内，详见 [第三方说明](THIRD_PARTY_NOTICES.md)。
