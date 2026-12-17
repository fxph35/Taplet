import AppKit

var d = TapDetector()
func tap(_ code:UInt16, _ time:Double, _ duration:Double = 0.06) -> Bool {
    precondition(!d.change(code,flags:Modifier.identify(code)!.mask,at:time,interval:0.325))
    return d.change(code,flags:[],at:time+duration,interval:0.325)
}
for m in Modifier.allCases {
    for code in m.codes {
        d.reset()
        precondition(!tap(code,0) && tap(code,0.18))
        precondition(!tap(code,0.33) && !tap(code,1))
        precondition(!tap(code,1.1,0.55))
    }
}
d.reset()
precondition(!tap(55,0) && !tap(54,0.15))
d.reset()
precondition(!tap(55,0))
d.reset() // keyDown during first/second tap
precondition(!tap(55,0.2))
precondition(!d.change(55,flags:[.command,.shift],at:0.3,interval:0.325))
precondition(!tap(55,0.4))
var p = Preferences()
precondition(p.action(for:55) == .url("macappstore://showUpdatesPage") && p.action(for:54) == p.action(for:55))
p.split.insert("Command")
p.bindings["Command1"] = .app("/Applications/Safari.app")
precondition(p.action(for:55) == .app("/Applications/Safari.app") && p.action(for:54) == nil)
let hotkey = NSEvent.keyEvent(with:.keyDown, location:.zero,modifierFlags:.option,timestamp:1,windowNumber:0,context:nil,characters:"å",charactersIgnoringModifiers:"a",isARepeat:false,keyCode:0)!
let s = Shortcut(hotkey)!
precondition(s.label == "⌥A")
p.bindings["Command2"] = .shortcut(s)
let copy = try JSONDecoder().decode(Preferences.self,from:JSONEncoder().encode(p))
precondition(copy.action(for:54) == .shortcut(s))
p.split.remove("Command")
precondition(p.action(for:55) == .url("macappstore://showUpdatesPage"))
p.enabled = false
precondition(p.action(for:54) == nil)
precondition(Action.validURL("macappstore://showUpdatesPage") != nil && Action.validURL("not url") == nil && Action.validURL("macappstore://") == nil)
print("PASS: 8 physical keys, timer, interruptions, both/split, one side unbound, shortcut, persistence, URL, disable")
precondition(Action.handler(for:"not a url") == nil)
precondition(Action.handler(for:"taplet-missing-4039://test") == nil)
if CommandLine.arguments.contains("--check-icons") {
    for text in ["macappstore://showUpdatesPage","https://example.com"] {
        guard let handler = Action.handler(for:text) else { fatalError("Missing handler for \(text)") }
        let icon = NSWorkspace.shared.icon(forFile:handler.path)
        precondition(icon.isValid && icon.tiffRepresentation != nil)
        print("PASS",text,handler.lastPathComponent,icon.size)
    }
}

// At 375 ms the second key-down qualifies even when its release is later.
d.reset()
func cmd(_ pressed:Bool, _ time:Double) -> Bool {
    d.change(55, flags:pressed ? .command : [], at:time, interval:0.375)
}
precondition(!cmd(true,0) && !cmd(false,0.08))
precondition(!cmd(true,0.40) && cmd(false,0.55))
precondition(!cmd(true,1) && !cmd(false,1.08))
precondition(!cmd(true,1.5) && !cmd(false,1.55))
d.reset()
precondition(!cmd(true,2) && !cmd(false,2.08))
precondition(!cmd(true,2.20) && !cmd(false,2.7))
var old = Preferences()
old.split.insert("Control")
old.bindings["Control1"] = .shortcut(s)
old.mergeLegacyControl()
precondition(!Modifier.control.supportsSplit && !old.split.contains("Control"))
precondition(old.action(for:59) == .shortcut(s) && old.action(for:62) == .shortcut(s))
print("PASS: gap timing, late second release, hold rejection and single Control binding")

func cgKey(_ code:UInt16, _ flags:CGEventFlags) -> NSEvent {
    let ev = CGEvent(keyboardEventSource:nil,virtualKey:code,keyDown:true)!
    ev.flags = flags
    return NSEvent(cgEvent:ev)!
}
precondition(Shortcut(cgKey(23,[.maskCommand,.maskShift]))?.label == "⇧⌘5")
precondition(Shortcut(cgKey(115,.maskCommand))?.label == "⌘↖")
precondition(Shortcut(cgKey(119,.maskCommand))?.label == "⌘↘")
precondition(Shortcut(cgKey(116,.maskCommand))?.label == "⌘⇞")
precondition(Shortcut(cgKey(121,.maskCommand))?.label == "⌘⇟")
precondition(Shortcut(cgKey(76,.maskCommand))?.label == "⌘⌤")
precondition(Shortcut(cgKey(53,[.maskCommand,.maskAlternate]))?.label == "⌥⌘⎋")
precondition(Action.validURL("  macappstore://showUpdatesPage \n") != nil)
precondition(Action.validURL("shortcuts://run-shortcut?name=每日总结") != nil)
precondition(Action.validURL("https://example.com/a b") == nil)
var emptyUrlPrefs = Preferences()
emptyUrlPrefs.bindings["Command0"] = .url("")
precondition(emptyUrlPrefs.action(for:55) == nil)
emptyUrlPrefs.bindings["Command0"] = .url("   ")
precondition(emptyUrlPrefs.action(for:55) == nil)
print("PASS: unshifted shortcut labels, special keys, URL trimming/encoding and empty URL guard")
