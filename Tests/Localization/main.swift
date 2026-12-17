import Foundation

let root = Bundle.main.resourceURL!
func table(_ file: URL) throws -> [String:String] {
    let data = try Data(contentsOf:file)
    return try PropertyListSerialization.propertyList(from:data,format:nil) as! [String:String]
}
for name in ["Localizable.strings","InfoPlist.strings"] {
    let source = try table(root.appendingPathComponent("en.lproj/\(name)"))
    for folder in try FileManager.default.contentsOfDirectory(at:root,includingPropertiesForKeys:nil)
        where folder.pathExtension == "lproj" && folder.lastPathComponent != "test.lproj" {
        let translated = try table(folder.appendingPathComponent(name))
        precondition(translated.keys == source.keys, "Mismatched keys in \(folder.lastPathComponent)/\(name)")
        for (key,text) in translated {
            precondition(!text.isEmpty && text.components(separatedBy:"%@").count == source[key]!.components(separatedBy:"%@").count, "Check \(key) in \(folder.lastPathComponent)")
        }
    }
}

let langs = Language.allCases
precondition(langs.prefix(3).elementsEqual([.simplified,.traditional,.english]))
let names = langs.map { $0.text("language.name") }
precondition(names.prefix(3).elementsEqual(["简体中文","繁體中文","English"]))
precondition(Language.english.text("binding.doubleTap","Command") == "Double-tap Command")
precondition(Language.simplified.text("settings.title") == "设置")
precondition(Language.traditional.text("settings.title") == "設定")
for (raw,expected) in zip(["simplified","traditional","english"],langs) {
    let bytes = try JSONEncoder().encode(raw)
    let lang = try JSONDecoder().decode(Language.self,from:bytes)
    let encoded = try JSONEncoder().encode(lang)
    precondition(lang == expected && encoded == bytes)
}
for lang in langs {
    let decoded = try JSONDecoder().decode(Language.self,from:JSONEncoder().encode(lang))
    precondition(decoded == lang)
}
if CommandLine.arguments.contains("--fallback") {
    precondition(names.last == "Test")
    precondition(langs.last?.text("settings.title") == "Settings")
}
precondition(Language.preferred(for:["en-US"]) == .english)
precondition(Language.preferred(for:["zh-Hans-CN"]) == .simplified)
precondition(Language.preferred(for:["zh-Hant-TW"]) == .traditional)
precondition(Language.preferred(for:["fr-FR"]) == .english)
print("PASS: language menu, formatting, preferences",names)
