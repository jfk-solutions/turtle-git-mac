// SPDX-License-Identifier: GPL-2.0-or-later
import AppKit

/// Reconnect the separate askpass process to the app that owns the Git progress window.
@MainActor final class GitAskpassPresentation: NSObject {
    private let application: NSApplication
    private let ownerApplication: URL?
    private weak var window: NSWindow?

    init(application: NSApplication, ownerApplication: URL?) {
        self.application = application
        self.ownerApplication = ownerApplication?.resolvingSymlinksInPath()
        super.init()
        application.mainMenu = Self.editMenu()
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(frontmostApplicationChanged(_:)),
            name: NSWorkspace.didActivateApplicationNotification, object: nil
        )
    }

    static func editMenu() -> NSMenu {
        let main = NSMenu()
        let application = NSMenuItem()
        main.addItem(application)
        main.setSubmenu(NSMenu(), for: application)
        let edit = NSMenu(title: "Edit")
        let item = NSMenuItem(title: "Edit", action: nil, keyEquivalent: "")
        main.addItem(item)
        main.setSubmenu(edit, for: item)
        // Nil targets let AppKit send the standard actions to the active editor.
        edit.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        edit.addItem(.separator())
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        return main
    }

    func show(_ controller: NSWindowController) {
        guard let window = controller.window else { return }
        self.window = window
        let frontmost = NSWorkspace.shared.frontmostApplication
        let ownerIsActive = isOwner(frontmost?.bundleURL)
        window.level = ownerIsActive ? .floating : .normal
        if ownerIsActive || ownerApplication == nil || application.isActive {
            controller.showWindow(nil)
            focus(window)
        } else {
            // A background Git request must wait without interrupting another app.
            window.orderBack(nil)
        }
    }

    func isOwner(_ url: URL?) -> Bool {
        guard let ownerApplication, let url else { return false }
        return url.resolvingSymlinksInPath() == ownerApplication
    }

    @objc private func frontmostApplicationChanged(_ notification: Notification) {
        guard let window, window.isVisible else { return }
        if application.isActive {
            if ownerApplication != nil { window.level = .floating }
        } else if isOwner(NSWorkspace.shared.frontmostApplication?.bundleURL) {
            window.level = .floating
            window.orderFrontRegardless()
            focus(window)
        } else {
            window.level = .normal
        }
    }

    private func focus(_ window: NSWindow) {
        application.activate(ignoringOtherApps: true)
        // Preserve the focus of a certificate/file sheet already attached to the prompt.
        var target = window
        while let sheet = target.attachedSheet { target = sheet }
        target.makeKeyAndOrderFront(nil)
    }
}

@MainActor private final class GitAskpassNativeWindow: NSWindow {
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.keyCode == 53, event.modifierFlags.intersection([.command,.option,.shift,.control]).isEmpty {
            performClose(nil); return true
        }
        #if DEBUG
        let flags = event.modifierFlags.intersection([.command,.option,.shift,.control])
        if flags == [.command,.option,.shift], event.charactersIgnoringModifiers?.lowercased() == "s",
           Bundle.main.bundleIdentifier?.hasPrefix("org.turtlegit.macos.documentation-preview") == true {
            DocumentationCapture.saveWindow(); return true
        }
        #endif
        return super.performKeyEquivalent(with: event)
    }
}

@MainActor final class GitAskpassWindowController: NSWindowController, NSWindowDelegate {
    let prompt: GitAskpassPrompt
    let field: NSTextField
    let accept = NSButton(title: "OK", target: nil, action: nil)
    let cancel = NSButton(title: "Cancel", target: nil, action: nil)
    private var response: ((String?) -> Void)?
    private(set) var finished = false
    init(prompt: GitAskpassPrompt, icon: NSImage? = nil, response: @escaping (String?) -> Void) {
        self.prompt = prompt; self.response = response
        field = prompt.secret ? NSSecureTextField() : NSTextField()
        let window = GitAskpassNativeWindow(contentRect: .init(x: 0, y: 0, width: 520, height: 170), styleMask: [.titled,.closable,.resizable], backing: .buffered, defer: false)
        window.title = "Authentication – TurtleGit"; window.isReleasedWhenClosed = false
        super.init(window: window); window.delegate = self
        let label = NSTextField(wrappingLabelWithString: prompt.text)
        label.isSelectable = true
        label.setAccessibilityLabel("Git authentication request")
        field.setAccessibilityLabel(prompt.confirmation ? "Host fingerprint or confirmation response" : prompt.secret ? "Password or authentication response" : "Username")
        accept.target = self; accept.action = #selector(submit); accept.bezelStyle = .rounded; accept.keyEquivalent = "\r"
        cancel.target = self; cancel.action = #selector(abort); cancel.bezelStyle = .rounded; cancel.keyEquivalent = "\u{1b}"
        if prompt.confirmation {
            accept.title = "Continue"; accept.keyEquivalent = ""
            field.placeholderString = "Optional fingerprint or yes/no response"
        }
        let buttons = NSStackView(views: [NSView(),accept,cancel]); buttons.orientation = .horizontal; buttons.spacing = 8
        var views: [NSView] = [label,field,buttons]
        if prompt.notification { views = [label,buttons]; accept.isHidden = true }
        if let icon {
            let image = NSImageView(image: icon); image.setContentHuggingPriority(.required, for: .horizontal)
            let header = NSStackView(views: [image,label]); header.orientation = .horizontal; header.spacing = 12
            NSLayoutConstraint.activate([image.widthAnchor.constraint(equalToConstant: 32),image.heightAnchor.constraint(equalToConstant: 32)])
            views[0] = header
        }
        let stack = NSStackView(views: views); stack.orientation = .vertical; stack.alignment = .leading; stack.spacing = 14; stack.translatesAutoresizingMaskIntoConstraints = false
        let content = NSView(); content.addSubview(stack); window.contentView = content
        NSLayoutConstraint.activate([stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 16),stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -16),stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 16),stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -16),buttons.widthAnchor.constraint(equalTo: stack.widthAnchor),views[0].widthAnchor.constraint(equalTo: stack.widthAnchor)])
        if !prompt.notification { field.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true }
        let width: CGFloat = icon == nil ? 488 : 444
        let bounds = (prompt.text as NSString).boundingRect(with: .init(width: width, height: 1000), options: [.usesLineFragmentOrigin], attributes: [.font: label.font ?? NSFont.systemFont(ofSize: 13)])
        window.setContentSize(.init(width: 520, height: max(170, min(600, ceil(bounds.height) + 110))))
        window.contentMinSize = .init(width: 460, height: 170)
        window.initialFirstResponder = prompt.notification || prompt.confirmation ? cancel : field
        window.defaultButtonCell = (prompt.confirmation || prompt.notification ? cancel : accept).cell as? NSButtonCell
        window.center()
    }
    @objc func submit() {
        guard !finished, !prompt.notification else { return }
        let response = field.currentEditor()?.string ?? field.stringValue
        let value = prompt.confirmation && response.isEmpty ? "yes" : response
        guard prompt.accepts(value) else { return }
        finish(value)
    }
    @objc func abort() { finish(nil) }
    private func finish(_ value: String?) {
        guard !finished else { return }; finished = true
        field.stringValue = ""; field.isEnabled = false; accept.isEnabled = false; cancel.isEnabled = false
        let callback = response; response = nil; close(); callback?(value)
    }
    func windowWillClose(_ notification: Notification) { if !finished { finish(nil) } }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }
}
