import AppKit

let controller = Controller()
let target = Action.url("macappstore://showUpdatesPage")
controller.prefs.bindings = ["Command0":target]
func event(_ code:UInt16, _ flags: CGEventFlags, _ ms:UInt64, kind:CGEventType = .flagsChanged)->NSEvent {
    let ev = CGEvent(keyboardEventSource:nil,virtualKey:code,keyDown:!flags.isEmpty)!
    ev.type = kind
    ev.timestamp = ms*1_000_000
    ev.flags = flags
    return NSEvent(cgEvent:ev)!
}
for code:UInt16 in [54,55] {
    precondition(controller.handle(event(code,.maskCommand,10)) == nil)
    precondition(controller.handle(event(code,[],60)) == nil)
    precondition(controller.handle(event(code,.maskCommand,120)) == nil)
    precondition(controller.handle(event(code,[],170)) == target)
}
_ = controller.handle(event(55,.maskCommand,210))
_ = controller.handle(event(55,[],270))
_ = controller.handle(event(55,.maskCommand,310))
_ = controller.handle(event(8,.maskCommand,340,kind:.keyDown))
precondition(controller.handle(event(55,[],380)) == nil)
controller.recording = "Command1"
for t:UInt64 in [400,510] {
    precondition(controller.handle(event(55,.maskCommand,t)) == nil)
    precondition(controller.handle(event(55,[],t+50)) == nil)
}
print("PASS: CGEvent to NSEvent, both Command keys, cancellation during copy and recording")
controller.prefs.enabled = false
precondition(controller.statusText == controller.lang.text("status.disabled"))
controller.prefs.enabled = true
precondition(controller.statusText == controller.lang.text("status.enabled"))
print("PASS: header follows the switch independently of monitoring permissions")

controller.recording = "Command1"
controller.recordKey(event(53,[],600,kind:.keyDown))
precondition(controller.recording == nil && controller.prefs.bindings["Command1"] == nil)
controller.recording = "Command1"
controller.recordKey(event(53,[.maskCommand,.maskAlternate],620,kind:.keyDown))
if case .shortcut(let escShortcut) = controller.prefs.bindings["Command1"] {
    precondition(escShortcut.label == "⌥⌘⎋" && controller.recording == nil)
} else { fatalError("Expected modified Esc shortcut") }
controller.recording = "Command2"
controller.recordKey(event(23,[.maskCommand,.maskShift],640,kind:.keyDown))
if case .shortcut(let shot) = controller.prefs.bindings["Command2"] {
    precondition(shot.label == "⇧⌘5" && controller.recording == nil)
} else { fatalError("Expected Cmd+Shift+5 shortcut") }
print("PASS: shortcut recording handles plain Esc cancel, modified Esc and Cmd+Shift+5")

func doubleTap(_ start:UInt64, hold:UInt64 = 60, gap:UInt64) -> Action? {
    precondition(controller.handle(event(55,.maskCommand,start)) == nil)
    precondition(controller.handle(event(55,[],start+hold)) == nil)
    precondition(controller.handle(event(55,.maskCommand,start+hold+gap)) == nil)
    return controller.handle(event(55,[],start+hold+gap+hold))
}
var clock: UInt64 = 2000
for ms in stride(from:200,through:600,by:25) {
    controller.prefs.milliseconds = Double(ms)
    precondition(doubleTap(clock,gap:UInt64(ms-5)) == target)
    clock += 2000
    precondition(doubleTap(clock,gap:UInt64(ms+5)) == nil)
    clock += 2000
}
controller.prefs.milliseconds = 200
precondition(doubleTap(clock,hold:180,gap:100) == target)
clock += 2000
precondition(doubleTap(clock,hold:220,gap:100) == nil)
clock += 2000
controller.prefs.milliseconds = 600
precondition(doubleTap(clock,hold:300,gap:500) == target)
clock += 2000
precondition(doubleTap(clock,hold:350,gap:200) == nil)
clock += 2000
// Changing interval mid-tap resets detector
controller.prefs.milliseconds = 325
_ = controller.handle(event(55,.maskCommand,clock))
_ = controller.handle(event(55,[],clock+50))
controller.prefs.milliseconds = 500
_ = controller.handle(event(55,.maskCommand,clock+150))
precondition(controller.handle(event(55,[],clock+200)) == nil)
clock += 2000
// Invalid intervals never crash
controller.prefs.milliseconds = -100
precondition(doubleTap(clock,gap:100) == nil)
clock += 2000
controller.prefs.milliseconds = .nan
precondition(doubleTap(clock,gap:100) == nil)
print("PASS: double-tap interval 200-600ms steps, hold limits, live reset and invalid value safety")

var reopenedOnGrant = false
controller.onAccessGranted = { reopenedOnGrant = true }
precondition(!controller.justGranted)
controller.markAccessGranted()
precondition(controller.justGranted && reopenedOnGrant)
print("PASS: permission grant triggers confirmation banner and reopens panel")
