import SwiftUI
import AppKit


struct Panel: View {
    var ink: Color { dark ? Color(white:0.96) : Color(white:0.115) }
    var quiet: Color { dark ? Color(white:0.70) : Color(white:0.39) }
    var line: Color { ink.opacity(0.13) }
    var field: Color { dark ? Color(white:0.106) : .white }
    var track: Color { dark ? Color(white:0.092) : Color(white:0.907) }
    var raised: Color { dark ? Color(white:0.27) : .white }
    let orange = Color(red:1,green:0.365,blue:0.13)
    let keys = ["command","option","control","shift"]
    func box(_ r:CGFloat) -> RoundedRectangle { RoundedRectangle(cornerRadius:r,style:.continuous) }
    @ObservedObject var c: Controller
    var index: Int { c.index }
    @Environment(\.colorScheme) var scheme
    var dark: Bool { scheme == .dark }
    var lang: Language { c.lang }
    var key: String { Modifier.allCases[index].rawValue }
    var canSplit: Bool { Modifier.allCases[index].supportsSplit }
    var split: Bool { canSplit && c.prefs.split.contains(key) }
    var header: some View {
        HStack(spacing:8) {
            HStack(alignment:.bottom,spacing:3){
                ForEach(0..<2) { i in
                    Capsule().fill(orange).frame(width:7.4,height:23).rotationEffect(.degrees(32)).offset(y:i==0 ? -2:1)
                }
                Circle().frame(width:7.6,height:7.6).offset(x:1)
            }.padding(.leading,4).padding(.trailing,2)
            Text("Taplet").font(.system(size:23,weight:.bold,design:.rounded)).tracking(-0.8)
            Spacer()
            Text(c.statusText).font(.system(size:12,weight:.medium)).foregroundStyle(quiet)
            Toggle("Taplet", isOn: $c.prefs.enabled).labelsHidden().toggleStyle(.switch).controlSize(.small)
            Rectangle().fill(line).frame(width:1,height:16).padding(.horizontal,6)
            Button { c.refresh(); c.settings.toggle() } label: {
                Image(systemName:c.settings ? "keyboard" : "gearshape")
                    .font(.system(size:17,weight:.medium)).foregroundStyle(quiet)
            }.buttonStyle(.plain).help(c.settings ? lang.text("settings.back") : lang.text("settings.title"))
        }.padding(.horizontal,3)
    }
    func cap(_ i:Int) -> some View {
        let selected = i == index
        let shade:[Color] = selected ? [Color(red:1,green:0.58,blue:0.27),orange,Color(red:0.68,green:0.20,blue:0.045)] : dark ? [.init(white:0.43),.init(white:0.24),.init(white:0.098)] : [.white,.init(white:0.88),.init(white:0.67)]
        let surface:[Color] = selected ? [Color(red:1,green:0.535,blue:0.292),orange,Color(red:0.97,green:0.29,blue:0.09)] : dark ? [.init(white:0.35),.init(white:0.249),.init(white:0.198)] : [.white,.init(white:0.976),.init(white:0.91)]
        return ZStack {
            box(16).fill(LinearGradient(colors:shade,startPoint:.top,endPoint:.bottom))
                .overlay(box(16).strokeBorder(.black.opacity(0.2),lineWidth:0.6))
                .shadow(color:.black.opacity(0.45),radius:1.4,y:2)
            box(14).fill(LinearGradient(colors:surface,startPoint:.topLeading,endPoint:.bottomTrailing))
                .overlay(box(14).strokeBorder(LinearGradient(colors:[.white.opacity(dark && !selected ? 0.31:0.76),.white.opacity(0.04),.black.opacity(0.09)],startPoint:.top,endPoint:.bottom),lineWidth:1))
                .overlay {
                    VStack(spacing:7){
                        Image(systemName:keys[i]).font(.system(size:29,weight:.medium)).frame(height:35)
                        Text(keys[i]).font(.system(size:12.5,weight:.medium,design:.rounded))
                    }.foregroundStyle(selected ? Color.white : ink.opacity(0.9))
                }
                .padding(.horizontal,3).padding(.top,1).padding(.bottom,9)
        }.frame(maxWidth:.infinity).frame(height:98)
    }
    var deck: some View {
        HStack(spacing:4){ForEach(0..<4){ i in Button { c.index = i } label: { cap(i) }.buttonStyle(KeyStyle()) }}.padding(5)
        .background(box(20).fill(LinearGradient(colors:[.black.opacity(dark ? 0.94:0.54),.black.opacity(dark ? 0.63:0.26)],startPoint:.top,endPoint:.bottom)))
        .overlay(box(20).strokeBorder(.black.opacity(0.12),lineWidth:1))
        .shadow(color:.white.opacity(dark ? 0.18:1),radius:0.6,y:1)
    }
    func segment(_ text:String,_ selected:Bool,_ icon:String = "") -> some View {
        HStack(spacing:6){
            if !icon.isEmpty { Image(systemName:icon).font(.system(size:13,weight:.medium)) }
            Text(text).font(.system(size:12.5,weight:selected ? .semibold:.medium))
        }.foregroundStyle(selected ? ink:quiet)
        .frame(maxWidth:.infinity).frame(height:30)
        .background(box(9).fill(selected ? raised:Color.clear).shadow(color:.black.opacity(0.12),radius:1.5,y:1))
    }
    var play: some View {
        Circle().fill(ink).frame(width:31,height:31)
            .overlay(Image(systemName:"play.fill").font(.system(size:12,weight:.semibold)).foregroundStyle(field).offset(x:1))
    }
    var mode: some View {
        HStack {
            Text(lang.text("binding.doubleTap",key)).font(.system(size:16,weight:.semibold))
            Spacer()
            if canSplit {
                HStack(spacing:0){
                    Button { c.prefs.split.remove(key) } label: { segment(lang.text("binding.shared"),!split) }
                    Button { c.prefs.split.insert(key) } label: { segment(lang.text("binding.separate"),split) }
                }.buttonStyle(.plain).padding(3).frame(width:176).background(box(11).fill(track))
            }
        }
    }
    func row(_ side:Int) -> some View {
        let id = key+String(side)
        let action = c.prefs.bindings[id]
        let app = lang.text("action.app")
        let shortcut = lang.text("action.shortcut")
        let url = lang.text("action.url")
        let recording = c.recording == id
        return HStack(spacing:9) {
            if side != 0 {
                Text(lang.text(side == 1 ? "binding.left" : "binding.right", ["⌘","⌥","⌃","⇧"][index])).fontWeight(.semibold)
                Divider().frame(height:18)
            }
            if let action, !recording {
                Menu {
                    Button(app){ c.choose(id) }
                    Button(shortcut){ c.recording = id }
                    Button(url){ if case .url = action {} else { c.prefs.bindings[id] = .url("") } }
                    Divider()
                    Button(lang.text("binding.clear")){ c.prefs.bindings[id] = nil }
                } label: {
                    switch action {
                    case .app: Text(app)
                    case .url: Text(url)
                    case .shortcut: Text(shortcut)
                    }
                }.menuStyle(.borderlessButton).fixedSize()
            }
            if recording {
                Text(lang.text("shortcut.record")).foregroundStyle(orange)
                Spacer()
                Button("Esc"){ c.recording = nil }
            } else {
                switch action {
                case .app(let path):
                    Button { c.choose(id) } label: {
                        HStack {
                            Image(nsImage:NSWorkspace.shared.icon(forFile:path)).resizable().frame(width:26,height:26)
                            Text(URL(fileURLWithPath:path).deletingPathExtension().lastPathComponent).lineLimit(1)
                        }
                    }.buttonStyle(.plain)
                case .url(let text):
                    let handler = Action.handler(for:text)
                    if let handler {
                        Image(nsImage:NSWorkspace.shared.icon(forFile:handler.path))
                            .resizable().scaledToFit().frame(width:30,height:30)
                            .accessibilityHidden(true)
                    } else {
                        Image(systemName:"link").foregroundStyle(quiet).frame(width:30)
                    }
                    VStack(alignment:.leading,spacing:3){
                        TextField("app://action",text:Binding(get:{
                            if case .url(let value) = c.prefs.bindings[id] { return value }
                            return ""
                        },set:{
                            if case .url = c.prefs.bindings[id] { c.prefs.bindings[id] = .url($0) }
                        })).id(id).textFieldStyle(.plain).font(.system(size:13,design:.monospaced))
                        if let handler {
                            let name = FileManager.default.displayName(atPath:handler.path)
                            let updates = text.trimmingCharacters(in:.whitespacesAndNewlines) == Preferences.appStoreUpdates && handler.lastPathComponent == "App Store.app"
                            Text(updates ? lang.text("url.updates",name) : name)
                                .font(.caption).foregroundStyle(quiet).lineLimit(1)
                        } else if !text.isEmpty {
                            Text(Action.validURL(text) == nil
                                 ? lang.text("url.invalid")
                                 : lang.text("url.missingApp"))
                                .font(.caption).foregroundStyle(orange)
                        }
                    }
                case .shortcut(let s):
                    Button(s.label){ c.recording = id }.font(.system(size:14,weight:.semibold))
                case nil:
                    Button(app){ c.choose(id) }
                    Button(shortcut){ c.recording = id }
                    Button(url){ c.prefs.bindings[id] = .url("") }
                }
                Spacer(minLength:0)
                if let action {
                    Button { c.test(action) } label: { play }.buttonStyle(.plain)
                        .help(lang.text("action.run"))
                        .disabled({ if case .url(let t) = action { return Action.validURL(t) == nil };return false }())
                }
            }
        }.padding(.horizontal,12).frame(height:side == 0 ? 65:56)
    }
    func setting<Content:View>(_ icon:String, _ title:String, @ViewBuilder content:()->Content) -> some View {
        HStack(spacing:10){
            Image(systemName:icon).foregroundStyle(quiet).frame(width:20)
            Text(title)
            Spacer()
            content()
        }.frame(minHeight:35)
    }

    var preferences: some View {
        VStack(alignment:.leading,spacing:12){
            HStack {
                Text(lang.text("settings.title")).font(.headline)
                Spacer()
                Button(lang.text("settings.back")) { c.settings = false }
            }
            VStack(spacing:4) {
                setting("power",lang.text("settings.launch")){
                    Toggle("",isOn:Binding(get:{c.login},set:c.setLogin)).labelsHidden()
                }
                Divider()
                setting("menubar.rectangle",lang.text("settings.hide")){
                    Toggle("",isOn:$c.hideIcon).labelsHidden()
                }
                Text(lang.text("settings.reopen"))
                    .font(.caption).foregroundStyle(quiet).padding(.leading,30).frame(maxWidth:.infinity,alignment:.leading).fixedSize(horizontal:false,vertical:true)
                Divider().padding(.top,5)
                setting("globe",lang.text("settings.language")){
                    Picker("",selection:$c.prefs.language){
                        ForEach(Language.allCases,id:\.self){ l in Text(l.text("language.name")).tag(l) }
                    }.labelsHidden().frame(width:120)
                }
                Divider()
                setting("timer",lang.text("settings.interval")){
                    Slider(value:$c.prefs.milliseconds,in:200...600,step:25).frame(width:125)
                    Text(lang.text("settings.milliseconds",String(Int(c.prefs.milliseconds.rounded())))).monospacedDigit()
                }
                Divider()
                setting("hand.raised",lang.text("permission.title")){
                    if c.trusted {
                        Label(lang.text("permission.granted"),systemImage:"checkmark.circle.fill").foregroundStyle(.green)
                    } else {
                        Button(lang.text("permission.guide")){ c.requestAccess() }
                    }
                }
                if !c.trusted {
                    Text(lang.text("permission.recovery")).font(.caption).foregroundStyle(quiet)
                        .padding(.leading,30).frame(maxWidth:.infinity,alignment:.leading).fixedSize(horizontal:false,vertical:true)
                }
                if !c.trusted || (c.prefs.enabled && !c.listening) {
                    HStack(spacing:8) {
                        Button(lang.text("permission.retry")) { c.refresh() }
                        Button(lang.text("permission.relaunch")) { c.relaunch() }
                        Spacer()
                    }.padding(.leading,30).padding(.top,4).padding(.bottom,2)
                }
            }.toggleStyle(.switch).controlSize(.small).padding(.horizontal,14).padding(.vertical,7)
                .background(box(14).fill(field)).overlay(box(14).strokeBorder(line,lineWidth:0.8))
            if !c.message.isEmpty { Text(c.message).font(.caption).foregroundStyle(.secondary) }
            Button(lang.text("settings.quit")){ NSApp.terminate(nil) }
        }
    }
    var body: some View {
        VStack(spacing:16){
            header
            if c.settings {
                preferences
            } else {
                deck
                mode
                VStack(spacing:0) {
                    if split { row(1); Divider();row(2) } else { row(0) }
                }.background(box(14).fill(field)).overlay(box(14).strokeBorder(line,lineWidth:0.8))
                if !c.trusted {
                    setting("hand.raised",lang.text("permission.missing")) {
                        Button(lang.text("permission.guide")) { c.requestAccess() }
                    }
                } else if c.justGranted {
                    HStack(spacing:8) {
                        Image(systemName:"checkmark.circle.fill").foregroundStyle(.green)
                        Text(lang.text("permission.ready")).font(.system(size:12.5,weight:.medium)).foregroundStyle(.green)
                        Spacer()
                    }.padding(.horizontal,12).padding(.vertical,8)
                        .background(box(10).fill(Color.green.opacity(0.10)))
                }
            }
        }.padding(20).frame(width:454).fixedSize(horizontal:false,vertical:true)
            .background(Color(nsColor:.windowBackgroundColor)).tint(orange)
    }
}
struct KeyStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed ? 0.96:1).offset(y:configuration.isPressed ? 3:0)
    }
}
