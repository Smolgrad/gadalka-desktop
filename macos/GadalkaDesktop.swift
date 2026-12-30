import AppKit
import Foundation
import UniformTypeIdentifiers
import WebKit

private enum AppConfig {
    static let appName = "Gadalka"
    static let version = "2.14.2"
    static let bundleId = "tv.gadalka.desktop"
    static let homeURL = URL(string: "https://app.gadalka.tv/")!
    static let tarotURL = URL(string: "https://app.gadalka.tv/tarot78/")!
    static let kumalakURL = URL(string: "https://app.gadalka.tv/kumalak/index.html")!
    static let dreamsURL = URL(string: "https://app.gadalka.tv/sonnik/")!
    static let chatURL = URL(string: "https://app.gadalka.tv/chat")!
    static let tvModeURL = URL(string: "https://app.gadalka.tv/tv/")!
    static let privacyURL = URL(string: "https://app.gadalka.tv/privacy.html")!
    static let termsURL = URL(string: "https://app.gadalka.tv/terms.html")!
    static let supportURL = URL(string: "https://app.gadalka.tv/developer/")!
    static let updateFeedURL = URL(string: "https://app.gadalka.tv/downloads/latest-mac.json")!

    static let obsidianColor = NSColor(srgbRed: 8.0 / 255.0, green: 7.0 / 255.0, blue: 11.0 / 255.0, alpha: 1.0)
    static let surfaceColor = NSColor(srgbRed: 18.0 / 255.0, green: 16.0 / 255.0, blue: 24.0 / 255.0, alpha: 1.0)
    static let goldColor = NSColor(srgbRed: 212.0 / 255.0, green: 175.0 / 255.0, blue: 55.0 / 255.0, alpha: 1.0)
    static let textPrimary = NSColor(srgbRed: 244.0 / 255.0, green: 240.0 / 255.0, blue: 232.0 / 255.0, alpha: 1.0)
    static let textMuted = NSColor(srgbRed: 166.0 / 255.0, green: 158.0 / 255.0, blue: 146.0 / 255.0, alpha: 1.0)

    static let allowedInAppHosts: Set<String> = [
        "app.gadalka.tv",
        "api.app.gadalka.tv",
    ]
}

final class OfflineOverlayView: NSView {
    private let titleLabel = NSTextField(labelWithString: "Connection Paused")
    private let subtitleLabel = NSTextField(wrappingLabelWithString: "Gadalka.tv cannot reach the server right now. Check your internet connection and try again.")
    private let detailLabel = NSTextField(labelWithString: "")
    private let retryButton = NSButton(title: "Retry Connection", target: nil, action: nil)
    private let homeButton = NSButton(title: "Open Home", target: nil, action: nil)

    var onRetry: (() -> Void)?
    var onHome: (() -> Void)?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupUI()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }

    private func setupUI() {
        wantsLayer = true
        layer?.backgroundColor = AppConfig.obsidianColor.cgColor

        let card = NSView()
        card.translatesAutoresizingMaskIntoConstraints = false
        card.wantsLayer = true
        card.layer?.backgroundColor = AppConfig.surfaceColor.cgColor
        card.layer?.cornerRadius = 18
        card.layer?.borderWidth = 1
        card.layer?.borderColor = AppConfig.goldColor.withAlphaComponent(0.32).cgColor
        addSubview(card)

        let emblem = NSTextField(labelWithString: "✦")
        emblem.font = NSFont.systemFont(ofSize: 34, weight: .light)
        emblem.textColor = AppConfig.goldColor
        emblem.alignment = .center
        emblem.translatesAutoresizingMaskIntoConstraints = false

        titleLabel.font = NSFont.systemFont(ofSize: 20, weight: .semibold)
        titleLabel.textColor = AppConfig.textPrimary
        titleLabel.alignment = .center
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        subtitleLabel.font = NSFont.systemFont(ofSize: 13.5, weight: .regular)
        subtitleLabel.textColor = AppConfig.textMuted
        subtitleLabel.alignment = .center
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false

        detailLabel.font = NSFont.monospacedSystemFont(ofSize: 11, weight: .regular)
        detailLabel.textColor = AppConfig.textMuted.withAlphaComponent(0.75)
        detailLabel.alignment = .center
        detailLabel.lineBreakMode = .byTruncatingMiddle
        detailLabel.translatesAutoresizingMaskIntoConstraints = false

        retryButton.bezelStyle = .rounded
        retryButton.contentTintColor = AppConfig.goldColor
        retryButton.keyEquivalent = "\r"
        retryButton.target = self
        retryButton.action = #selector(retryTapped)
        retryButton.translatesAutoresizingMaskIntoConstraints = false

        homeButton.bezelStyle = .rounded
        homeButton.target = self
        homeButton.action = #selector(homeTapped)
        homeButton.translatesAutoresizingMaskIntoConstraints = false

        let buttonStack = NSStackView(views: [retryButton, homeButton])
        buttonStack.orientation = .horizontal
        buttonStack.spacing = 12
        buttonStack.translatesAutoresizingMaskIntoConstraints = false

        let stack = NSStackView(views: [emblem, titleLabel, subtitleLabel, detailLabel, buttonStack])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)

        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: centerXAnchor),
            card.centerYAnchor.constraint(equalTo: centerYAnchor),
            card.widthAnchor.constraint(lessThanOrEqualToConstant: 440),
            card.widthAnchor.constraint(greaterThanOrEqualToConstant: 320),
            card.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 24),
            card.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -24),

            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 28),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -28),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 28),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -28),
            subtitleLabel.widthAnchor.constraint(lessThanOrEqualToConstant: 360),
            detailLabel.widthAnchor.constraint(lessThanOrEqualToConstant: 360),
        ])
    }

    func showError(_ message: String) {
        detailLabel.stringValue = message
        detailLabel.isHidden = message.isEmpty
        isHidden = false
    }

    @objc private func retryTapped() {
        onRetry?()
    }

    @objc private func homeTapped() {
        onHome?()
    }
}

final class GadalkaAppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, WKNavigationDelegate, WKUIDelegate {
    private var window: NSWindow!
    private var webView: WKWebView!
    private var progressTrack: NSView!
    private var progressFill: NSView!
    private var progressWidthConstraint: NSLayoutConstraint!
    private var offlineOverlay: OfflineOverlayView!
    private var progressObservation: NSKeyValueObservation?
    private var titleObservation: NSKeyValueObservation?
    private var lastRequestedURL: URL = AppConfig.homeURL

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.appearance = NSAppearance(named: .darkAqua)
        setupMainMenu()
        setupWindow()
        loadURL(AppConfig.homeURL)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            window.makeKeyAndOrderFront(nil)
        }
        return true
    }

    private func setupWindow() {
        let initialRect = NSRect(x: 0, y: 0, width: 1180, height: 820)
        let style: NSWindow.StyleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]

        window = NSWindow(contentRect: initialRect, styleMask: style, backing: .buffered, defer: false)
        window.title = AppConfig.appName
        window.titleVisibility = .visible
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = false
        window.backgroundColor = AppConfig.obsidianColor
        window.appearance = NSAppearance(named: .darkAqua)
        window.minSize = NSSize(width: 420, height: 720)
        window.collectionBehavior = [.fullScreenPrimary]
        window.delegate = self

        let container = NSView(frame: initialRect)
        container.wantsLayer = true
        container.layer?.backgroundColor = AppConfig.obsidianColor.cgColor
        window.contentView = container

        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.applicationNameForUserAgent = "GadalkaDesktop/\(AppConfig.version)"
        config.preferences.javaScriptCanOpenWindowsAutomatically = true
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        config.mediaTypesRequiringUserActionForPlayback = []

        webView = WKWebView(frame: .zero, configuration: config)
        webView.translatesAutoresizingMaskIntoConstraints = false
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.setValue(false, forKey: "drawsBackground")
        container.addSubview(webView)

        progressTrack = NSView()
        progressTrack.translatesAutoresizingMaskIntoConstraints = false
        progressTrack.wantsLayer = true
        progressTrack.layer?.backgroundColor = NSColor.clear.cgColor
        progressTrack.isHidden = true
        container.addSubview(progressTrack)

        progressFill = NSView()
        progressFill.translatesAutoresizingMaskIntoConstraints = false
        progressFill.wantsLayer = true
        progressFill.layer?.backgroundColor = AppConfig.goldColor.cgColor
        progressTrack.addSubview(progressFill)

        offlineOverlay = OfflineOverlayView()
        offlineOverlay.translatesAutoresizingMaskIntoConstraints = false
        offlineOverlay.isHidden = true
        offlineOverlay.onRetry = { [weak self] in
            self?.retryCurrentPage()
        }
        offlineOverlay.onHome = { [weak self] in
            self?.loadURL(AppConfig.homeURL)
        }
        container.addSubview(offlineOverlay)

        progressWidthConstraint = progressFill.widthAnchor.constraint(equalToConstant: 0)

        let safeTop = window.contentLayoutRect.height < window.frame.height
            ? container.safeAreaLayoutGuide.topAnchor
            : container.topAnchor

        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: safeTop),
            webView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: container.bottomAnchor),

            progressTrack.topAnchor.constraint(equalTo: safeTop),
            progressTrack.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            progressTrack.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            progressTrack.heightAnchor.constraint(equalToConstant: 2),

            progressFill.topAnchor.constraint(equalTo: progressTrack.topAnchor),
            progressFill.leadingAnchor.constraint(equalTo: progressTrack.leadingAnchor),
            progressFill.bottomAnchor.constraint(equalTo: progressTrack.bottomAnchor),
            progressWidthConstraint,

            offlineOverlay.topAnchor.constraint(equalTo: safeTop),
            offlineOverlay.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            offlineOverlay.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            offlineOverlay.bottomAnchor.constraint(equalTo: container.bottomAnchor),
        ])

        progressObservation = webView.observe(\.estimatedProgress, options: [.new]) { [weak self] view, _ in
            guard let self = self else { return }
            let progress = view.estimatedProgress
            DispatchQueue.main.async {
                if progress >= 1.0 {
                    self.progressWidthConstraint.constant = self.progressTrack.bounds.width
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                        if self.webView.estimatedProgress >= 1.0 {
                            self.progressTrack.isHidden = true
                            self.progressWidthConstraint.constant = 0
                        }
                    }
                } else {
                    self.progressTrack.isHidden = false
                    self.progressWidthConstraint.constant = max(16, self.progressTrack.bounds.width * CGFloat(progress))
                }
            }
        }

        titleObservation = webView.observe(\.title, options: [.new]) { [weak self] view, _ in
            guard let self = self else { return }
            let raw = (view.title ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            DispatchQueue.main.async {
                self.window.title = raw.isEmpty ? AppConfig.appName : raw
            }
        }

        window.center()
        window.setFrameAutosaveName("GadalkaDesktopMainWindow")
        window.makeKeyAndOrderFront(nil)
    }

    private func setupMainMenu() {
        let mainMenu = NSMenu()

        // 1. Gadalka (App Menu)
        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu(title: AppConfig.appName)
        appMenu.addItem(withTitle: "About \(AppConfig.appName)", action: #selector(showAboutDialog), keyEquivalent: "")
        appMenu.addItem(withTitle: "Check for Updates…", action: #selector(checkForUpdates), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Hide \(AppConfig.appName)", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        let hideOthers = appMenu.addItem(withTitle: "Hide Others", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        hideOthers.keyEquivalentModifierMask = [.command, .option]
        appMenu.addItem(withTitle: "Show All", action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit \(AppConfig.appName)", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        // 2. Edit Menu (standard clipboard & text editing inside WKWebView)
        let editMenuItem = NSMenuItem()
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editMenuItem.submenu = editMenu
        mainMenu.addItem(editMenuItem)

        // 3. View Menu
        let viewMenuItem = NSMenuItem()
        let viewMenu = NSMenu(title: "View")
        viewMenu.addItem(withTitle: "Back", action: #selector(goBack), keyEquivalent: "[")
        viewMenu.addItem(withTitle: "Forward", action: #selector(goForward), keyEquivalent: "]")
        viewMenu.addItem(withTitle: "Reload", action: #selector(reloadPage), keyEquivalent: "r")
        viewMenu.addItem(.separator())
        viewMenu.addItem(withTitle: "Actual Size", action: #selector(zoomReset), keyEquivalent: "0")
        viewMenu.addItem(withTitle: "Zoom In", action: #selector(zoomIn), keyEquivalent: "+")
        viewMenu.addItem(withTitle: "Zoom Out", action: #selector(zoomOut), keyEquivalent: "-")
        viewMenu.addItem(.separator())
        let fullScreenItem = viewMenu.addItem(withTitle: "Toggle Full Screen", action: #selector(NSWindow.toggleFullScreen(_:)), keyEquivalent: "f")
        fullScreenItem.keyEquivalentModifierMask = [.command, .control]
        viewMenuItem.submenu = viewMenu
        mainMenu.addItem(viewMenuItem)

        // 4. Rituals Menu (⌘1..⌘5)
        let ritualsMenuItem = NSMenuItem()
        let ritualsMenu = NSMenu(title: "Rituals")
        let homeItem = ritualsMenu.addItem(withTitle: "Today & Home", action: #selector(openHome), keyEquivalent: "h")
        homeItem.keyEquivalentModifierMask = [.command, .shift]
        ritualsMenu.addItem(.separator())
        ritualsMenu.addItem(withTitle: "Tarot", action: #selector(openTarot), keyEquivalent: "1")
        ritualsMenu.addItem(withTitle: "Kumalak 41", action: #selector(openKumalak), keyEquivalent: "2")
        ritualsMenu.addItem(withTitle: "Dream Journal", action: #selector(openDreams), keyEquivalent: "3")
        ritualsMenu.addItem(withTitle: "Private Chat", action: #selector(openChat), keyEquivalent: "4")
        ritualsMenu.addItem(withTitle: "TV Mode — Evening Sanctuary", action: #selector(openTVMode), keyEquivalent: "5")
        ritualsMenuItem.submenu = ritualsMenu
        mainMenu.addItem(ritualsMenuItem)

        // 5. Window Menu
        let windowMenuItem = NSMenuItem()
        let windowMenu = NSMenu(title: "Window")
        windowMenu.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(withTitle: "Zoom", action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")
        windowMenu.addItem(.separator())
        windowMenu.addItem(withTitle: "Bring All to Front", action: #selector(NSApplication.arrangeInFront(_:)), keyEquivalent: "")
        windowMenuItem.submenu = windowMenu
        mainMenu.addItem(windowMenuItem)
        NSApp.windowsMenu = windowMenu

        // 6. Help Menu
        let helpMenuItem = NSMenuItem()
        let helpMenu = NSMenu(title: "Help")
        helpMenu.addItem(withTitle: "Gadalka.tv Support & Studio", action: #selector(openSupport), keyEquivalent: "")
        helpMenu.addItem(withTitle: "Privacy Policy", action: #selector(openPrivacy), keyEquivalent: "")
        helpMenu.addItem(withTitle: "Terms of Use", action: #selector(openTerms), keyEquivalent: "")
        helpMenuItem.submenu = helpMenu
        mainMenu.addItem(helpMenuItem)
        NSApp.helpMenu = helpMenu

        NSApp.mainMenu = mainMenu
    }

    private func loadURL(_ url: URL) {
        lastRequestedURL = url
        offlineOverlay.isHidden = true
        var request = URLRequest(url: url, cachePolicy: .useProtocolCachePolicy, timeoutInterval: 30)
        request.setValue("GadalkaDesktop/\(AppConfig.version)", forHTTPHeaderField: "X-Gadalka-Client")
        webView.load(request)
    }

    private func retryCurrentPage() {
        offlineOverlay.isHidden = true
        if let current = webView.url, current.scheme == "https" {
            webView.reload()
        } else {
            loadURL(lastRequestedURL)
        }
    }

    // MARK: - Actions

    @objc private func goBack() {
        if webView.canGoBack { webView.goBack() }
    }

    @objc private func goForward() {
        if webView.canGoForward { webView.goForward() }
    }

    @objc private func reloadPage() {
        retryCurrentPage()
    }

    @objc private func zoomIn() {
        webView.pageZoom = min(2.0, webView.pageZoom + 0.1)
    }

    @objc private func zoomOut() {
        webView.pageZoom = max(0.6, webView.pageZoom - 0.1)
    }

    @objc private func zoomReset() {
        webView.pageZoom = 1.0
    }

    @objc private func openHome() { loadURL(AppConfig.homeURL) }
    @objc private func openTarot() { loadURL(AppConfig.tarotURL) }
    @objc private func openKumalak() { loadURL(AppConfig.kumalakURL) }
    @objc private func openDreams() { loadURL(AppConfig.dreamsURL) }
    @objc private func openChat() { loadURL(AppConfig.chatURL) }
    @objc private func openTVMode() { loadURL(AppConfig.tvModeURL) }

    @objc private func openSupport() { NSWorkspace.shared.open(AppConfig.supportURL) }
    @objc private func openPrivacy() { NSWorkspace.shared.open(AppConfig.privacyURL) }
    @objc private func openTerms() { NSWorkspace.shared.open(AppConfig.termsURL) }

    @objc private func showAboutDialog() {
        let alert = NSAlert()
        alert.messageText = "\(AppConfig.appName) for macOS"
        alert.informativeText = "Version \(AppConfig.version)\nCalm daily reflection, Tarot, Kumalak 41, dream journal, and 2027 lunar guide (18+).\n\nhttps://app.gadalka.tv/"
        alert.alertStyle = .informational
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Open Website")
        if alert.runModal() == .alertSecondButtonReturn {
            NSWorkspace.shared.open(AppConfig.homeURL)
        }
    }

    @objc private func checkForUpdates() {
        let task = URLSession.shared.dataTask(with: AppConfig.updateFeedURL) { data, _, error in
            DispatchQueue.main.async {
                let alert = NSAlert()
                if let error = error {
                    alert.messageText = "Update Check Failed"
                    alert.informativeText = error.localizedDescription
                    alert.runModal()
                    return
                }
                guard
                    let data = data,
                    let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                    let latest = obj["version"] as? String
                else {
                    alert.messageText = "Update Check Unavailable"
                    alert.informativeText = "Could not read the latest release metadata."
                    alert.runModal()
                    return
                }

                if latest == AppConfig.version {
                    alert.messageText = "You’re Up to Date"
                    alert.informativeText = "\(AppConfig.appName) \(AppConfig.version) is the latest version."
                    alert.runModal()
                } else {
                    alert.messageText = "Update Available (\(latest))"
                    alert.informativeText = "Version \(latest) is ready to download from Gadalka.tv."
                    alert.addButton(withTitle: "Download Update")
                    alert.addButton(withTitle: "Later")
                    if alert.runModal() == .alertFirstButtonReturn,
                       let urlStr = obj["url"] as? String,
                       let dlURL = URL(string: urlStr) {
                        NSWorkspace.shared.open(dlURL)
                    }
                }
            }
        }
        task.resume()
    }

    // MARK: - WKNavigationDelegate

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }

        if let scheme = url.scheme?.lowercased(), scheme != "http" && scheme != "https" {
            if scheme == "about" || scheme == "blob" || scheme == "data" {
                decisionHandler(.allow)
            } else {
                NSWorkspace.shared.open(url)
                decisionHandler(.cancel)
            }
            return
        }

        if navigationAction.targetFrame == nil {
            if let host = url.host?.lowercased(), AppConfig.allowedInAppHosts.contains(host) {
                webView.load(navigationAction.request)
            } else {
                NSWorkspace.shared.open(url)
            }
            decisionHandler(.cancel)
            return
        }

        if let host = url.host?.lowercased(), !AppConfig.allowedInAppHosts.contains(host),
           navigationAction.navigationType == .linkActivated {
            NSWorkspace.shared.open(url)
            decisionHandler(.cancel)
            return
        }

        if let targetFrame = navigationAction.targetFrame, targetFrame.isMainFrame {
            lastRequestedURL = url
        }
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        offlineOverlay.isHidden = true
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        handleLoadError(error)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        handleLoadError(error)
    }

    private func handleLoadError(_ error: Error) {
        let nsErr = error as NSError
        if nsErr.domain == NSURLErrorDomain && nsErr.code == NSURLErrorCancelled {
            return
        }
        if nsErr.domain == "WebKitErrorDomain" && nsErr.code == 102 {
            return
        }
        offlineOverlay.showError(nsErr.localizedDescription)
    }

    // MARK: - WKUIDelegate

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = navigationAction.request.url {
            if let host = url.host?.lowercased(), AppConfig.allowedInAppHosts.contains(host) {
                webView.load(navigationAction.request)
            } else {
                NSWorkspace.shared.open(url)
            }
        }
        return nil
    }

    func webView(_ webView: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping ([URL]?) -> Void) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = parameters.allowsDirectories
        panel.allowsMultipleSelection = parameters.allowsMultipleSelection
        panel.beginSheetModal(for: window) { response in
            completionHandler(response == .OK ? panel.urls : nil)
        }
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let alert = NSAlert()
        alert.messageText = AppConfig.appName
        alert.informativeText = message
        alert.addButton(withTitle: "OK")
        alert.beginSheetModal(for: window) { _ in completionHandler() }
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let alert = NSAlert()
        alert.messageText = AppConfig.appName
        alert.informativeText = message
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Cancel")
        alert.beginSheetModal(for: window) { response in
            completionHandler(response == .alertFirstButtonReturn)
        }
    }

    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (String?) -> Void) {
        let alert = NSAlert()
        alert.messageText = AppConfig.appName
        alert.informativeText = prompt
        let input = NSTextField(frame: NSRect(x: 0, y: 0, width: 280, height: 24))
        input.stringValue = defaultText ?? ""
        alert.accessoryView = input
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Cancel")
        alert.beginSheetModal(for: window) { response in
            completionHandler(response == .alertFirstButtonReturn ? input.stringValue : nil)
        }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
let delegate = GadalkaAppDelegate()
app.delegate = delegate
app.run()
