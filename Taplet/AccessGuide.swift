import SwiftUI
import AppKit

// Advertise the installed bundle as a file URL, just like dragging it from Finder.
private struct AppDragSource: NSViewRepresentable {
    func makeNSView(context: Context) -> Source { Source() }
    func updateNSView(_ view: Source, context: Context) {}

    final class Source: NSView, NSDraggingSource {
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
        override func mouseDown(with event: NSEvent) {}
        override func mouseDragged(with event: NSEvent) {
            let file = Bundle.main.bundleURL
            let item = NSDraggingItem(pasteboardWriter:file as NSURL)
            let p = convert(event.locationInWindow, from:nil)
            item.setDraggingFrame(NSRect(x:p.x-20,y:p.y-20,width:40,height:40),
                                  contents:NSWorkspace.shared.icon(forFile:file.path))
            beginDraggingSession(with:[item],event:event,source:self)
        }
        func draggingSession(_ session:NSDraggingSession, sourceOperationMaskFor context:NSDraggingContext) -> NSDragOperation { .copy }
        override func resetCursorRects() { addCursorRect(bounds,cursor:.openHand) }
    }
}

struct AccessCard: View {
    let lang: Language
    let dismiss: () -> Void
    @Environment(\.accessibilityReduceMotion) var reduced
    var body: some View {
        VStack(spacing:9) {
            TimelineView(.animation(minimumInterval:1/30,paused:reduced)) { ctx in
                Image(systemName:"arrow.up.circle.fill").font(.system(size:31,weight:.bold))
                    .symbolRenderingMode(.palette).foregroundStyle(.white,.blue)
                    .shadow(color:.black.opacity(0.23),radius:3,y:2)
                    .offset(y:reduced ? 0 : CGFloat(sin(ctx.date.timeIntervalSinceReferenceDate*5)*3))
            }
            VStack(spacing:11) {
                HStack(alignment:.top,spacing:12) {
                    Text(lang.text("guide.instructions"))
                        .font(.system(size:13,weight:.medium)).fixedSize(horizontal:false,vertical:true)
                    Spacer(minLength:0)
                    Button(action:dismiss){ Image(systemName:"xmark.circle.fill").font(.system(size:17)).foregroundStyle(.secondary) }
                        .buttonStyle(.plain).accessibilityLabel(lang.text("guide.close"))
                }
                HStack(spacing:9) {
                    Image(nsImage:NSWorkspace.shared.icon(forFile:Bundle.main.bundlePath)).resizable().frame(width:32,height:32)
                    Text("Taplet").font(.headline)
                    Spacer()
                    Text(lang.text("guide.drag")).foregroundStyle(.secondary)
                    Image(systemName:"arrow.up").foregroundStyle(.secondary)
                }.padding(.horizontal,12).padding(.vertical,7)
                    .background(.primary.opacity(0.07),in:RoundedRectangle(cornerRadius:10))
                    .overlay(AppDragSource())
            }.padding(14).background(.regularMaterial,in:RoundedRectangle(cornerRadius:18,style:.continuous))
                .overlay(RoundedRectangle(cornerRadius:18,style:.continuous).strokeBorder(.primary.opacity(0.14)))
        }.padding(.top,5)
    }
}

final class AccessGuide {
    private var timer: Timer?
    private var panel: NSPanel?
    private var deadline = Date()
    private var shown = false

    func show(_ lang:Language) {
        stop()
        guard let link = URL(string:"x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"),
              NSWorkspace.shared.open(link) else { NSSound.beep(); return }
        guard !AXIsProcessTrusted() else { return }
        let p = NSPanel(contentRect:.zero,styleMask:[.borderless,.nonactivatingPanel], backing:.buffered,defer:false)
        p.isOpaque = false
        p.backgroundColor = .clear
        p.level = .floating
        p.hidesOnDeactivate = false
        p.isReleasedWhenClosed = false
        p.collectionBehavior = [.moveToActiveSpace,.fullScreenAuxiliary]
        let card = NSHostingView(rootView:AccessCard(lang:lang){ [weak self] in self?.stop() })
        card.sizingOptions = []
        p.contentView = card
        panel = p
        shown = false
        deadline = Date().addingTimeInterval(120)
        let tracker = Timer(timeInterval:1.0/30, repeats:true) { [weak self] _ in self?.follow() }
        timer = tracker
        RunLoop.main.add(tracker, forMode:.common)
        follow()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        panel?.orderOut(nil)
        panel = nil
    }

    private func follow() {
        guard !AXIsProcessTrusted(), Date() < deadline, let panel else { stop();return }
        guard let app = NSWorkspace.shared.frontmostApplication else { return }
        if app.bundleIdentifier != "com.apple.systempreferences" {
            if Self.isAuthPrompt(app.bundleIdentifier) {
                panel.orderOut(nil)
                return
            }
            if shown { stop() }
            return
        }
        let top = CGDisplayBounds(CGMainDisplayID()).height
        guard let rows = CGWindowListCopyWindowInfo([.optionOnScreenOnly,.excludeDesktopElements],kCGNullWindowID) as? [[String:Any]],
              let bounds = rows.lazy.compactMap({ row -> CGRect? in
                  guard row[kCGWindowOwnerPID as String] as? pid_t == app.processIdentifier,
                        row[kCGWindowLayer as String] as? Int == 0,
                        let d = row[kCGWindowBounds as String] as? NSDictionary,
                        let r = CGRect(dictionaryRepresentation:d), r.width > 550, r.height > 350 else { return nil }
                  return Self.appKitBounds(r, mainHeight:top)
              }).first else { panel.orderOut(nil); return }
        let screen = NSScreen.screens.max { a,b in
            let x = a.frame.intersection(bounds), y = b.frame.intersection(bounds)
            return x.width*x.height < y.width*y.height
        }
        guard let screen else { return }
        let frame = Self.frame(window:bounds, visible:screen.visibleFrame)
        if panel.frame != frame { panel.setFrame(frame,display:true,animate:false) }
        if !panel.isVisible {
            panel.orderFrontRegardless()
            panel.setFrame(frame,display:true,animate:false)
        }
        shown = true
    }

    static func isAuthPrompt(_ bundleID: String?) -> Bool {
        guard let bundleID else { return false }
        return bundleID == "com.apple.SecurityAgent"
            || bundleID == "com.apple.CoreServicesUIAgent"
            || bundleID == "com.apple.LocalAuthentication.UIAgent"
            || bundleID == "com.apple.UserNotificationCenter"
            || bundleID.hasPrefix("com.apple.authentication.")
    }

    static func appKitBounds(_ quartz:CGRect, mainHeight:CGFloat) -> CGRect {
        CGRect(x:quartz.minX,y:mainHeight-quartz.maxY,width:quartz.width,height:quartz.height)
    }

    static func frame(window:CGRect,visible:CGRect) -> CGRect {
        let width = min(422,window.width-242,visible.width-16)
        let height: CGFloat = 178
        // Place only the arrow over the bottom edge of the settings pane.
        let x = window.midX + 116 - width/2
        let y = window.minY + 44 - height
        return CGRect(x:min(max(visible.minX+8,x),visible.maxX-width-8).rounded(),
                      y:min(max(visible.minY+8,y),visible.maxY-height-8).rounded(),
                      width:width,height:height)
    }
}
