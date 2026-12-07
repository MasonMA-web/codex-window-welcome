import AppKit
import SwiftUI

/// Built-in styles own their media and reveal timings, keeping previews and cold starts aligned.
enum AnimationStyle: String, CaseIterable, Identifiable {
    case classic, glass
    var id: String { rawValue }
    var title: String { self == .classic ? "经典彩虹" : "透明玻璃" }
    var subtitle: String { self == .classic ? "彩虹写入 · 蓝紫光环" : "圆润字形 · 通透折射" }
    var asset: String { self == .classic ? "intro-template" : "glass-template" }
    var poster: String { self == .classic ? "classic-clean-poster" : "glass-clean-poster" }
    var revealStart: Double { self == .classic ? 8.15 : 8.05 }
    var revealEnd: Double { self == .classic ? 9.36 : 9.40 }
    var background: NSColor {
        self == .classic
            ? NSColor(calibratedRed: 5/255, green: 8/255, blue: 13/255, alpha: 1)
            : NSColor(calibratedRed: 247/255, green: 248/255, blue: 251/255, alpha: 1)
    }
}

final class WelcomePreferences: ObservableObject {
    private let defaults: UserDefaults
    @Published var enabled: Bool { didSet { defaults.set(enabled, forKey: "animationEnabled") } }
    @Published var soundEnabled: Bool { didSet { defaults.set(soundEnabled, forKey: "soundEnabled") } }
    @Published var volume: Double { didSet { defaults.set(volume, forKey: "playbackVolume") } }
    @Published var greeting: String { didSet { defaults.set(greeting, forKey: "welcomeText") } }
    @Published var welcomeFont: WelcomeFont { didSet { defaults.set(welcomeFont.rawValue, forKey: "welcomeFont") } }
    var textSettings: WelcomeTextSettings { WelcomeTextSettings(text: greeting, font: welcomeFont) }
    @Published var selected: AnimationStyle { didSet { defaults.set(selected.rawValue, forKey: "selectedAnimation") } }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: ["animationEnabled": true, "soundEnabled": true,
                                     "playbackVolume": 0.35, "selectedAnimation": "classic", "welcomeText": WelcomeTextSettings.defaultText, "welcomeFont": "theme"])
        let storedText = defaults.string(forKey: "welcomeText") ?? WelcomeTextSettings.defaultText
        greeting = WelcomeTextSettings.valid(storedText) ? WelcomeTextSettings.normalized(storedText) : WelcomeTextSettings.defaultText
        welcomeFont = WelcomeFont(rawValue: defaults.string(forKey: "welcomeFont") ?? "") ?? .theme
        enabled = defaults.bool(forKey: "animationEnabled")
        soundEnabled = defaults.bool(forKey: "soundEnabled")
        let stored = defaults.double(forKey: "playbackVolume")
        volume = stored.isFinite ? min(1, max(0, stored)) : 0.35
        selected = AnimationStyle(rawValue: defaults.string(forKey: "selectedAnimation") ?? "") ?? .classic
    }
}

func testPreferences() {
    let name = "local.mason.welcome.tests.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defer { defaults.removePersistentDomain(forName: name) }
    let original = WelcomePreferences(defaults: defaults)
    precondition(original.selected == .classic && original.enabled && original.soundEnabled)
    original.greeting = "Welcome Jason"
    original.welcomeFont = .rounded
    original.selected = .glass
    original.soundEnabled = false
    original.enabled = false
    original.volume = 0.62
    let restored = WelcomePreferences(defaults: defaults)
    precondition(restored.greeting == "Welcome Jason" && restored.welcomeFont == .rounded)
    precondition(restored.selected == .glass && !restored.soundEnabled && !restored.enabled)
    precondition(abs(restored.volume - 0.62) < 0.0001)
    defaults.set("missing-style", forKey: "selectedAnimation")
    defaults.set(2.0, forKey: "playbackVolume")
    let recovered = WelcomePreferences(defaults: defaults)
    precondition(recovered.selected == .classic && recovered.volume == 1)
    precondition(AnimationStyle.allCases.allSatisfy { $0.revealStart < $0.revealEnd })
    precondition(WelcomeTextSettings.normalized("  Welcome\n Jason  ") == "Welcome Jason")
    precondition(WelcomeTextSettings.valid("欢迎回来，杰森"))
    precondition(!WelcomeTextSettings.valid("  ") && !WelcomeTextSettings.valid(String(repeating: "a", count: 49)))
    defaults.set("", forKey: "welcomeText"); defaults.set("missing-font", forKey: "welcomeFont")
    let textRecovered = WelcomePreferences(defaults: defaults)
    precondition(textRecovered.greeting == WelcomeTextSettings.defaultText && textRecovered.welcomeFont == .theme)
    print("PASS: theme, text, font, sound and volume persist; invalid input and stored settings recover safely")
}

private struct SidebarMaterial: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .sidebar
        view.blendingMode = .behindWindow
        view.state = .followsWindowActiveState
        return view
    }
    func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}

private enum ManagerSection: String, CaseIterable, Identifiable {
    case library = "动画图库", text = "欢迎文字", playback = "播放设置", about = "关于"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .library: return "square.grid.2x2"
        case .text: return "textformat"
        case .playback: return "slider.horizontal.3"
        case .about: return "info.circle"
        }
    }
}

private struct AnimationCard: View {
    let style: AnimationStyle
    let selected: Bool
    let isDefault: Bool
    let textSettings: WelcomeTextSettings
    let choose: () -> Void
    var body: some View {
        Button(action: choose) {
            VStack(alignment: .leading, spacing: 0) {
                if let url = Bundle.main.url(forResource: style.poster, withExtension: "jpg"),
                   let image = NSImage(contentsOf: url) {
                    GeometryReader { geometry in
                        ZStack {
                            Image(nsImage: image).resizable().scaledToFill()
                            TextThumbnail(settings: textSettings, style: style).allowsHitTesting(false)
                        }.frame(width: geometry.size.width, height: 150).clipped()
                    }
                    .frame(height: 150)
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: 11, topTrailingRadius: 11))
                }
                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 6) {
                        Text(style.title).font(.system(size: 14, weight: .semibold))
                        Spacer(minLength: 0)
                        if isDefault {
                            Text("当前默认").font(.system(size: 10, weight: .medium))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 7).padding(.vertical, 3)
                                .background(.quaternary, in: Capsule())
                        }
                    }
                    Text(style.subtitle).font(.system(size: 11)).foregroundStyle(.secondary)
                }.padding(14)
            }
            .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(selected ? Color.accentColor : Color.primary.opacity(0.09), lineWidth: selected ? 2 : 1))
            .overlay(alignment: .topTrailing) {
                if selected {
                    Image(systemName: "checkmark.circle.fill").font(.system(size: 19))
                        .symbolRenderingMode(.palette).foregroundStyle(.white, Color.accentColor)
                        .padding(10)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("选择\(style.title)")
        .accessibilityValue(selected ? "已选中" : "未选中")
    }
}

private struct FontMenu: NSViewRepresentable {
    @Binding var selection: WelcomeFont
    final class Coordinator: NSObject {
        var selection: Binding<WelcomeFont>
        init(_ selection: Binding<WelcomeFont>) { self.selection = selection }
        @objc func changed(_ sender: NSPopUpButton) {
            guard WelcomeFont.allCases.indices.contains(sender.indexOfSelectedItem) else { return }
            selection.wrappedValue = WelcomeFont.allCases[sender.indexOfSelectedItem]
        }
    }
    func makeCoordinator() -> Coordinator { Coordinator($selection) }
    func makeNSView(context: Context) -> NSPopUpButton {
        let menu = NSPopUpButton(frame: .zero, pullsDown: false)
        menu.addItems(withTitles: WelcomeFont.allCases.map(\.title))
        menu.menu?.autoenablesItems = false
        menu.itemArray.forEach { $0.isEnabled = true }
        menu.setAccessibilityLabel("字体选择")
        menu.target = context.coordinator
        menu.action = #selector(Coordinator.changed(_:))
        return menu
    }
    func updateNSView(_ menu: NSPopUpButton, context: Context) {
        context.coordinator.selection = $selection
        menu.selectItem(at: WelcomeFont.allCases.firstIndex(of: selection) ?? 0)
        menu.isEnabled = true
    }
}

private struct TextThumbnail: NSViewRepresentable {
    let settings: WelcomeTextSettings
    let style: AnimationStyle
    func makeNSView(context: Context) -> WelcomeTextView {
        let view = WelcomeTextView(settings: settings, style: style, radii: [])
        view.time = 2.8
        return view
    }
    func updateNSView(_ view: WelcomeTextView, context: Context) {
        view.settings = settings; view.time = 2.8; view.needsDisplay = true
    }
}

private final class ManagerSession: ObservableObject {
    @Published var section: ManagerSection = .library
    @Published var candidate: AnimationStyle
    @Published var didApply = false
    @Published var draftText: String
    @Published var draftFont: WelcomeFont
    @Published var didSaveText = false
    init(preferences: WelcomePreferences) { candidate = preferences.selected; draftText = preferences.greeting; draftFont = preferences.welcomeFont }
}

private struct ManagerView: View {
    @ObservedObject var preferences: WelcomePreferences
    let preview: (AnimationStyle, WelcomeTextSettings?) -> Void
    @ObservedObject private var session: ManagerSession

    init(preferences: WelcomePreferences, openTextEditor: Bool = false, preview: @escaping (AnimationStyle, WelcomeTextSettings?) -> Void) {
        self.preferences = preferences
        self.preview = preview
        session = ManagerSession(preferences: preferences)
        if openTextEditor { session.section = .text }
    }
    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 24) {
                HStack(spacing: 10) {
                    Image(systemName: "sparkles").font(.system(size: 19, weight: .medium))
                        .foregroundStyle(Color.accentColor)
                        .frame(width: 36, height: 36)
                        .background(Color.accentColor.opacity(0.10), in: RoundedRectangle(cornerRadius: 10))
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Welcome").font(.system(size: 15, weight: .semibold))
                        Text("启动动画").font(.system(size: 11)).foregroundStyle(.secondary)
                    }
                }.padding(.top, 10)
                VStack(spacing: 4) {
                    ForEach(ManagerSection.allCases) { item in
                        Button {
                            session.section = item
                        } label: {
                            Label(item.rawValue, systemImage: item.icon)
                                .font(.system(size: 13, weight: session.section == item ? .medium : .regular))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 12).padding(.vertical, 9)
                                .foregroundStyle(session.section == item ? Color.accentColor : Color.primary)
                                .background(session.section == item ? Color.accentColor.opacity(0.11) : Color.clear,
                                            in: RoundedRectangle(cornerRadius: 8))
                        }.buttonStyle(.plain)
                    }
                }
                Spacer()
                HStack(spacing: 7) {
                    Circle().fill(preferences.enabled ? Color.green : Color.secondary.opacity(0.5)).frame(width: 6, height: 6)
                    Text(preferences.enabled ? "已启用启动动画" : "启动动画已暂停")
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                }
                Toggle("启用", isOn: $preferences.enabled).toggleStyle(.switch).controlSize(.small)
                    .font(.system(size: 12))
            }
            .padding(20).frame(width: 166).frame(maxHeight: .infinity)
            .background(SidebarMaterial())
            Divider()
            VStack(alignment: .leading, spacing: 0) {
                switch session.section {
                case .library: library
                case .text: textEditor
                case .playback: playback
                case .about: about
                }
            }
            .padding(28).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Color(nsColor: .windowBackgroundColor))
        }
        .frame(minWidth: 830, minHeight: 570)
    }

    private var library: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 7) {
                Text("为下一次打开，选一点惊喜。")
                    .font(.system(size: 23, weight: .semibold, design: .rounded))
                Text("选择喜欢的动画，在真实窗口中预览，再设为默认。")
                    .font(.system(size: 12)).foregroundStyle(.secondary)
            }
            HStack(spacing: 16) {
                ForEach(AnimationStyle.allCases) { style in
                    AnimationCard(style: style, selected: session.candidate == style,
                                  isDefault: preferences.selected == style, textSettings: preferences.textSettings) {
                        session.candidate = style; session.didApply = false
                    }
                }
            }
            HStack(spacing: 8) {
                Image(systemName: "macwindow").foregroundStyle(.secondary)
                Text("仍从原来的 ChatGPT / Codex 图标启动。")
                    .font(.system(size: 11)).foregroundStyle(.secondary)
            }
            Divider()
            soundControls
            Spacer(minLength: 0)
            HStack(spacing: 12) {
                if session.didApply {
                    Label("下次启动将播放\(preferences.selected.title)", systemImage: "checkmark.circle.fill")
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                } else {
                    Text("默认：\(preferences.selected.title)").font(.system(size: 11)).foregroundStyle(.secondary)
                }
                Spacer()
                Button { preview(session.candidate, nil) } label: { Label("窗口内预览", systemImage: "play.fill") }
                    .controlSize(.large)
                Button {
                    preferences.selected = session.candidate
                    preferences.enabled = true
                    session.didApply = true
                } label: { Text(preferences.selected == session.candidate ? "已设为默认" : "设为默认") }
                    .buttonStyle(.borderedProminent).controlSize(.large)
                    .disabled(preferences.selected == session.candidate)
            }
        }
    }

    private var draftValid: Bool { WelcomeTextSettings.valid(session.draftText) }
    private var draftSettings: WelcomeTextSettings {
        WelcomeTextSettings(text: WelcomeTextSettings.normalized(session.draftText), font: session.draftFont)
    }
    private func saveText() {
        guard draftValid else { return }
        preferences.greeting = draftSettings.text
        preferences.welcomeFont = draftSettings.font
        session.draftText = draftSettings.text
        session.didSaveText = true
    }
    private var textEditor: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("把欢迎语，写成自己的。")
                .font(.system(size: 23, weight: .semibold, design: .rounded))
            Text("整句文字都可以修改，两款主题都会使用保存后的文字与字体。")
                .font(.system(size: 12)).foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 10) {
                TextField("例如 Welcome Jason", text: $session.draftText)
                    .font(.system(size: 19)).textFieldStyle(.roundedBorder)
                    .disableAutocorrection(true).onSubmit { saveText() }
                    .accessibilityLabel("欢迎文字")
                HStack {
                    Text(draftValid ? "支持中文、英文和表情，最多 48 个字符。" : "请输入 1–48 个字符。")
                        .foregroundStyle(draftValid ? Color.secondary : Color.red)
                    Spacer()
                    Text("\(WelcomeTextSettings.normalized(session.draftText).count)/48").monospacedDigit()
                }.font(.system(size: 11)).foregroundStyle(.secondary)
                HStack {
                    Text("字体").font(.system(size: 13))
                    FontMenu(selection: $session.draftFont).frame(width: 180, height: 26)
                    Spacer()
                    Button("恢复默认文字") {
                        session.draftText = WelcomeTextSettings.defaultText
                        session.draftFont = .theme; session.didSaveText = false
                    }
                }
            }
            Picker("预览主题", selection: $session.candidate) {
                ForEach(AnimationStyle.allCases) { style in Text(style.title).tag(style) }
            }.pickerStyle(.segmented).labelsHidden()
            ZStack {
                if let url = Bundle.main.url(forResource: session.candidate.poster, withExtension: "jpg"),
                   let image = NSImage(contentsOf: url) {
                    Image(nsImage: image).resizable().scaledToFill()
                }
                TextThumbnail(settings: draftValid ? draftSettings : WelcomeTextSettings(text: "…", font: session.draftFont), style: session.candidate)
                    .id(session.candidate)
            }.frame(height: 180).clipped()
                .allowsHitTesting(false)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.primary.opacity(0.08)))
            Spacer(minLength: 0)
            HStack {
                Text(session.didSaveText && draftSettings == preferences.textSettings ? "已保存，下次启动生效" : "预览不会保存，满意后再点击保存。")
                    .font(.system(size: 11)).foregroundStyle(.secondary)
                Spacer()
                Button { preview(session.candidate, draftSettings) } label: { Label("窗口内预览", systemImage: "play.fill") }
                    .disabled(!draftValid)
                Button("保存文字与字体") { saveText() }
                    .buttonStyle(.borderedProminent)
                    .disabled(!draftValid || draftSettings == preferences.textSettings)
            }
        }
    }

    private var soundControls: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("音效", systemImage: "speaker.wave.2").font(.system(size: 13, weight: .medium))
                Spacer()
                Toggle("音效", isOn: $preferences.soundEnabled).labelsHidden().toggleStyle(.switch).controlSize(.small)
                    .accessibilityLabel("启用音效")
            }
            HStack(spacing: 12) {
                Image(systemName: "speaker.fill").font(.system(size: 11)).foregroundStyle(.secondary)
                Slider(value: $preferences.volume, in: 0...1)
                    .accessibilityLabel("播放音量")
                    .disabled(!preferences.soundEnabled)
                Text("\(Int((preferences.volume * 100).rounded()))%")
                    .font(.system(size: 11).monospacedDigit()).foregroundStyle(.secondary)
                    .frame(width: 34, alignment: .trailing)
            }
        }
        .padding(16)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.primary.opacity(0.06)))
    }

    private var playback: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("播放设置").font(.system(size: 24, weight: .semibold, design: .rounded))
            GroupBox {
                Toggle("打开 ChatGPT / Codex 时播放动画", isOn: $preferences.enabled)
                    .toggleStyle(.switch).padding(12)
            }
            soundControls
            VStack(alignment: .leading, spacing: 10) {
                Label("只在重新启动应用时播放", systemImage: "arrow.clockwise")
                Label("跟随应用窗口，不占用整个屏幕", systemImage: "macwindow")
                Label("切换到其他应用会停止画面和声音", systemImage: "pause.circle")
            }.font(.system(size: 12)).foregroundStyle(.secondary)
            Text("设置自动保存在本机。暂停动画不会关闭监听，随时可以重新启用。")
                .font(.system(size: 11)).foregroundStyle(.secondary)
            Spacer()
        }
    }

    private var about: some View {
        VStack(alignment: .leading, spacing: 20) {
            Image(systemName: "sparkles.rectangle.stack").font(.system(size: 42, weight: .light))
                .foregroundStyle(Color.accentColor)
            Text("小小的开场，自己的风格。")
                .font(.system(size: 24, weight: .semibold, design: .rounded))
            Text("Welcome 1.3.1 · macOS 启动动画管理器").font(.system(size: 13))
            Text("完全本地运行，不调用 AI，不消耗 Token。\n通过临时窗口覆盖层呈现动画，不修改官方客户端，不读取聊天内容。")
                .font(.system(size: 13)).foregroundStyle(.secondary).lineSpacing(6)
            Link("查看开源项目 ↗", destination: URL(string: "https://github.com/MasonMA-web/codex-window-welcome")!)
                .font(.system(size: 13))
            Text("独立的非官方项目，与 OpenAI 或 Apple 无隶属关系。")
                .font(.system(size: 11)).foregroundStyle(.secondary)
            Spacer()
        }
    }
}

final class ManagerWindowController: NSWindowController {
    init(preferences: WelcomePreferences, openTextEditor: Bool = false, preview: @escaping (AnimationStyle, WelcomeTextSettings?) -> Void) {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 860, height: 590),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable],
                              backing: .buffered, defer: false)
        window.title = "启动动画"
        window.titlebarAppearsTransparent = true
        window.toolbarStyle = .unified
        window.minSize = NSSize(width: 830, height: 590)
        window.contentViewController = NSHostingController(rootView: ManagerView(preferences: preferences, openTextEditor: openTextEditor, preview: preview))
        window.isReleasedWhenClosed = false
        window.center()
        super.init(window: window)
    }
    required init?(coder: NSCoder) { fatalError() }
    /// Integration check against the actual hosted native control, not just saved settings.
    func verifyFontMenu() -> Bool {
        guard let root = window?.contentView else { return false }
        func find(_ view: NSView) -> NSPopUpButton? {
            if let popup = view as? NSPopUpButton, popup.accessibilityLabel() == "字体选择" { return popup }
            for child in view.subviews { if let result = find(child) { return result } }
            return nil
        }
        guard let popup = find(root), let coordinator = popup.target as? FontMenu.Coordinator else {
            print("FAIL: native font popup not found"); return false
        }
        let center = popup.convert(NSPoint(x: popup.bounds.midX, y: popup.bounds.midY), to: root.superview)
        let hit = root.hitTest(center)
        let receivesClicks = hit === popup || hit?.isDescendant(of: popup) == true
        let original = coordinator.selection.wrappedValue
        let index = WelcomeFont.allCases.firstIndex(of: .serif)!
        popup.selectItem(at: index)
        _ = popup.sendAction(popup.action, to: popup.target)
        let changesSelection = coordinator.selection.wrappedValue == .serif
        popup.selectItem(at: WelcomeFont.allCases.firstIndex(of: original)!)
        _ = popup.sendAction(popup.action, to: popup.target)
        print("Native font popup: enabled=\(popup.isEnabled), receivesClicks=\(receivesClicks), selectionUpdates=\(changesSelection)")
        return popup.isEnabled && receivesClicks && changesSelection
    }
    func present() {
        showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}
