import Cocoa
import Carbon.HIToolbox

enum Modifier: String, CaseIterable, Codable {
    case command = "Command", option = "Option", control = "Control", shift = "Shift"
    var codes: [UInt16] {
        switch self {
        case .command: return [55, 54]
        case .option: return [58, 61]
        case .control: return [59, 62]
        case .shift: return [56, 60]
        }
    }
    var supportsSplit: Bool { self != .control }
    var mask: NSEvent.ModifierFlags {
        switch self {
        case .command: return .command
        case .option: return .option
        case .control: return .control
        case .shift: return .shift
        }
    }
    static func identify(_ code: UInt16) -> Modifier? {
        allCases.first { $0.codes.contains(code) }
    }
}

struct TapDetector {
    private var down: (UInt16, Double)?
    private var last: (UInt16, Double)?
    mutating func reset() { down = nil; last = nil }

    // Measure the gap between taps. Wait for release to exclude shortcuts like Cmd+C.
    mutating func change(_ code: UInt16, flags: NSEvent.ModifierFlags, at t: Double, interval: Double) -> Bool {
        guard interval.isFinite, interval > 0, let mod = Modifier.identify(code) else { reset(); return false }
        let held = flags.intersection([.command,.control,.option,.shift,.function])
        if held == mod.mask && down == nil {
            down = (code,t)
            return false
        }
        guard held.isEmpty, let start = down, start.0 == code,
              (0...min(interval,0.32)).contains(t-start.1) else { reset(); return false }
        down = nil
        if let prev = last, prev.0 == code, (0...interval).contains(start.1-prev.1) {
            reset()
            return true
        }
        last = (code,t)
        return false
    }
}

struct Shortcut: Codable, Equatable {
    let code: UInt16
    let flags: UInt
    let label: String

    init?(_ event: NSEvent) {
        let mods = event.modifierFlags.intersection([.command,.option,.control,.shift])
        let names: [UInt16:String] = [
            36:"↩",48:"⇥",49:"Space",51:"⌫",53:"⎋",71:"⌧",76:"⌤",114:"Help",
            115:"↖",116:"⇞",117:"⌦",119:"↘",121:"⇟",123:"←",124:"→",125:"↓",126:"↑"
        ]
        let functionCodes: [UInt16] = [122,120,99,118,96,97,98,100,101,109,103,111,105,107,113,106,64,79,80,90]
        let fn = functionCodes.firstIndex(of:event.keyCode)
        guard !mods.isEmpty || fn != nil else { return nil }
        let fallback = event.charactersIgnoringModifiers?.uppercased()
        let key = names[event.keyCode] ?? fn.map { "F\($0+1)" } ?? Self.keyName(for:event.keyCode) ?? Self.printable(fallback) ?? ""
        guard !key.isEmpty else { return nil }
        code = event.keyCode
        flags = mods.rawValue
        label = (mods.contains(.control) ? "⌃":"") + (mods.contains(.option) ? "⌥":"")
            + (mods.contains(.shift) ? "⇧":"") + (mods.contains(.command) ? "⌘":"") + key
    }

    private static func printable(_ text: String?) -> String? {
        guard let text, !text.isEmpty,
              text.unicodeScalars.allSatisfy({ $0.value >= 0x20 && !(0xE000...0xF8FF).contains($0.value) }) else {
            return nil
        }
        return text
    }

    private static func keyName(for code: UInt16) -> String? {
        guard let source = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(),
              let raw = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(raw).takeUnretainedValue() as Data
        var deadKeyState: UInt32 = 0
        var chars = [UniChar](repeating: 0, count: 4)
        var length = 0
        let status = data.withUnsafeBytes { ptr -> OSStatus in
            guard let layout = ptr.baseAddress?.assumingMemoryBound(to: UCKeyboardLayout.self) else { return -1 }
            return UCKeyTranslate(layout, code, UInt16(kUCKeyActionDisplay), 0, UInt32(LMGetKbdType()),
                                  OptionBits(kUCKeyTranslateNoDeadKeysBit), &deadKeyState, chars.count, &length, &chars)
        }
        guard status == noErr, length > 0 else { return nil }
        return printable(String(utf16CodeUnits: chars, count: length).uppercased())
    }
}

enum Action: Codable, Equatable {
    case app(String), url(String), shortcut(Shortcut)
    static func handler(for text: String) -> URL? {
        guard let url = validURL(text) else { return nil }
        return NSWorkspace.shared.urlForApplication(toOpen: url)
    }

    private static let urlAllowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~:/?#[]@!$&'()*+,;=%")

    static func validURL(_ text: String) -> URL? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.contains(where: { $0.isWhitespace }) else { return nil }
        let url = URL(string:trimmed)
            ?? trimmed.addingPercentEncoding(withAllowedCharacters:urlAllowed).flatMap(URL.init(string:))
        guard let url, let scheme = url.scheme,
              !["file","data","javascript"].contains(scheme.lowercased()),
              trimmed.count > scheme.count+1, !trimmed.hasSuffix("://") else { return nil }
        return url
    }
}

struct Preferences: Codable {
    var enabled = true
    var milliseconds = 325.0
    var language = Language.systemDefault
    var split = Set<String>()
    static let appStoreUpdates = "macappstore://showUpdatesPage"
    var bindings: [String:Action] = ["Command0":.url(Self.appStoreUpdates)]
    mutating func mergeLegacyControl() {
        guard split.remove(Modifier.control.rawValue) != nil else { return }
        bindings["Control0"] = bindings["Control1"] ?? bindings["Control2"]
    }

    func action(for code: UInt16) -> Action? {
        guard enabled, let key = Modifier.identify(code), let side = key.codes.firstIndex(of:code) else { return nil }
        let action = bindings[key.rawValue + (key.supportsSplit && split.contains(key.rawValue) ? String(side+1) : "0")]
        if case .url(let text) = action, text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return nil }
        return action
    }
}
