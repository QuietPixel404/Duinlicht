import SwiftUI
import ServiceManagement

@main struct Wallpapers: App {
    @LocalState private var library = Library()
    @LocalState private var timer: Timer?
    var body: some Scene {
        Window("Duinlicht",id:"gallery") {
            Gallery(model:library)
                .background(GalleryWindowReader(engine:library.live))
                .environment(\.locale, Locale(identifier:"en"))
                .preferredColorScheme(library.scheme)
                .onAppear { NSApp.activate(ignoringOtherApps:true) }
        }.defaultSize(width:1120,height:800)
        .windowToolbarStyle(.unified)
        MenuBarExtra("Duinlicht",systemImage:"photo.on.rectangle.angled") {
            QuickMenu(model:library).environment(\.locale, Locale(identifier:"en"))
        }
    }
    init() {
        let model = Library()
        _library = State(initialValue:model)
        Task { @MainActor in model.live.restoreCycle(all:model.allScreens) }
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
        Button("Open Gallery") { open(id:"gallery"); NSApp.activate(ignoringOtherApps:true) }
        Button("Open Live Studio") {
            model.show("Live Studio")
            open(id:"gallery")
            NSApp.activate(ignoringOtherApps:true)
        }
        if model.live.active != nil {
            if model.live.cycling { Text("Day Cycle · " + (model.live.active?.name ?? "")) }
            Button(model.live.manual ? "Resume Live Wallpaper" : "Pause Live Wallpaper") { model.live.manual.toggle() }
            if case .landscape = model.live.active {
                Button("Copy Playback Stats") {
                    let pasteboard = NSPasteboard.general
                    pasteboard.clearContents()
                    pasteboard.setString(model.live.desktopClock.report,forType:.string)
                }
            }
            Button("Stop Live Wallpaper") { model.live.stop() }
        }
        Button("Random Wallpaper") {
            if let p = (model.favorites.isEmpty ? Photo.picks : model.favorites).randomElement() { model.apply(p) }
        }.disabled(model.busy)
        if !model.message.isEmpty { Text(model.message) }
        Divider()
        Button("Quit Duinlicht") { NSApp.terminate(nil) }.keyboardShortcut("q")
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
                        Button("Try Again",systemImage:"arrow.clockwise") { retry += 1 }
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
    @AppStorage("tileWidth") private var tileWidth = 210.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let colors:[String:Color] = ["Popular":.orange,"Latest":.blue,"Random":.purple,
        "Favorites":.pink,"Nature":.green,"Oceans":.cyan,"Mountains":.teal,"Duinlicht":.orange,
        "Architecture":.indigo,"Minimalism":.mint,"History":.secondary]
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
            List(selection:Binding<String?>(get:{model.filtering ? nil : model.section},set:{ if let name = $0, model.filtering || name != model.section { model.show(name) } })) {
                Section("Library") {
                    row("Home","house")
                    row("Live Studio","waveform")
                    row("Duinlicht","sun.horizon")
                    row("On This Mac","desktopcomputer")
                    if !model.imported.isEmpty { row("Imported","photo.stack") }
                    Button { model.show("Favorites") } label: {
                        HStack {
                            Label("Favorites", systemImage:"heart.fill")
                            Spacer(minLength:4)
                            Text(model.favorites.count.formatted()).monospacedDigit()
                        }
                        .frame(maxWidth:.infinity, minHeight:24, alignment:.leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Favorites")
                    .accessibilityValue(Text(model.favorites.count.formatted()))
                    .tag("Favorites")
                    row("History","clock")
                }
                Section("Collections") {
                    ForEach(model.albums) { album in
                        Label(album.name,systemImage:"rectangle.stack").lineLimit(1)
                            .badge(album.photos.count).tag(album.key)
                            .contextMenu { AlbumActions(model:model,album:album) }
                    }
                    Button("New Collection",systemImage:"plus") { model.draft = AlbumDraft() }
                        .buttonStyle(.plain).keyboardShortcut("n")
                }
                Section("Wallhaven") {
                    row("Popular","flame")
                    row("Latest","clock.badge.checkmark")
                    row("Random","shuffle")
                }
                Section("Categories") {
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
                Button("Settings",systemImage:"gearshape") { settings = true }
                    .buttonStyle(.plain).keyboardShortcut(",").frame(maxWidth:.infinity,alignment:.leading).padding()
            }
        } detail: {
            if model.section == "Home" && !model.filtering {
                StudioHome(model:model)
            } else if model.section == "Live Studio" && !model.filtering {
                LiveGallery(engine:model.live,allDisplays:model.allScreens)
            } else if model.online && model.items.isEmpty {
                if model.pending {
                    ProgressView("Loading Wallhaven…")
                } else {
                    ContentUnavailableView {
                        Label(model.issue.isEmpty ? "No results" : "Wallhaven",systemImage:"magnifyingglass")
                    } description: {
                        Text(model.issue.isEmpty ? "Try another search. Only landscape images rated SFW at 4K or higher are shown." : model.issue)
                    } actions: {
                        Button("Try Again") { model.load(model.next ?? 1) }
                    }
                }
            } else if model.items.isEmpty {
                if let album = model.album {
                    ContentUnavailableView {
                        Label(album.name,systemImage:"rectangle.stack")
                    } description: {
                        Text("Open a photo and use the collection button to add it here.")
                    } actions: {
                        Button("Browse Duinlicht") { model.show("Duinlicht") }
                    }
                } else {
                ContentUnavailableView(model.section,systemImage:model.section == "Favorites" ? "heart" : "photo",
                    description:Text(model.section == "History" ? "Wallpapers you’ve used will appear here." : "Click the heart on a wallpaper to save it here."))
                }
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
                                Button("Refresh",systemImage:"arrow.clockwise") { model.refresh() }
                                    .labelStyle(.iconOnly).buttonStyle(.borderless).help("Refresh")
                                Divider().frame(height:15).padding(.horizontal,3)
                            }
                            Image(systemName:"square.grid.3x3").foregroundStyle(.secondary)
                            Slider(value:$tileWidth,in:115...245,step:5).frame(width:85)
                                .controlSize(.small).accessibilityLabel("Thumbnail size")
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
                                Button("Load More") { model.load(next) }.frame(maxWidth:.infinity)
                            }
                        }
                    }.padding(24)
                }.id(model.section + "|" + model.query)
                }
            }
        }
        .navigationTitle(model.filtering ? "Search" : model.heading)
        .onAppear { if model.online && model.feed.isEmpty { model.refresh() } }
        .frame(minWidth:815,minHeight:580)
        .toolbar {
            if model.section != "Live Studio" {
            Button("Add Photos",systemImage:"plus") { model.addPhotos() }.keyboardShortcut("o")
            HStack(spacing:8) {
                Button("Search Photos",systemImage:"magnifyingglass") { searchFocus = true }
                    .keyboardShortcut("f").labelStyle(.iconOnly).buttonStyle(.plain)
                TextField("Search Wallhaven",text:Binding(get:{model.query},set:{ model.query = $0; model.refresh() }))
                    .focused($searchFocus).textFieldStyle(.plain).frame(width:185)
                    .onExitCommand { model.query = ""; model.refresh(); searchFocus = false }
                if !model.query.isEmpty {
                    Button("Clear Search",systemImage:"xmark.circle.fill") { model.query = ""; model.refresh() }
                        .buttonStyle(.plain).labelStyle(.iconOnly)
                }
            }.padding(.horizontal,10).padding(.vertical,6)
                .background(.quaternary.opacity(0.55),in:Capsule())
                .overlay { Capsule().strokeBorder(searchFocus ? Color.accentColor.opacity(0.75) : .clear,lineWidth:1.5) }
            if let album = model.album, !model.filtering {
                Menu("Collection",systemImage:"ellipsis.circle") { AlbumActions(model:model,album:album) }
            }
            if model.section != "Home" || model.filtering {
            Button("Surprise Me",systemImage:"shuffle") {
                if let p = model.items.filter({$0 != model.selected}).randomElement() { model.selected = p }
            }.disabled(model.items.count < 2)
            Button("Save As…",systemImage:"square.and.arrow.down") { model.apply(model.selected,export:true) }
                .keyboardShortcut("s").disabled(model.items.isEmpty || model.busy)
            }
            }
        }
        .sheet(item:$model.draft) { draft in AlbumEditor(model:model,draft:draft) }
        .alert("Delete collection?",isPresented:Binding(get:{model.deleting != nil},set:{ if !$0 { model.deleting = nil } }),presenting:model.deleting) { album in
            Button("Delete",role:.destructive) { model.deleteAlbum(album) }
            Button("Cancel",role:.cancel) {}
        } message: { album in Text("“" + album.name + "” will be removed. Original photos and favorites will stay.") }
        .sheet(isPresented:$settings) { Preferences(model:model) }
        .safeAreaInset(edge:.bottom) {
            if model.busy { ProgressView().controlSize(.small).padding() }
            else if !model.message.isEmpty {
                HStack {
                    Text(model.message)
                    Spacer()
                    Button("Dismiss",systemImage:"xmark.circle.fill") { model.message = "" }.labelStyle(.iconOnly).buttonStyle(.plain)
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
                Text("Settings").font(.title2.bold())
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.defaultAction)
            }.padding([.horizontal,.top],20)
            Form {
                Section {
                    Picker("Appearance",selection:$model.theme) {
                        ForEach(["System","Light","Dark"],id:\.self) { Text($0) }
                    }.pickerStyle(.segmented)
                    Toggle("Open at Login",isOn:Binding(get:{login},set:{ enabled in
                        do {
                            if enabled { try SMAppService.mainApp.register() }
                            else { try SMAppService.mainApp.unregister() }
                            login = SMAppService.mainApp.status == .enabled
                            errorText = enabled && !login ? "Check Login Items & Extensions in System Settings." : ""
                        } catch { errorText = "Could not update login settings. Check Login Items & Extensions in System Settings." }
                    }))
                    if !errorText.isEmpty { Text(errorText).foregroundStyle(.red) }
                }
                Section {
                    Toggle("Use all displays",isOn:$model.allScreens)
                    Picker("Change wallpaper",selection:$model.interval) {
                        Text("Never").tag(0)
                        Text("Hourly").tag(1)
                        Text("Daily").tag(24)
                        Text("Weekly").tag(168)
                    }
                    Text("While Duinlicht is running, it rotates through your favorites. If you have none, it uses the built-in collection.").foregroundStyle(.secondary)
                }
                Section("Live Studio") {
                    Picker("Scene frame rate",selection:$model.live.mode) {
                        ForEach(PlaybackMode.allCases,id:\.self) { mode in
                            Text("\(mode.label) · \(mode.rawValue) fps").tag(mode)
                        }
                    }
                    Text("Eco uses fewer frames without slowing motion. Imported videos keep their original frame rate.").foregroundStyle(.secondary)
                    Toggle("Pause when all desktops are covered",isOn:$model.live.pauseHidden)
                    Toggle("Pause on battery",isOn:$model.live.batteryPause)
                    Toggle("Pause for full-screen apps",isOn:$model.live.fullPause)
                    Text("Desktop motion pauses when your Mac locks. Live playback takes priority over photo rotation.").foregroundStyle(.secondary)
                }
                Section("Wallpaper Source") {
                    Text("Wallhaven · 4K+ · SFW").font(.headline)
                    Text("Press ⌘F to search Wallhaven. Your search terms are sent to Wallhaven. Only landscape images of at least 3840 × 2160 are shown.").foregroundStyle(.secondary)
                }
            }.formStyle(.grouped)
        }.frame(width:510,height:610).preferredColorScheme(model.scheme)
    }
}
private typealias LocalState<Value> = SwiftUI.State<Value>

private struct GalleryWindowReader: NSViewRepresentable {
    let engine: LiveEngine
    final class Reader: NSView {
        weak var engine: LiveEngine?
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window else { return }
            DispatchQueue.main.async { [weak self, weak window] in
                guard let window, self?.window === window else { return }
                self?.engine?.observeGallery(window)
            }
        }
    }
    func makeNSView(context: Context) -> Reader {
        let view = Reader()
        view.engine = engine
        return view
    }
    func updateNSView(_ view: Reader, context: Context) { view.engine = engine }
}
