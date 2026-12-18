import SwiftUI
import AppKit

// MSnip-inspired interactive drag row: hover highlight, 6-dot grip, floating pill snapshot,
// dashed drop well while dragging, and Finder reveal context menu.
private struct DraggableAppRow: NSViewRepresentable {
    let lang: Language
    let onDragChanged: (Bool) -> Void
    let onDroppedInSettings: () -> Void

    func makeNSView(context: Context) -> RowView {
        let view = RowView()
        view.update(lang: lang, onDragChanged: onDragChanged, onDroppedInSettings: onDroppedInSettings)
        return view
    }

    func updateNSView(_ view: RowView, context: Context) {
        view.update(lang: lang, onDragChanged: onDragChanged, onDroppedInSettings: onDroppedInSettings)
    }

    final class RowView: NSView, NSDraggingSource {
        private var lang = Language.english
        private var onDragChanged: (Bool) -> Void = { _ in }
        private var onDroppedInSettings: () -> Void = {}
        private var isHovered = false { didSet { if oldValue != isHovered { needsDisplay = true } } }
        private var isPressing = false { didSet { if oldValue != isPressing { needsDisplay = true } } }
        private var isDragging = false { didSet { if oldValue != isDragging { needsDisplay = true } } }
        private var mouseDownEvent: NSEvent?
        private var tracking: NSTrackingArea?

        override var isFlipped: Bool { true }
        override var mouseDownCanMoveWindow: Bool { false }
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

        func update(lang: Language, onDragChanged: @escaping (Bool) -> Void, onDroppedInSettings: @escaping () -> Void) {
            self.lang = lang
            self.onDragChanged = onDragChanged
            self.onDroppedInSettings = onDroppedInSettings
            let menu = NSMenu()
            let item = NSMenuItem(title: lang.text("guide.reveal"), action: #selector(revealInFinder), keyEquivalent: "")
            item.target = self
            menu.addItem(item)
            self.menu = menu
            needsDisplay = true
        }

        @objc private func revealInFinder() {
            NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
        }

        override func updateTrackingAreas() {
            super.updateTrackingAreas()
            if let tracking { removeTrackingArea(tracking) }
            let area = NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .cursorUpdate, .activeAlways, .inVisibleRect], owner: self, userInfo: nil)
            addTrackingArea(area)
            tracking = area
        }

        override func cursorUpdate(with event: NSEvent) { (isPressing ? NSCursor.closedHand : NSCursor.openHand).set() }
        override func mouseEntered(with event: NSEvent) { isHovered = true; NSCursor.openHand.set() }
        override func mouseExited(with event: NSEvent) { isHovered = false; isPressing = false; NSCursor.arrow.set() }
        override func mouseDown(with event: NSEvent) { isPressing = true; mouseDownEvent = event; NSCursor.closedHand.set() }
        override func mouseUp(with event: NSEvent) { isPressing = false; mouseDownEvent = nil; if isHovered { NSCursor.openHand.set() } }

        override func mouseDragged(with event: NSEvent) {
            guard let start = mouseDownEvent else { return }
            let p0 = convert(start.locationInWindow, from: nil)
            let p1 = convert(event.locationInWindow, from: nil)
            guard hypot(p1.x - p0.x, p1.y - p0.y) >= 2 else { return }
            mouseDownEvent = nil

            let item = NSDraggingItem(pasteboardWriter: Bundle.main.bundleURL as NSURL)
            let snapSize = NSSize(width: 158, height: 42)
            let origin = NSPoint(x: max(0, min(bounds.width - snapSize.width, p1.x - 42)), y: p1.y - snapSize.height / 2)
            item.setDraggingFrame(NSRect(origin: origin, size: snapSize), contents: makeDragSnapshot(size: snapSize))

            isDragging = true
            onDragChanged(true)
            let session = beginDraggingSession(with: [item], event: start, source: self)
            session.animatesToStartingPositionsOnCancelOrFail = true
        }

        func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
            context == .outsideApplication ? [.copy, .link, .generic] : []
        }

        func draggingSession(_ session: NSDraggingSession, endedAt screenPoint: NSPoint, operation: NSDragOperation) {
            isPressing = false
            isDragging = false
            onDragChanged(false)
            if !operation.isEmpty && AccessGuide.systemSettingsContains(screenPoint) {
                onDroppedInSettings()
            }
        }

        override func draw(_ dirtyRect: NSRect) {
            guard let ctx = NSGraphicsContext.current?.cgContext else { return }
            let isDark = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            let box = bounds.insetBy(dx: 0.5, dy: 0.5)
            let path = CGPath(roundedRect: box, cornerWidth: 10, cornerHeight: 10, transform: nil)

            if isDragging {
                ctx.setFillColor(NSColor.labelColor.withAlphaComponent(isDark ? 0.04 : 0.025).cgColor)
                ctx.addPath(path); ctx.fillPath()
                ctx.saveGState()
                ctx.setLineDash(phase: 0, lengths: [5, 3.5])
                ctx.setStrokeColor(NSColor.separatorColor.cgColor)
                ctx.setLineWidth(1)
                ctx.addPath(path); ctx.strokePath()
                ctx.restoreGState()

                let text = lang.text("guide.drop") as NSString
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: NSFont.systemFont(ofSize: 12.5, weight: .regular),
                    .foregroundColor: NSColor.tertiaryLabelColor
                ]
                let size = text.size(withAttributes: attrs)
                text.draw(at: NSPoint(x: round((bounds.width - size.width) / 2), y: round((bounds.height - size.height) / 2)), withAttributes: attrs)
                return
            }

            let fill = isDark
                ? NSColor.white.withAlphaComponent(isHovered ? 0.13 : 0.08)
                : NSColor.white.withAlphaComponent(isHovered ? 1.0 : 0.88)
            let stroke = isHovered
                ? NSColor.controlAccentColor.withAlphaComponent(0.75)
                : (isDark ? NSColor.white.withAlphaComponent(0.14) : NSColor.black.withAlphaComponent(0.12))
            ctx.setFillColor(fill.cgColor)
            ctx.addPath(path); ctx.fillPath()
            ctx.setStrokeColor(stroke.cgColor)
            ctx.setLineWidth(1)
            ctx.addPath(path); ctx.strokePath()

            let iconRect = NSRect(x: 10, y: round((bounds.height - 30) / 2), width: 30, height: 30)
            appIcon(size: iconRect.size).draw(in: iconRect)

            let title = "Taplet" as NSString
            let titleAttrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 13.5, weight: .semibold),
                .foregroundColor: NSColor.labelColor
            ]
            let titleSize = title.size(withAttributes: titleAttrs)
            title.draw(at: NSPoint(x: iconRect.maxX + 9, y: round((bounds.height - titleSize.height) / 2)), withAttributes: titleAttrs)

            let hintColor = isHovered ? NSColor.controlAccentColor : NSColor.secondaryLabelColor
            let hint = lang.text("guide.drag") as NSString
            let hintAttrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 11.5, weight: .medium),
                .foregroundColor: hintColor
            ]
            let hintSize = hint.size(withAttributes: hintAttrs)
            let gripX = bounds.width - 18
            hint.draw(at: NSPoint(x: gripX - hintSize.width - 8, y: round((bounds.height - hintSize.height) / 2)), withAttributes: hintAttrs)

            // 6-dot tactile grip texture
            ctx.setFillColor(hintColor.withAlphaComponent(0.65).cgColor)
            let baseY = bounds.midY - 5
            for r in 0..<3 {
                for c in 0..<2 {
                    ctx.fillEllipse(in: CGRect(x: gripX + CGFloat(c) * 4, y: baseY + CGFloat(r) * 4.2, width: 2, height: 2))
                }
            }
        }

        private func makeDragSnapshot(size: NSSize) -> NSImage {
            let isDark = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            let image = NSImage(size: size)
            image.lockFocus()
            if let ctx = NSGraphicsContext.current?.cgContext {
                let rect = CGRect(origin: .zero, size: size).insetBy(dx: 1, dy: 1)
                let path = CGPath(roundedRect: rect, cornerWidth: 10, cornerHeight: 10, transform: nil)
                ctx.setFillColor((isDark ? NSColor(white: 0.21, alpha: 0.96) : NSColor(white: 1.0, alpha: 0.97)).cgColor)
                ctx.addPath(path); ctx.fillPath()
                ctx.setStrokeColor(NSColor.controlAccentColor.withAlphaComponent(0.85).cgColor)
                ctx.setLineWidth(1.2)
                ctx.addPath(path); ctx.strokePath()
            }
            appIcon(size: NSSize(width: 28, height: 28)).draw(in: NSRect(x: 9, y: (size.height - 28) / 2, width: 28, height: 28))
            let label = "Taplet" as NSString
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 13, weight: .semibold),
                .foregroundColor: isDark ? NSColor.white : NSColor.black
            ]
            let sz = label.size(withAttributes: attrs)
            label.draw(at: NSPoint(x: 45, y: (size.height - sz.height) / 2), withAttributes: attrs)
            image.unlockFocus()
            return image
        }

        private func appIcon(size: NSSize) -> NSImage {
            let icon = (NSApp.applicationIconImage?.copy() as? NSImage)
                ?? NSWorkspace.shared.icon(forFile: Bundle.main.bundlePath)
            icon.size = size
            return icon
        }
    }
}

private final class AccessCardState: ObservableObject {
    @Published var bounce = false
    @Published var dragging = false
}

struct AccessCard: View {
    let lang: Language
    @ObservedObject private var state: AccessCardState
    let onDroppedInSettings: () -> Void
    let dismiss: () -> Void
    @Environment(\.accessibilityReduceMotion) var reduced

    fileprivate init(lang: Language, state: AccessCardState, onDroppedInSettings: @escaping () -> Void, dismiss: @escaping () -> Void) {
        self.lang = lang
        self.state = state
        self.onDroppedInSettings = onDroppedInSettings
        self.dismiss = dismiss
    }

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "arrow.up.circle.fill")
                .font(.system(size: 31, weight: .bold))
                .symbolRenderingMode(.palette)
                .foregroundStyle(.white, .blue)
                .shadow(color: .black.opacity(0.24), radius: 3.5, y: 2)
                .offset(y: (reduced || state.dragging) ? 0 : (state.bounce ? -5.5 : 1.5))
                .opacity(state.dragging ? 0 : 1)
                .animation(.easeInOut(duration: 0.16), value: state.dragging)
                .onAppear {
                    guard !reduced else { return }
                    withAnimation(.easeInOut(duration: 0.78).repeatForever(autoreverses: true)) {
                        state.bounce = true
                    }
                }
            VStack(spacing: 11) {
                HStack(alignment: .top, spacing: 10) {
                    Text(lang.text("guide.instructions"))
                        .font(.system(size: 12.5, weight: .medium))
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Button(action: dismiss) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(lang.text("guide.close"))
                }
                DraggableAppRow(
                    lang: lang,
                    onDragChanged: { state.dragging = $0 },
                    onDroppedInSettings: onDroppedInSettings
                )
                .frame(height: 44)
            }
            .padding(14)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(.primary.opacity(0.14)))
            .shadow(color: .black.opacity(0.16), radius: 12, y: 6)
        }
        .padding(.top, 6)
    }
}

final class AccessGuide {
    var onGranted: (() -> Void)?
    var onDropped: (() -> Void)?

    private var timer: Timer?
    private var panel: NSPanel?
    private var cardState = AccessCardState()
    private var deadline = Date()
    private var openedAt = Date()
    private var sessionToken = UUID()

    func show(_ lang: Language) {
        stop()
        guard !AXIsProcessTrusted() else { onGranted?(); return }
        let token = UUID()
        sessionToken = token

        // Clear any stale ad-hoc CDHash Accessibility entry off the main thread before opening Settings.
        let bundleID = Bundle.main.bundleIdentifier
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            if let bundleID { Self.purgeStaleAccessibility(bundleID: bundleID) }
            DispatchQueue.main.async {
                guard let self, self.sessionToken == token else { return }
                self.present(lang)
            }
        }
    }

    private func present(_ lang: Language) {
        guard !AXIsProcessTrusted() else { onGranted?(); return }
        guard let link = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"),
              NSWorkspace.shared.open(link) else { NSSound.beep(); return }
        activateSystemSettings()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
            self?.activateSystemSettings()
        }

        let p = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isOpaque = false
        p.backgroundColor = .clear
        p.level = .floating
        p.hidesOnDeactivate = false
        p.isReleasedWhenClosed = false
        p.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        cardState = AccessCardState()
        let card = NSHostingView(rootView: AccessCard(
            lang: lang,
            state: cardState,
            onDroppedInSettings: { [weak self] in self?.onDropped?() },
            dismiss: { [weak self] in self?.stop() }
        ))
        card.sizingOptions = []
        p.contentView = card
        panel = p
        openedAt = Date()
        deadline = openedAt.addingTimeInterval(180)
        let tracker = Timer(timeInterval: 0.10, repeats: true) { [weak self] _ in self?.follow() }
        timer = tracker
        RunLoop.main.add(tracker, forMode: .common)
        follow()
    }

    func stop() {
        sessionToken = UUID()
        timer?.invalidate()
        timer = nil
        panel?.orderOut(nil)
        panel = nil
    }

    private func activateSystemSettings() {
        for app in NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.systempreferences") {
            app.activate(options: [.activateAllWindows])
        }
    }

    private static func purgeStaleAccessibility(bundleID: String) {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
        proc.arguments = ["reset", "Accessibility", bundleID]
        proc.standardOutput = FileHandle.nullDevice
        proc.standardError = FileHandle.nullDevice
        do { try proc.run() } catch { return }
        proc.waitUntilExit()
    }

    private func follow() {
        if AXIsProcessTrusted() {
            stop()
            onGranted?()
            return
        }
        guard Date() < deadline, let panel else { stop(); return }

        let settingsApps = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.systempreferences")
        if settingsApps.isEmpty {
            if Date().timeIntervalSince(openedAt) >= 3.0 { stop() }
            else { panel.orderOut(nil) }
            return
        }

        // Temporarily hide (without cancelling) while a system auth sheet or another app covers Settings.
        if let front = NSWorkspace.shared.frontmostApplication,
           front.bundleIdentifier != "com.apple.systempreferences" {
            panel.orderOut(nil)
            return
        }

        let selfPID = ProcessInfo.processInfo.processIdentifier
        let settingsPIDs = Set(settingsApps.map(\.processIdentifier))
        let top = CGDisplayBounds(CGMainDisplayID()).height
        guard let rows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            panel.orderOut(nil)
            return
        }

        var occludersAbove: [CGRect] = []
        var targetQuartz: CGRect?
        for row in rows {
            guard let pid = row[kCGWindowOwnerPID as String] as? pid_t, pid != selfPID,
                  row[kCGWindowLayer as String] as? Int == 0,
                  let d = row[kCGWindowBounds as String] as? NSDictionary,
                  let r = CGRect(dictionaryRepresentation: d),
                  r.width >= 200, r.height >= 150 else { continue }
            if settingsPIDs.contains(pid), r.width > 550, r.height > 350 {
                targetQuartz = r
                break
            }
            occludersAbove.append(r)
        }

        guard let quartzBounds = targetQuartz else { panel.orderOut(nil); return }
        let bounds = Self.appKitBounds(quartzBounds, mainHeight: top)
        guard let screen = NSScreen.screens.max(by: { a, b in
            let x = a.frame.intersection(bounds), y = b.frame.intersection(bounds)
            return x.width * x.height < y.width * y.height
        }) else { return }

        let frame = Self.frame(window: bounds, visible: screen.visibleFrame)
        let dockQuartz = CGRect(x: frame.minX, y: top - frame.maxY, width: frame.width, height: frame.height)
        if Self.isOccluded(dockQuartz, by: occludersAbove) {
            panel.orderOut(nil)
            return
        }

        if panel.frame != frame { panel.setFrame(frame, display: true, animate: false) }
        if !panel.isVisible {
            panel.orderFrontRegardless()
            panel.setFrame(frame, display: true, animate: false)
        }
    }

    static func systemSettingsContains(_ screenPoint: NSPoint) -> Bool {
        let top = CGDisplayBounds(CGMainDisplayID()).height
        let quartzPoint = CGPoint(x: screenPoint.x, y: top - screenPoint.y)
        let pids = Set(NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.systempreferences").map(\.processIdentifier))
        guard !pids.isEmpty,
              let rows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            return false
        }
        for row in rows where row[kCGWindowLayer as String] as? Int == 0 {
            guard let d = row[kCGWindowBounds as String] as? NSDictionary,
                  let r = CGRect(dictionaryRepresentation: d), r.contains(quartzPoint) else { continue }
            return (row[kCGWindowOwnerPID as String] as? pid_t).map(pids.contains) ?? false
        }
        return false
    }

    static func isOccluded(_ rect: CGRect, by above: [CGRect]) -> Bool {
        above.contains { !$0.intersection(rect).isNull }
    }

    static func isAuthPrompt(_ bundleID: String?) -> Bool {
        guard let bundleID else { return false }
        return bundleID == "com.apple.SecurityAgent"
            || bundleID == "com.apple.CoreServicesUIAgent"
            || bundleID == "com.apple.LocalAuthentication.UIAgent"
            || bundleID == "com.apple.UserNotificationCenter"
            || bundleID.hasPrefix("com.apple.authentication.")
    }

    static func appKitBounds(_ quartz: CGRect, mainHeight: CGFloat) -> CGRect {
        CGRect(x: quartz.minX, y: mainHeight - quartz.maxY, width: quartz.width, height: quartz.height)
    }

    static func frame(window: CGRect, visible: CGRect) -> CGRect {
        let width = min(422, window.width - 242, visible.width - 16)
        let height: CGFloat = 172
        // Place only the arrow over the bottom edge of the settings pane.
        let x = window.midX + 116 - width / 2
        let y = window.minY + 44 - height
        return CGRect(x: min(max(visible.minX + 8, x), visible.maxX - width - 8).rounded(),
                      y: min(max(visible.minY + 8, y), visible.maxY - height - 8).rounded(),
                      width: width, height: height)
    }
}
