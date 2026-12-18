import SwiftUI
import ServiceManagement

if CommandLine.arguments.contains("--status") {
    print("Login enabled:", SMAppService.mainApp.status == .enabled,
          "Needs approval:", SMAppService.mainApp.status == .requiresApproval,
          "Accessibility:", AXIsProcessTrusted())
    exit(0)
}

final class Delegate: NSObject,NSApplicationDelegate,NSPopoverDelegate,NSWindowDelegate {
    let controller = Controller()
    let pop = NSPopover()
    var item:NSStatusItem!
    lazy var window:NSWindow = {
        let host = NSHostingController(rootView:Panel(c:controller))
        host.sizingOptions = [.preferredContentSize]
        let w = NSWindow(contentViewController:host)
        w.styleMask = [.titled,.closable]
        w.title = "Taplet"
        w.delegate = self
        w.isReleasedWhenClosed = false
        w.center()
        return w
    }()
    var check:Timer?
    private func installMainMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Quit Taplet", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        main.addItem(appItem)

        let editItem = NSMenuItem()
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        let redo = editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = editMenu
        main.addItem(editItem)

        let windowItem = NSMenuItem()
        let windowMenu = NSMenu(title: "Window")
        windowMenu.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        windowItem.submenu = windowMenu
        main.addItem(windowItem)

        NSApp.mainMenu = main
    }
    func applicationDidFinishLaunching(_ notification:Notification){
        installMainMenu()
        item = NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
        let icon = NSApp.applicationIconImage.copy() as? NSImage
        icon?.size = NSSize(width: 18, height: 18)
        icon?.isTemplate = false
        item.button?.image = icon
        item.button?.setAccessibilityLabel("Taplet")
        item.button?.target = self
        item.button?.action = #selector(toggle)
        item.button?.toolTip = "Taplet"
        pop.behavior = .transient
        pop.delegate = self
        let host = NSHostingController(rootView:Panel(c:controller))
        host.sizingOptions = [.preferredContentSize]
        pop.contentViewController = host
        item.isVisible = !controller.hideIcon
        controller.close = { [weak self] in
            guard let self else { return }
            self.pop.performClose(nil)
            self.window.orderOut(nil)
        }
        controller.onChoosing = { [weak self] active in
            guard let self else { return }
            if active {
                if self.pop.isShown { self.pop.behavior = .applicationDefined }
            } else {
                self.pop.behavior = .transient
                if self.pop.isShown {
                    NSApp.activate(ignoringOtherApps:true)
                    self.pop.contentViewController?.view.window?.makeKey()
                }
            }
        }
        controller.onAccessGranted = { [weak self] in
            DispatchQueue.main.async {
                guard let self else { return }
                if self.controller.hideIcon { self.showSettings() }
                else if !self.pop.isShown { self.toggle() }
            }
        }
        controller.visibilityChanged = { [weak self] in
            DispatchQueue.main.async {
                guard let self else { return }
                if self.controller.hideIcon && self.pop.isShown {
                    self.pop.close()
                    self.showSettings()
                }
                self.item.isVisible = !self.controller.hideIcon
            }
        }
        let first = !UserDefaults.standard.bool(forKey:"loginInitialized")
        controller.start()
        if CommandLine.arguments.contains("--enable-login") && !controller.login {
            controller.setLogin(true)
        }
        if CommandLine.arguments.contains("--enable-login") {
            UserDefaults.standard.set(["login":controller.login, "accessibility":controller.trusted,
                                       "message":controller.message], forKey:"setupResult")
        }
        let loginLaunch = NSAppleEventManager.shared().currentAppleEvent?.paramDescriptor(forKeyword:keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem
        if !loginLaunch {
            if (first || CommandLine.arguments.contains("--guide")) && !controller.trusted && !controller.listening { controller.requestAccess() }
            else if controller.hideIcon || CommandLine.arguments.contains("--settings") { showSettings() }
            else if first || CommandLine.arguments.contains("--reopened") { toggle() }
        }
        check = Timer.scheduledTimer(withTimeInterval:2,repeats:true){ [weak self] _ in
            guard let c = self?.controller, c.needsRefresh else { return }
            c.refresh()
        }
    }
    func applicationDidBecomeActive(_ notification: Notification) {
        if controller.needsRefresh { controller.refresh() }
    }
    func applicationDidResignActive(_ notification: Notification) {
        controller.recording = nil
        controller.detector.reset()
    }
    func popoverDidClose(_ notification: Notification){ controller.recording = nil; controller.detector.reset() }
    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool)->Bool {
        if controller.hideIcon { showSettings() }
        else if !pop.isShown { toggle() }
        return true
    }
    func showSettings() {
        NSApp.unhide(nil)
        NSApp.activate(ignoringOtherApps:true)
        controller.refresh()
        controller.settings = true
        window.makeKeyAndOrderFront(nil)
    }
    func windowDidResignKey(_ notification:Notification) {
        controller.recording = nil
        controller.detector.reset()
    }
    func windowWillClose(_ notification:Notification) {
        controller.recording = nil
        controller.detector.reset()
    }
    @objc func toggle(){
        window.orderOut(nil)
        controller.settings = false
        if pop.isShown { pop.performClose(nil);return }
        guard let button = item.button else { return }
        NSApp.unhide(nil)
        NSApp.activate(ignoringOtherApps:true)
        controller.refresh()
        pop.show(relativeTo:button.bounds,of:button,preferredEdge:.minY)
        pop.contentViewController?.view.window?.makeKey()
    }
}
let app = NSApplication.shared
let delegate = Delegate()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
