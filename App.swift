import SwiftUI
import ServiceManagement

@main struct Wallpapers: App {
    @LocalState private var library = Library()
    @LocalState private var timer: Timer?
    var body: some Scene {
        Window("Duinlicht",id:"gallery") {
            Gallery(model:library)
                .preferredColorScheme(library.scheme)
                .onAppear { NSApp.activate(ignoringOtherApps:true) }
        }.defaultSize(width:1010,height:755)
        .windowToolbarStyle(.unified)
        MenuBarExtra("Duinlicht",systemImage:"photo.on.rectangle.angled") {
            QuickMenu(model:library)
        }
    }
    init() {
        let model = Library()
        _library = State(initialValue:model)
        let clock = Timer.scheduledTimer(withTimeInterval:60,repeats:true) { _ in
            Task { @MainActor in model.tick() }
        }
        clock.tolerance = 5
        _timer = State(initialValue:clock)
    }
}

struct QuickMenu: View {
    let model:Library
    @Environment(\.openWindow) var open
    var body: some View {
        Button("Open galerij") { open(id:"gallery"); NSApp.activate(ignoringOtherApps:true) }
        Button("Willekeurige achtergrond") {
            if let p = (model.favorites.isEmpty ? Photo.picks : model.favorites).randomElement() { model.apply(p) }
        }.disabled(model.busy)
        if !model.message.isEmpty { Text(model.message) }
        Divider()
        Button("Stop Duinlicht") { NSApp.terminate(nil) }.keyboardShortcut("q")
    }
}

struct PreviewImage: View {
    let photo: Photo
    var width = 480
    @LocalState private var image:CGImage?
    @LocalState private var failed = false
    @LocalState private var retry = 0
    var body: some View {
        Rectangle().fill(.quaternary)
            .overlay {
                if let image {
                    Image(decorative:image,scale:1).resizable().scaledToFill()
                } else if failed {
                    if width > 500 {
                        Button("Opnieuw laden",systemImage:"arrow.clockwise") { retry += 1 }
                    } else { Image(systemName:"icloud.slash") }
                } else { ProgressView().controlSize(.small) }
            }.clipped()
            .task(id:photo.id + String(retry)) {
                failed = false
                image = nil
                do {
                    let result = try await Network.preview(photo,width:width)
                    if !Task.isCancelled { image = result }
                } catch { if !Task.isCancelled { failed = true } }
            }
    }
}

struct Gallery: View {
    @Bindable var model: Library
    @LocalState private var settings = false
    @FocusState private var searchFocus: Bool
    @AppStorage("tileWidth") private var tileWidth = 160.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let colors:[String:Color] = ["Populair":.orange,"Nieuwste":.blue,"Willekeurig":.purple,
        "Favorieten":.pink,"Natuur":.green,"Oceanen":.cyan,"Bergen":.teal,"Duinlicht":.orange,
        "Architectuur":.indigo,"Minimalisme":.mint,"Geschiedenis":.secondary]
    func row(_ title:String,_ symbol:String) -> some View {
        Label {
            Text(title)
        } icon: {
            Image(systemName:symbol).symbolVariant(.fill)
                .foregroundStyle(model.section == title && !model.filtering ? Color.primary : colors[title] ?? Color.accentColor)
        }.tag(title)
    }
    var body: some View {
        NavigationSplitView {
            List(selection:Binding<String?>(get:{model.filtering ? nil : model.section},set:{ if let name = $0 { model.show(name) } })) {
                Section("Bibliotheek") {
                    row("Duinlicht","sun.horizon")
                    row("Op deze Mac","desktopcomputer")
                    if !model.imported.isEmpty { row("Geïmporteerd","photo.stack") }
                    row("Favorieten","heart").badge(model.favorites.count)
                    row("Geschiedenis","clock")
                }
                Section("Wallhaven") {
                    row("Populair","flame")
                    row("Nieuwste","clock.badge.checkmark")
                    row("Willekeurig","shuffle")
                }
                Section("Categorieën") {
                    ForEach(Topic.all) { topic in row(topic.id,topic.symbol) }
                }

            }.listStyle(.sidebar).navigationSplitViewColumnWidth(min:175,ideal:204,max:245)
            .safeAreaInset(edge:.top) {
                HStack(spacing:7) {
                    Image(nsImage:NSApp.applicationIconImage).resizable().frame(width:36,height:36)
                    Text("Duinlicht").font(.title3.bold())
                    Spacer()
                }.padding(.horizontal,12).padding(.bottom,5)
            }
            .safeAreaInset(edge:.bottom) {
                Button("Instellingen",systemImage:"gearshape") { settings = true }
                    .buttonStyle(.plain).keyboardShortcut(",").frame(maxWidth:.infinity,alignment:.leading).padding()
            }
        } detail: {
            if model.online && model.items.isEmpty {
                if model.pending {
                    ProgressView("Wallhaven laden…")
                } else {
                    ContentUnavailableView {
                        Label(model.issue.isEmpty ? "Geen resultaten" : "Wallhaven",systemImage:"magnifyingglass")
                    } description: {
                        Text(model.issue.isEmpty ? "Probeer een andere zoekterm. Alleen liggende SFW-afbeeldingen vanaf 4K worden getoond." : model.issue)
                    } actions: {
                        Button("Opnieuw laden") { model.load(model.next ?? 1) }
                    }
                }
            } else if model.items.isEmpty {
                ContentUnavailableView(model.section,systemImage:model.section == "Favorieten" ? "heart" : "photo",
                    description:Text(model.section == "Geschiedenis" ? "Hier zie je eerder ingestelde achtergronden." : "Kies een foto en klik op het hartje om hem te bewaren."))
            } else {
                ScrollViewReader { reader in
                ScrollView {
                    VStack(alignment:.leading,spacing:18) {
                        FeaturedPhoto(model:model,photo:model.selected).id("preview")
                        HStack {
                            Text(model.filtering ? model.query : model.heading).font(.title2.bold()).lineLimit(1)
                            Text(model.items.count.formatted()).font(.callout.monospacedDigit()).foregroundStyle(.secondary)
                            Spacer()
                            if model.online {
                                Text("4K+  ·  SFW").font(.caption.weight(.medium)).foregroundStyle(.secondary)
                                Button("Vernieuw",systemImage:"arrow.clockwise") { model.refresh() }
                                    .labelStyle(.iconOnly).buttonStyle(.borderless).help("Vernieuw")
                                Divider().frame(height:15).padding(.horizontal,3)
                            }
                            Image(systemName:"square.grid.3x3").foregroundStyle(.secondary)
                            Slider(value:$tileWidth,in:115...245,step:5).frame(width:85)
                                .controlSize(.small).accessibilityLabel("Grootte van miniaturen")
                            Image(systemName:"square.grid.2x2").foregroundStyle(.secondary)
                        }
                        LazyVGrid(columns:[GridItem(.adaptive(minimum:tileWidth),spacing:14)],spacing:14) {
                            ForEach(model.items) { p in
                                PhotoTile(model:model,photo:p) {
                                    model.selected = p
                                    model.message = ""
                                    withAnimation(reduceMotion ? nil : .easeInOut(duration:0.28)) {
                                        reader.scrollTo("preview",anchor:.top)
                                    }
                                }
                                .onAppear {
                                    if model.online, model.issue.isEmpty, p.id == model.feed.last?.id, let page = model.next {
                                        model.load(page)
                                    }
                                }
                            }
                        }
                        if model.online {
                            if !model.issue.isEmpty { Text(model.issue).foregroundStyle(.secondary) }
                            if model.pending { ProgressView().frame(maxWidth:.infinity) }
                            else if let next = model.next {
                                Button("Meer laden") { model.load(next) }.frame(maxWidth:.infinity)
                            }
                        }
                    }.padding(24)
                }.id(model.section + "|" + model.query)
                }
            }
        }
        .navigationTitle(model.filtering ? "Zoeken" : model.heading)
        .onAppear { if model.online && model.feed.isEmpty { model.refresh() } }
        .frame(minWidth:815,minHeight:580)
        .toolbar {
            Button("Foto’s toevoegen",systemImage:"plus") { model.addPhotos() }.keyboardShortcut("o")
            HStack(spacing:8) {
                Button("Zoek foto’s",systemImage:"magnifyingglass") { searchFocus = true }
                    .keyboardShortcut("f").labelStyle(.iconOnly).buttonStyle(.plain)
                TextField("Zoek op Wallhaven",text:Binding(get:{model.query},set:{ model.query = $0; model.refresh() }))
                    .focused($searchFocus).textFieldStyle(.plain).frame(width:185)
                    .onExitCommand { model.query = ""; model.refresh(); searchFocus = false }
                if !model.query.isEmpty {
                    Button("Wis zoekopdracht",systemImage:"xmark.circle.fill") { model.query = ""; model.refresh() }
                        .buttonStyle(.plain).labelStyle(.iconOnly)
                }
            }.padding(.horizontal,10).padding(.vertical,6)
                .background(.quaternary.opacity(0.55),in:Capsule())
                .overlay { Capsule().strokeBorder(searchFocus ? Color.accentColor.opacity(0.75) : .clear,lineWidth:1.5) }
            Button("Verras me",systemImage:"shuffle") {
                if let p = model.items.filter({$0 != model.selected}).randomElement() { model.selected = p }
            }.disabled(model.items.count < 2)
            Button("Bewaar als…",systemImage:"square.and.arrow.down") { model.apply(model.selected,export:true) }
                .keyboardShortcut("s").disabled(model.items.isEmpty || model.busy)
        }
        .sheet(isPresented:$settings) { Preferences(model:model) }
        .safeAreaInset(edge:.bottom) {
            if model.busy { ProgressView().controlSize(.small).padding() }
            else if !model.message.isEmpty {
                HStack {
                    Text(model.message)
                    Spacer()
                    Button("Sluit",systemImage:"xmark.circle.fill") { model.message = "" }.labelStyle(.iconOnly).buttonStyle(.plain)
                }.padding().background(.bar)
            }
        }
    }
}

struct Preferences: View {
    @Bindable var model:Library
    @Environment(\.dismiss) var dismiss
    @LocalState private var login = SMAppService.mainApp.status == .enabled
    @LocalState private var errorText = ""
    var body: some View {
        VStack {
            HStack {
                Text("Instellingen").font(.title2.bold())
                Spacer()
                Button("Gereed") { dismiss() }.keyboardShortcut(.defaultAction)
            }.padding([.horizontal,.top],20)
            Form {
                Section {
                    Picker("Weergave",selection:$model.theme) {
                        ForEach(["Systeem","Licht","Donker"],id:\.self) { Text($0) }
                    }.pickerStyle(.segmented)
                    Toggle("Open bij inloggen",isOn:Binding(get:{login},set:{ enabled in
                        do {
                            if enabled { try SMAppService.mainApp.register() }
                            else { try SMAppService.mainApp.unregister() }
                            login = SMAppService.mainApp.status == .enabled
                            errorText = enabled && !login ? "Controleer Inloggen en extensies in Systeeminstellingen." : ""
                        } catch { errorText = error.localizedDescription }
                    }))
                    if !errorText.isEmpty { Text(errorText).foregroundStyle(.red) }
                }
                Section {
                    Toggle("Gebruik alle beeldschermen",isOn:$model.allScreens)
                    Picker("Wissel automatisch",selection:$model.interval) {
                        Text("Nooit").tag(0)
                        Text("Elk uur").tag(1)
                        Text("Dagelijks").tag(24)
                        Text("Wekelijks").tag(168)
                    }
                    Text("Zolang de app draait, kiest hij uit je favorieten. Zonder favorieten gebruikt hij de collectie Duinlicht.").foregroundStyle(.secondary)
                }
                Section("Fotobron") {
                    Text("Wallhaven · 4K+ · SFW").font(.headline)
                    Text("Zoek met ⌘F. Wallhaven ontvangt je zoekterm. Probeer ook Engelse woorden. Alleen liggende afbeeldingen vanaf 3840 × 2160 worden getoond.").foregroundStyle(.secondary)
                }
            }.formStyle(.grouped)
        }.frame(width:490,height:490).preferredColorScheme(model.scheme)
    }
}
private typealias LocalState<Value> = SwiftUI.State<Value>
