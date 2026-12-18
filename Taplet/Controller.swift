import SwiftUI
import ServiceManagement
import UniformTypeIdentifiers

final class Controller: ObservableObject {
    @Published var prefs: Preferences {
        didSet {
            detector.reset()
            if prefs.enabled != oldValue.enabled { refresh() }
            if let data = try? JSONEncoder().encode(prefs) { UserDefaults.standard.set(data, forKey:"prefs") }
        }
    }
    @Published var index = 0
    @Published var settings = false
    @Published var hideIcon = UserDefaults.standard.bool(forKey:"hideIcon") {
        didSet {
            UserDefaults.standard.set(hideIcon,forKey:"hideIcon")
            visibilityChanged()
        }
    }
    var visibilityChanged: () -> Void = {}
    let guide = AccessGuide()
    @Published var login = false
    @Published private var loginStatus = SMAppService.mainApp.status
    @Published var trusted = false
    @Published var justGranted = false
    @Published private(set) var listening = false
    var statusText: String {
        lang.text(prefs.enabled ? "status.enabled" : "status.disabled")
    }
    private let eventMask: NSEvent.EventTypeMask = [.flagsChanged,.keyDown,.leftMouseDown,.rightMouseDown,.otherMouseDown,.scrollWheel]
    @Published var recording: String? {
        didSet {
            if recording != nil { detector.reset(); startRecordingTap() }
            else { stopRecordingTap() }
        }
    }
    @Published private var loginError = ""
    var message: String {
        loginStatus == .requiresApproval ? lang.text("login.approval") : loginError
    }
    var close: () -> Void = {}
    var onChoosing: (Bool) -> Void = { _ in }
    var onAccessGranted: () -> Void = {}
    var choosing = false
    var detector = TapDetector()
    private var tap: CFMachPort?
    private var recordTap: CFMachPort?
    private var global: Any?
    private var axObserver: NSObjectProtocol?
    private var axWork: DispatchWorkItem?
    private var grantClearWork: DispatchWorkItem?
    private var initialized = false
    private var canListen = false
    private var tapIsActive: Bool {
        guard let tap else { return false }
        return CFMachPortIsValid(tap) && CGEvent.tapIsEnabled(tap:tap)
    }
    var needsRefresh: Bool {
        trusted != AXIsProcessTrusted() || canListen != (trusted || CGPreflightListenEventAccess())
            || loginStatus != SMAppService.mainApp.status
            || (prefs.enabled && canListen && global == nil && !tapIsActive)
    }
    private var local: Any?
    var lang: Language { prefs.language }

    init() {
        var saved = UserDefaults.standard.data(forKey:"prefs").flatMap {
            try? JSONDecoder().decode(Preferences.self,from:$0)
        } ?? Preferences()
        saved.mergeLegacyControl()
        saved.milliseconds = saved.milliseconds.isFinite ? min(max(saved.milliseconds,200),600) : 325
        prefs = saved
    }

    func start() {
        if !UserDefaults.standard.bool(forKey:"loginInitialized") {
            if SMAppService.mainApp.status == .notRegistered { setLogin(true) }
            UserDefaults.standard.set(true,forKey:"loginInitialized")
        }
        guide.onGranted = { [weak self] in self?.refresh() }
        guide.onDropped = { [weak self] in
            for delay in [0.2, 0.6, 1.2] {
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                    self?.refresh()
                }
            }
        }
        axObserver = DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name("com.apple.accessibility.api"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self else { return }
            self.axWork?.cancel()
            let work = DispatchWorkItem { [weak self] in self?.refresh() }
            self.axWork = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15, execute: work)
        }
        refresh()
        local = NSEvent.addLocalMonitorForEvents(matching:eventMask) { [weak self] e in
            guard let self else { return e }
            guard self.recording != nil else {
                if self.tap == nil, let action = self.handle(e) {
                    DispatchQueue.main.async { self.test(action) }
                }
                return e
            }
            self.detector.reset()
            if e.type == .flagsChanged { return e }
            if e.type != .keyDown { self.recording = nil; return e }
            self.recordKey(e)
            return nil
        }
    }

    func recordKey(_ event: NSEvent) {
        guard let id = recording else { return }
        detector.reset()
        let mods = event.modifierFlags.intersection([.command,.option,.control,.shift])
        if event.keyCode == 53 && mods.isEmpty { recording = nil }
        else if let key = Shortcut(event) { prefs.bindings[id] = .shortcut(key); recording = nil }
        else { NSSound.beep() }
    }

    private func startRecordingTap() {
        stopRecordingTap()
        guard AXIsProcessTrusted() else { return }
        let callback: CGEventTapCallBack = { _, type, event, context in
            guard let context else { return Unmanaged.passUnretained(event) }
            let owner = Unmanaged<Controller>.fromOpaque(context).takeUnretainedValue()
            if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                if let port = owner.recordTap { CGEvent.tapEnable(tap:port,enable:true) }
                return Unmanaged.passUnretained(event)
            }
            guard type == .keyDown, owner.recording != nil, let keyEvent = NSEvent(cgEvent:event) else {
                return Unmanaged.passUnretained(event)
            }
            DispatchQueue.main.async { owner.recordKey(keyEvent) }
            return nil
        }
        guard let port = CGEvent.tapCreate(tap:.cgSessionEventTap,place:.headInsertEventTap,
            options:.defaultTap,eventsOfInterest:CGEventMask(1 << CGEventType.keyDown.rawValue),
            callback:callback,userInfo:Unmanaged.passUnretained(self).toOpaque()),
            let source = CFMachPortCreateRunLoopSource(nil,port,0) else { return }
        recordTap = port
        CFRunLoopAddSource(CFRunLoopGetMain(),source,.commonModes)
        CGEvent.tapEnable(tap:port,enable:true)
    }

    private func stopRecordingTap() {
        guard let recordTap else { return }
        CFMachPortInvalidate(recordTap)
        self.recordTap = nil
    }

    func setLogin(_ value: Bool) {
        do {
            loginError = ""
            if value {
                if SMAppService.mainApp.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
                else { try SMAppService.mainApp.register() }
            } else { try SMAppService.mainApp.unregister() }
        } catch { loginError = error.localizedDescription }
        loginStatus = SMAppService.mainApp.status
        login = loginStatus == .enabled
    }
    func refresh() {
        let wasInitialized = initialized
        let wasTrusted = trusted
        initialized = true
        loginStatus = SMAppService.mainApp.status
        if login == false && loginStatus == .enabled { loginError = "" }
        login = loginStatus == .enabled
        trusted = AXIsProcessTrusted()
        if trusted { guide.stop() }
        canListen = trusted || CGPreflightListenEventAccess()
        if let tap, !tapIsActive {
            CFMachPortInvalidate(tap)
            self.tap = nil
            detector.reset()
        }
        if !canListen || !prefs.enabled {
            if let tap { CFMachPortInvalidate(tap); self.tap = nil }
            if let global { NSEvent.removeMonitor(global); self.global = nil }
            detector.reset()
        } else if tap == nil && global == nil {
            installTap()
            if tap == nil && trusted {
                global = NSEvent.addGlobalMonitorForEvents(matching:eventMask) { [weak self] event in
                    guard let self, let action = self.handle(event) else { return }
                    self.run(action)
                }
            }
        }
        listening = tapIsActive || global != nil
        if wasInitialized && !wasTrusted && trusted {
            markAccessGranted()
        }
    }

    func markAccessGranted() {
        grantClearWork?.cancel()
        justGranted = true
        let clear = DispatchWorkItem { [weak self] in self?.justGranted = false }
        grantClearWork = clear
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.5, execute: clear)
        onAccessGranted()
    }

    func relaunch() {
        guide.stop()
        close()
        let pid = ProcessInfo.processInfo.processIdentifier
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/bin/sh")
        proc.arguments = [
            "-c",
            "i=0; while kill -0 \"$2\" 2>/dev/null && [ $i -lt 100 ]; do sleep 0.05; i=$((i+1)); done; open -a \"$1\" --args --reopened",
            "--",
            Bundle.main.bundlePath,
            "\(pid)"
        ]
        try? proc.run()
        NSApp.terminate(nil)
    }

    // One passive session tap covers both Taplet and other apps, including menu tracking.
    private func installTap() {
        let callback: CGEventTapCallBack = { _, type, event, context in
            if let context {
                let owner = Unmanaged<Controller>.fromOpaque(context).takeUnretainedValue()
                owner.receive(type,event)
            }
            return Unmanaged.passUnretained(event)
        }
        guard let port = CGEvent.tapCreate(tap:.cgSessionEventTap,place:.headInsertEventTap,
            options:.listenOnly,eventsOfInterest:CGEventMask(eventMask.rawValue),
            callback:callback,userInfo:Unmanaged.passUnretained(self).toOpaque()),
            let source = CFMachPortCreateRunLoopSource(nil,port,0) else { return }
        tap = port
        CFRunLoopAddSource(CFRunLoopGetMain(),source,.commonModes)
        CGEvent.tapEnable(tap:port,enable:true)
    }

    private func receive(_ type:CGEventType, _ event:CGEvent) {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            detector.reset()
            if let tap { CGEvent.tapEnable(tap:tap,enable:true) }
            return
        }
        if type == .scrollWheel && event.getIntegerValueField(.scrollWheelEventMomentumPhase) != 0 { return }
        guard type == .flagsChanged, let flagsEvent = NSEvent(cgEvent:event) else {
            detector.reset()
            return
        }
        guard let action = handle(flagsEvent) else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self, self.prefs.enabled else { return }
            if NSApp.isActive { self.test(action) } else { self.run(action) }
        }
    }

    func handle(_ event:NSEvent) -> Action? {
        if event.type == .scrollWheel && !event.momentumPhase.isEmpty { return nil }
        guard prefs.enabled, event.type == .flagsChanged, recording == nil, !choosing else {
            detector.reset()
            return nil
        }
        let code = event.keyCode
        guard detector.change(code,flags:event.modifierFlags,at:event.timestamp,interval:prefs.milliseconds/1000) else { return nil }
        return prefs.action(for:code)
    }
    deinit {
        if let tap { CFMachPortInvalidate(tap) }
        stopRecordingTap()
        if let global { NSEvent.removeMonitor(global) }
        if let local { NSEvent.removeMonitor(local) }
        if let axObserver { DistributedNotificationCenter.default().removeObserver(axObserver) }
        axWork?.cancel()
        grantClearWork?.cancel()
    }
    func requestAccess() {
        refresh()
        guard !trusted else { return }
        close()
        guide.show(lang)
    }
    func choose(_ id:String) {
        guard !choosing else { return }
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.applicationBundle]
        panel.directoryURL = URL(fileURLWithPath:"/Applications")
        choosing = true
        detector.reset()
        onChoosing(true)
        defer {
            choosing = false
            onChoosing(false)
        }
        if panel.runModal() == .OK, let url = panel.url { prefs.bindings[id] = .app(url.path) }
    }
    func run(_ action:Action) {
        let ws = NSWorkspace.shared
        switch action {
        case .app(let path):
            ws.openApplication(at:URL(fileURLWithPath:path),configuration:.init()){ _, error in
                if let error { DispatchQueue.main.async { self.fail(error.localizedDescription) } }
            }
        case .url(let text):
            guard let u = Action.validURL(text), ws.open(u) else {
                fail(lang.text("url.openError")); return
            }
        case .shortcut(let key):
            guard AXIsProcessTrusted() else { requestAccess(); return }
            guard let down = CGEvent(keyboardEventSource:nil,virtualKey:key.code,keyDown:true),
                  let up = CGEvent(keyboardEventSource:nil,virtualKey:key.code,keyDown:false) else { NSSound.beep();return }
            for event in [down,up] {
                event.flags = CGEventFlags(rawValue:UInt64(key.flags))
                event.post(tap:.cghidEventTap)
            }
        }
    }
    func fail(_ reason:String){
        guard !choosing else { return }
        choosing = true
        detector.reset()
        onChoosing(true)
        defer {
            choosing = false
            onChoosing(false)
        }
        let alert = NSAlert()
        alert.messageText = "Taplet"
        alert.informativeText = reason
        NSApp.activate(ignoringOtherApps:true)
        alert.runModal()
    }
    func test(_ action:Action){
        close()
        NSApp.hide(nil)
        DispatchQueue.main.asyncAfter(deadline:.now()+0.35){ self.run(action) }
    }
}
