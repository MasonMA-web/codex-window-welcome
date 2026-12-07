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

菜单栏 **M → 动画管理…** 打开原生 macOS 管理面板。菜单同时保留当前默认动画预览、音效开关、关闭本次动画和退出监听。退出监听仅停止当前会话；要永久停用请卸载。

```bash
bash Scripts/preview.sh
```

## 动画管理器

![macOS 动画管理面板](docs/manager-preview.png)

**M → 动画管理…** 可以选择两款内置动画：

- **经典彩虹**：原有的彩虹欢迎语与蓝紫标志。
- **透明玻璃**：圆润透明字形、背景折射和柔和共鸣音效。

点击卡片只选择预览对象，不会改变当前默认动画。点击 **窗口内预览** 后，管理面板会暂时收起，选中的动画在真实 ChatGPT / Codex 窗口上播放。点击 **设为默认**，下次从原应用图标重新启动时使用该款。

左侧 **欢迎文字** 可以编辑完整句子，例如 `Welcome Jason`、`Hello, Alex.` 或 `欢迎回来，杰森`，并选择跟随主题、系统默认、圆角、衬线、等宽字体。支持 1–48 个字符，长文字自动缩小以适配窗口。先预览，点击 **保存文字与字体** 后，两款主题都会在下次播放时使用新设置。欢迎语不是固定的 “Hello + 名字” 模板。

面板提供启用开关、音效开关与音量滑块，设置自动保存在本机，并在程序重启后保留。默认仍是经典彩虹，升级不会自动切换风格。管理面板使用系统原生控件，跟随 macOS 浅色 / 深色外观。

已安装后也可从终端打开面板：

```bash
"$HOME/Applications/Mason Welcome.app/Contents/MacOS/MasonWelcome" --settings
```

## 卸载

```bash
bash Scripts/uninstall.sh
```

只移除本项目的程序和登录项，保留官方软件、账号和聊天数据。

## 同步音效

默认开启轻量科技音效：文字写入时的电子轻触、标志成形时的清亮提示音，以及透明波纹展开时的空间扫频。默认以 35% 音量输出，可在管理面板调整，遵从系统音量和静音设置。

菜单栏 **M → 音效（低音量）** 可以随时开关，选择会在重启后保留。切换应用或停止动画时，声音随画面一起停止。音效结束于 9.31 秒前，避免转场关闭时突然切断。

音效通过本地代码合成，不使用第三方音乐、音效采样或 AI 服务。开发者可运行 `python Scripts/render_sound.py` 重新生成 `Resources/soundtrack.m4a`，再运行视频生成器合入音轨。安装和日常播放仍无需 Python、FFmpeg 或网络。

## 换文字与字体，无需命令行

1. 点击菜单栏 **M → 动画管理…**。
2. 左侧进入 **欢迎文字**。
3. 输入整句欢迎语，例如 **Welcome Jason**，再选择字体。
4. 可先点 **窗口内预览**；满意后点 **保存文字与字体**。

![文字与字体编辑](docs/text-editor.png)

文字由 macOS 本机在播放时即时绘制。玻璃主题的背景折射也在本机完成，不需要重新生成视频；日常改字、换字体、预览和播放均不调用 AI，不消耗 Token，也不需要 Python、FFmpeg 或网络。关闭面板或只预览不会保存未确认的修改。

恢复原来的欢迎语时，点击 **恢复默认文字**，再保存。字体使用系统字体及系统回退，不随安装包分发字体文件。

## 可选的开发素材工具

安装和使用管理器不需要这些工具。只有开发者想重制底层视频、音轨或背景模板时，才需要 Python 依赖与 FFmpeg：

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements-render.txt
# 另行安装 FFmpeg，例如 brew install ffmpeg
python Scripts/render_sound.py
python Scripts/render_intro.py --name Mason
python Scripts/make_templates.py
bash Scripts/install.sh
```

`intro-template.mp4` 和 `glass-template.mp4` 只保存背景、声音与后半段标志转场；欢迎文字由原生渲染器覆盖到无字的开头。修改素材时需要同步保留各主题的转场接点与原生绘图时序。

## 原理与隐私

- `NSWorkspace` 监听目标进程启动；25 秒内等待其可见前台窗口。
- `CGWindowListCopyWindowInfo` 只查询窗口所属进程、层级与位置尺寸，不截屏、不读取聊天文字。
- 无需辅助功能、屏幕录制或 API 权限；实际系统行为可能受 macOS 版本及管理策略影响。
- 不抢键盘焦点、不拦截点击；切换到其他应用或关闭目标窗口会停止动画。
- 前段播放本地背景视频并即时绘制欢迎文字；结尾切到原生绘图，以真正透明的开口和多层轮廓揭示下面的应用。
- 空闲时依赖系统事件，没有常驻轮询；播放时才按帧刷新。无网络请求，不消耗 Token。

## 已知限制

覆盖层必须等真实窗口出现后才能定位，首次启动可能短暂闪现原界面。启动时序、多窗口、多个显示器、全屏 Space 和系统更新可能影响效果。当前选择前台应用的第一个符合尺寸条件的可见窗口；不是所有窗口布局都已实机验证。后台启动后长时间才切到前台，可能超过 25 秒触发期限。

本项目没有 Apple 开发者公证；推荐在自己的 Mac 上从源码构建，不需要关闭系统安全保护。默认动画末尾的白屏只是视频预览：安装后的运行版本使用透明开口，露出实际软件主题和内容。

## 开发与验证

```bash
bash Scripts/build.sh
# 输出：dist/Mason-Welcome-arm64.zip 或 dist/Mason-Welcome-x86_64.zip
```

构建时会运行冷启动状态机、设置持久化及无效配置恢复测试，并检查本地签名。`--self-test` 不需要图形会话；已安装程序的 `--probe` 检查目标窗口，`--inspect` 查看本项目覆盖层边界。实际窗口播放已在 macOS / Apple Silicon 测试，尚未覆盖所有硬件与系统版本。

源码：`Sources/Welcome.swift`、`Sources/Manager.swift` 与 `Sources/WelcomeText.swift`；可选视频生成器：`Scripts/render_intro.py`；标志轮廓：`Resources/shape.json`。

代码使用 MIT 许可。OpenAI / Codex 品牌素材不在 MIT 授权范围内，详见 [第三方说明](THIRD_PARTY_NOTICES.md)。
