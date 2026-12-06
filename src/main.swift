import Cocoa
import WebKit

struct UndoEntry {
    let originalURL: URL
    let trashedURL: URL
    let name: String
    let bytes: Int64
}

protocol HoopDropDelegate: AnyObject {
    func hoopDragUpdated(active: Bool, count: Int, x: Double, y: Double, previewLabels: [String])
    func hoopFilesDropped(urls: [URL], x: Double, y: Double)
}

final class HoopWebView: WKWebView {
    weak var dropDelegate: HoopDropDelegate?

    override var mouseDownCanMoveWindow: Bool { true }

    override init(frame: CGRect, configuration: WKWebViewConfiguration) {
        super.init(frame: frame, configuration: configuration)
        registerForDraggedTypes([.fileURL])
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        registerForDraggedTypes([.fileURL])
    }

    private func extractURLs(_ sender: NSDraggingInfo) -> [URL] {
        let pb = sender.draggingPasteboard
        if let objs = pb.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL], !objs.isEmpty {
            return objs
        }
        return []
    }

    private func cssPoint(from sender: NSDraggingInfo) -> (Double, Double) {
        let pt = convert(sender.draggingLocation, from: nil)
        return (Double(pt.x), Double(bounds.height - pt.y))
    }

    private func previewLabels(from urls: [URL]) -> [String] {
        return urls.prefix(4).map { url in
            let ext = url.pathExtension.uppercased()
            if !ext.isEmpty { return String(ext.prefix(5)) }
            var isDir: ObjCBool = false
            if FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue {
                return "DIR"
            }
            return "FILE"
        }
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        let urls = extractURLs(sender)
        guard !urls.isEmpty else { return [] }
        let (x, y) = cssPoint(from: sender)
        dropDelegate?.hoopDragUpdated(active: true, count: urls.count, x: x, y: y, previewLabels: previewLabels(from: urls))
        return .move
    }

    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        let urls = extractURLs(sender)
        guard !urls.isEmpty else { return [] }
        let (x, y) = cssPoint(from: sender)
        dropDelegate?.hoopDragUpdated(active: true, count: urls.count, x: x, y: y, previewLabels: previewLabels(from: urls))
        return .move
    }

    override func draggingExited(_ sender: NSDraggingInfo?) {
        dropDelegate?.hoopDragUpdated(active: false, count: 0, x: 0, y: 0, previewLabels: [])
    }

    override func prepareForDragOperation(_ sender: NSDraggingInfo) -> Bool {
        return !extractURLs(sender).isEmpty
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        let urls = extractURLs(sender)
        guard !urls.isEmpty else { return false }
        let (x, y) = cssPoint(from: sender)
        dropDelegate?.hoopDragUpdated(active: false, count: 0, x: x, y: y, previewLabels: [])
        dropDelegate?.hoopFilesDropped(urls: urls, x: x, y: y)
        return true
    }

    override func concludeDragOperation(_ sender: NSDraggingInfo?) {
        dropDelegate?.hoopDragUpdated(active: false, count: 0, x: 0, y: 0, previewLabels: [])
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, WKScriptMessageHandler, HoopDropDelegate {
    private var window: NSWindow!
    private var webView: HoopWebView!
    private var statusItem: NSStatusItem!
    private var pinMenuItem: NSMenuItem!
    private var isPinned = true
    private var isReady = false
    private var pendingDropURLs: [URL] = []

    private var trashedCount: Int {
        get { UserDefaults.standard.integer(forKey: "trashHoopCount") }
        set { UserDefaults.standard.set(newValue, forKey: "trashHoopCount") }
    }
    private var freedBytes: Int64 {
        get { Int64(UserDefaults.standard.integer(forKey: "trashHoopFreedBytes")) }
        set { UserDefaults.standard.set(Int(min(newValue, Int64(Int.max))), forKey: "trashHoopFreedBytes") }
    }
    private var undoStack: [UndoEntry] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        setupMainMenu()
        setupStatusBar()
        setupWindow()
        loadUI()
        // Default pinned on top so Desktop files can be effortlessly tossed in!
        setPinned(true)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showWindow()
        return true
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        let fileURLs = urls.filter { $0.isFileURL }
        guard !fileURLs.isEmpty else { return }
        showWindow()
        if isReady {
            hoopFilesDropped(urls: fileURLs, x: Double(webView.bounds.width) * 0.5, y: Double(webView.bounds.height) * 0.78)
        } else {
            pendingDropURLs.append(contentsOf: fileURLs)
        }
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        window.orderOut(nil)
        return false
    }

    private func setupMainMenu() {
        let mainMenu = NSMenu()
        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "撤回上次清理", action: #selector(menuUndo), keyEquivalent: "z")
        appMenu.addItem(withTitle: "切换桌面浮窗置顶", action: #selector(menuTogglePin), keyEquivalent: "t")
        appMenu.addItem(withTitle: "在访达中打开废纸篓", action: #selector(menuOpenTrash), keyEquivalent: "o")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "隐藏窗口", action: #selector(menuHide), keyEquivalent: "w")
        appMenu.addItem(withTitle: "退出 Trash Hoop", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appMenuItem.submenu = appMenu
        NSApp.mainMenu = mainMenu
    }

    private func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        updateStatusBarTitle()

        let menu = NSMenu()
        let toggleItem = NSMenuItem(title: "显示 / 隐藏 垃圾投篮", action: #selector(menuToggleWindow), keyEquivalent: "")
        toggleItem.target = self
        menu.addItem(toggleItem)

        pinMenuItem = NSMenuItem(title: "始终置顶 (方便桌面拖拽)", action: #selector(menuTogglePin), keyEquivalent: "")
        pinMenuItem.target = self
        pinMenuItem.state = .on
        menu.addItem(pinMenuItem)

        let undoItem = NSMenuItem(title: "撤回上次扔进的文件", action: #selector(menuUndo), keyEquivalent: "")
        undoItem.target = self
        menu.addItem(undoItem)

        let openTrashItem = NSMenuItem(title: "在访达中打开废纸篓", action: #selector(menuOpenTrash), keyEquivalent: "")
        openTrashItem.target = self
        menu.addItem(openTrashItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "退出 Trash Hoop", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    private func updateStatusBarTitle() {
        if let btn = statusItem?.button {
            btn.title = "🏀 \(trashedCount)"
            btn.font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .semibold)
            btn.toolTip = "Trash Hoop · 已投篮清理 \(trashedCount) 个文件"
        }
    }

    private func setupWindow() {
        let width: CGFloat = 448
        let height: CGFloat = 656
        let screenFrame = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        // Position comfortably left of right-edge widgets so it doesn't overlap Antigravity Quota
        let originX = max(screenFrame.minX + 36, screenFrame.midX - width / 2)
        let originY = max(screenFrame.minY + 40, screenFrame.midY - height / 2)
        let rect = NSRect(x: originX, y: originY, width: width, height: height)

        window = NSWindow(
            contentRect: rect,
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.delegate = self
        window.title = "Trash Hoop"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.minSize = NSSize(width: 370, height: 560)
        window.maxSize = NSSize(width: 640, height: 860)
        window.backgroundColor = NSColor(srgbRed: 0.969, green: 0.973, blue: 0.980, alpha: 1.0)
        window.appearance = NSAppearance(named: .aqua)
        window.isReleasedWhenClosed = false

        let config = WKWebViewConfiguration()
        config.userContentController.add(self, name: "hoop")

        webView = HoopWebView(frame: window.contentView!.bounds, configuration: config)
        webView.autoresizingMask = [.width, .height]
        webView.setValue(false, forKey: "drawsBackground")
        webView.dropDelegate = self
        window.contentView?.addSubview(webView)

        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func loadUI() {
        if let url = Bundle.main.url(forResource: "index", withExtension: "html") {
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }
    }

    private func showWindow() {
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func menuToggleWindow() {
        if window.isVisible && NSApp.isActive {
            window.orderOut(nil)
        } else {
            showWindow()
        }
    }

    @objc private func menuHide() {
        window.orderOut(nil)
    }

    @objc private func menuTogglePin() {
        setPinned(!isPinned)
    }

    @objc private func menuUndo() {
        undoLastTrash()
    }

    @objc private func menuOpenTrash() {
        let trashURL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".Trash")
        NSWorkspace.shared.open(trashURL)
    }

    private func setPinned(_ pinned: Bool) {
        isPinned = pinned
        window.level = pinned ? .floating : .normal
        window.collectionBehavior = pinned ? [.canJoinAllSpaces, .fullScreenAuxiliary] : []
        pinMenuItem?.state = pinned ? .on : .off
        pushEvent("pin", payload: ["pinned": pinned])
    }

    private func setTheme(_ theme: String) {
        let isDark = (theme == "dark")
        window.appearance = NSAppearance(named: isDark ? .darkAqua : .aqua)
        window.backgroundColor = isDark
            ? NSColor(srgbRed: 0.067, green: 0.075, blue: 0.094, alpha: 1.0)
            : NSColor(srgbRed: 0.969, green: 0.973, blue: 0.980, alpha: 1.0)
    }

    private func pushEvent(_ type: String, payload: [String: Any]) {
        var wrapper = payload
        wrapper["type"] = type
        guard let data = try? JSONSerialization.data(withJSONObject: wrapper) else { return }
        let b64 = data.base64EncodedString()
        DispatchQueue.main.async { [weak self] in
            self?.webView?.evaluateJavaScript("window.__onNativeEventBase64 && window.__onNativeEventBase64('\(b64)');", completionHandler: nil)
        }
    }

    // MARK: - Drag & Drop Delegate
    func hoopDragUpdated(active: Bool, count: Int, x: Double, y: Double, previewLabels: [String]) {
        pushEvent("drag", payload: [
            "active": active,
            "count": count,
            "x": x,
            "y": y,
            "labels": previewLabels
        ])
    }

    private func isProtectedPath(_ url: URL) -> Bool {
        let p = url.standardizedFileURL.path
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let selfPath = Bundle.main.bundleURL.standardizedFileURL.path
        let protected: Set<String> = [
            "/", "/System", "/Applications", "/Library", "/Users",
            home,
            "\(home)/Desktop",
            "\(home)/Documents",
            "\(home)/Downloads",
            "\(home)/.Trash",
            selfPath
        ]
        return protected.contains(p) || p.hasPrefix(selfPath + "/")
    }

    private func computeByteSize(of url: URL) -> Int64 {
        let fm = FileManager.default
        var isDir: ObjCBool = false
        guard fm.fileExists(atPath: url.path, isDirectory: &isDir) else { return 0 }
        if !isDir.boolValue {
            let attrs = try? fm.attributesOfItem(atPath: url.path)
            return (attrs?[.size] as? NSNumber)?.int64Value ?? 0
        }
        var total: Int64 = 0
        var inspected = 0
        if let enumerator = fm.enumerator(at: url, includingPropertiesForKeys: [.fileSizeKey, .isRegularFileKey], options: [.skipsPackageDescendants]) {
            for case let fileURL as URL in enumerator {
                inspected += 1
                if inspected > 2000 { break }
                if let vals = try? fileURL.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey]),
                   vals.isRegularFile == true {
                    total += Int64(vals.fileSize ?? 0)
                }
            }
        }
        return total
    }

    private func inspectSystemTrash() -> (count: Int, bytes: Int64, readable: Bool) {
        let fm = FileManager.default
        let trashURL = fm.homeDirectoryForCurrentUser.appendingPathComponent(".Trash")
        guard let entries = try? fm.contentsOfDirectory(at: trashURL, includingPropertiesForKeys: [.fileSizeKey], options: [.skipsHiddenFiles]) else {
            return (0, 0, false)
        }
        var totalBytes: Int64 = 0
        for item in entries.prefix(250) {
            totalBytes += computeByteSize(of: item)
        }
        return (entries.count, totalBytes, true)
    }

    func hoopFilesDropped(urls: [URL], x: Double, y: Double) {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let fm = FileManager.default
            var shots: [[String: Any]] = []
            var newUndo: [UndoEntry] = []
            var addedBytes: Int64 = 0
            var skippedNames: [String] = []
            var failedNames: [String] = []

            for url in urls {
                if self.isProtectedPath(url) {
                    skippedNames.append(url.lastPathComponent)
                    continue
                }
                let name = url.lastPathComponent
                let extRaw = url.pathExtension.uppercased()
                var isDir: ObjCBool = false
                let exists = fm.fileExists(atPath: url.path, isDirectory: &isDir)
                guard exists else { continue }
                let ext = !extRaw.isEmpty ? String(extRaw.prefix(5)) : (isDir.boolValue ? "DIR" : "FILE")
                let size = self.computeByteSize(of: url)

                var resultingURL: NSURL?
                do {
                    try fm.trashItem(at: url, resultingItemURL: &resultingURL)
                    addedBytes += size
                    if let trashed = resultingURL as URL? {
                        newUndo.append(UndoEntry(originalURL: url, trashedURL: trashed, name: name, bytes: size))
                    }
                    shots.append([
                        "name": name,
                        "ext": ext,
                        "bytes": size,
                        "startX": x,
                        "startY": y
                    ])
                } catch {
                    failedNames.append("\(name) (\(error.localizedDescription))")
                }
            }

            let trashInfo = self.inspectSystemTrash()

            DispatchQueue.main.async {
                if !shots.isEmpty {
                    self.trashedCount += shots.count
                    self.freedBytes += addedBytes
                    self.undoStack.append(contentsOf: newUndo)
                    if self.undoStack.count > 60 {
                        self.undoStack.removeFirst(self.undoStack.count - 60)
                    }
                    self.updateStatusBarTitle()
                }

                self.pushEvent("shot", payload: [
                    "shots": shots,
                    "trashedCount": self.trashedCount,
                    "freedBytes": self.freedBytes,
                    "undoCount": self.undoStack.count,
                    "lastName": self.undoStack.last?.name ?? "",
                    "trashCount": trashInfo.count,
                    "trashBytes": trashInfo.bytes,
                    "trashReadable": trashInfo.readable,
                    "skipped": skippedNames,
                    "failed": failedNames
                ])
            }
        }
    }

    private func undoLastTrash() {
        guard let last = undoStack.popLast() else {
            pushEvent("toast", payload: ["message": "暂无可撤回的文件", "tone": "muted"])
            return
        }

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let fm = FileManager.default
            var targetURL = last.originalURL
            if fm.fileExists(atPath: targetURL.path) {
                let stem = targetURL.deletingPathExtension().lastPathComponent
                let ext = targetURL.pathExtension
                let suffix = ext.isEmpty ? " (restored)" : " (restored).\(ext)"
                targetURL = targetURL.deletingLastPathComponent().appendingPathComponent(stem + suffix)
            }

            do {
                try fm.moveItem(at: last.trashedURL, to: targetURL)
                let trashInfo = self.inspectSystemTrash()
                DispatchQueue.main.async {
                    self.trashedCount = max(0, self.trashedCount - 1)
                    self.freedBytes = max(0, self.freedBytes - last.bytes)
                    self.updateStatusBarTitle()
                    self.pushEvent("state", payload: [
                        "trashedCount": self.trashedCount,
                        "freedBytes": self.freedBytes,
                        "undoCount": self.undoStack.count,
                        "lastName": self.undoStack.last?.name ?? "",
                        "trashCount": trashInfo.count,
                        "trashBytes": trashInfo.bytes,
                        "trashReadable": trashInfo.readable,
                        "toast": "已撤回「\(last.name)」到原位置",
                        "tone": "ok"
                    ])
                }
            } catch {
                DispatchQueue.main.async {
                    self.pushEvent("toast", payload: [
                        "message": "撤回失败：\(error.localizedDescription)",
                        "tone": "err"
                    ])
                }
            }
        }
    }

    private func emptySystemTrash() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let fm = FileManager.default
            let trashURL = fm.homeDirectoryForCurrentUser.appendingPathComponent(".Trash")
            var removed = 0
            var directFailed = false

            if let items = try? fm.contentsOfDirectory(at: trashURL, includingPropertiesForKeys: nil, options: []) {
                for item in items {
                    if item.lastPathComponent == ".DS_Store" { continue }
                    do {
                        try fm.removeItem(at: item)
                        removed += 1
                    } catch {
                        directFailed = true
                    }
                }
            } else {
                directFailed = true
            }

            if directFailed {
                let script = NSAppleScript(source: "tell application \"Finder\" to empty trash")
                var errDict: NSDictionary?
                script?.executeAndReturnError(&errDict)
            }

            let trashInfo = self.inspectSystemTrash()
            DispatchQueue.main.async {
                self.undoStack.removeAll()
                self.pushEvent("state", payload: [
                    "trashedCount": self.trashedCount,
                    "freedBytes": self.freedBytes,
                    "undoCount": 0,
                    "lastName": "",
                    "trashCount": trashInfo.count,
                    "trashBytes": trashInfo.bytes,
                    "trashReadable": trashInfo.readable,
                    "toast": removed > 0 ? "已彻底清空废纸篓（\(removed) 项）" : "已清空系统废纸篓",
                    "tone": "ok",
                    "emptied": true
                ])
            }
        }
    }

    private func sendFullState() {
        DispatchQueue.global(qos: .utility).async { [weak self] in
            guard let self = self else { return }
            let trashInfo = self.inspectSystemTrash()
            DispatchQueue.main.async {
                self.pushEvent("state", payload: [
                    "trashedCount": self.trashedCount,
                    "freedBytes": self.freedBytes,
                    "undoCount": self.undoStack.count,
                    "lastName": self.undoStack.last?.name ?? "",
                    "trashCount": trashInfo.count,
                    "trashBytes": trashInfo.bytes,
                    "trashReadable": trashInfo.readable,
                    "pinned": self.isPinned
                ])
            }
        }
    }

    // MARK: - JS Bridge
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any],
              let action = body["action"] as? String else { return }

        switch action {
        case "ready":
            isReady = true
            sendFullState()
            if !pendingDropURLs.isEmpty {
                let queued = pendingDropURLs
                pendingDropURLs.removeAll()
                hoopFilesDropped(urls: queued, x: Double(webView.bounds.width) * 0.5, y: Double(webView.bounds.height) * 0.78)
            }
        case "togglePin":
            setPinned(!isPinned)
        case "setTheme":
            if let theme = body["theme"] as? String {
                setTheme(theme)
            }
        case "undo":
            undoLastTrash()
        case "emptyTrash":
            emptySystemTrash()
        case "openTrash":
            menuOpenTrash()
        case "resetScore":
            trashedCount = 0
            freedBytes = 0
            updateStatusBarTitle()
            sendFullState()
        default:
            break
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
