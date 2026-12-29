import SwiftUI
import AVFoundation

private typealias LiveState<T> = SwiftUI.State<T>

struct LiveSurface:View {
    let engine:LiveEngine
    let item:LiveItem
    var desktop = false
    var moving = true
    @LiveState private var offset = 0.0
    @LiveState private var start = Date()
    private var running:Bool {
        moving && !engine.asleep && !engine.locked && (desktop ? engine.pauseReason == nil : !engine.galleryMinimized)
    }
    var body:some View {
        switch item {
        case .landscape(let scene):
            if desktop {
                DuneCanvas(scene:scene,time:engine.desktopClock.time)
            } else {
                TimelineView(.animation(minimumInterval:engine.mode.interval,paused:!running)) { tick in
                    DuneCanvas(scene:scene,time:offset+(running ? tick.date.timeIntervalSince(start)*engine.speed : 0))
                }
                .onChange(of:running) { _, now in
                    if !now { offset += Date().timeIntervalSince(start)*engine.speed }
                    start = Date()
                }
                .onChange(of:engine.speed) { old,_ in
                    if running { offset += Date().timeIntervalSince(start)*old }
                    start = Date()
                }
            }
        case .video(let file):
            MovieLoop(file:file,playing:running).background(.black)
        }
    }
}

private struct VideoStill: View {
    let file:URL
    @LiveState private var still:CGImage?
    @LiveState private var unavailable = false
    var body: some View {
        Color.black.overlay {
            if let still {
                Image(decorative:still,scale:1).resizable().scaledToFill()
            } else if unavailable {
                Label("Video unavailable",systemImage:"exclamationmark.triangle")
                    .foregroundStyle(.white).font(.caption)
            } else { ProgressView().controlSize(.small) }
        }.clipped().task(id:file) {
            let generator = AVAssetImageGenerator(asset:AVURLAsset(url:file))
            generator.appliesPreferredTrackTransform = true
            generator.maximumSize = CGSize(width:540,height:340)
            do {
                let frame = try await generator.image(at:.zero)
                if !Task.isCancelled { still = frame.image }
            } catch { if !Task.isCancelled { unavailable = true } }
        }
    }
}

struct MotionCard:View {
    let engine:LiveEngine
    let item:LiveItem
    @LiveState private var hovering = false
    var body:some View {
        Button { engine.selected = item; engine.error = "" } label: {
            VStack(alignment:.leading,spacing:6) {
                Color.clear.aspectRatio(1.7,contentMode:.fit)
                    .overlay {
                        if case .video(let file) = item, !hovering {
                            VideoStill(file:file)
                        } else { LiveSurface(engine:engine,item:item,moving:hovering) }
                    }
                    .clipShape(.rect(cornerRadius:13))
                    .overlay { if engine.selected == item {
                        RoundedRectangle(cornerRadius:16).stroke(Color.accentColor,lineWidth:2).padding(-3)
                    }}
                HStack {
                    Text(item.name).font(.headline).lineLimit(1)
                    Spacer()
                    if engine.active == item { Image(systemName:"waveform").foregroundStyle(Color.accentColor) }
                }
                Text(item.category).foregroundStyle(.secondary).font(.caption)
            }.contentShape(Rectangle())
        }.buttonStyle(.plain).onHover { hovering = $0 }
        .contextMenu {
            if case .video(let url) = item {
                Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([url]) }
                Button("Remove from Library") {
                    if engine.active == item { engine.stop() }
                    if engine.selected == item { engine.selected = .landscape(.afterglow) }
                    engine.videos.removeAll { $0 == url }
                }
            }
        }
    }
}

struct LiveGallery: View {
    @Bindable var engine:LiveEngine
    let allDisplays:Bool
    @LiveState private var preview = true
    @LiveState private var filter = "All"
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    var body:some View {
        ScrollViewReader { reader in
            ScrollView {
                VStack(alignment:.leading,spacing:18) {
                    Color.clear.aspectRatio(2.18,contentMode:.fit)
                        .overlay { LiveSurface(engine:engine,item:engine.selected,moving:preview) }
                        .overlay(alignment:.topTrailing) {
                            Button { preview.toggle() } label: {
                                Image(systemName:preview ? "pause.fill":"play.fill")
                                    .frame(width:34,height:34).background(.black.opacity(0.35),in:Circle())
                            }.buttonStyle(.plain).foregroundStyle(.white).padding(14).accessibilityLabel("Toggle preview")
                        }
                        .overlay(alignment:.bottom) {
                            HStack {
                                VStack(alignment:.leading,spacing:4) {
                                    Text(engine.selected.category.uppercased()).font(.caption.bold()).tracking(1.5)
                                    Text(engine.selected.name).font(.title.bold()).lineLimit(1)
                                }
                                Spacer()
                                Button { engine.start(all:allDisplays) } label: {
                                    Label(engine.cycling ? "Use Only This" : engine.active == engine.selected ? "Restart Live" : "Set Live Wallpaper",systemImage:"waveform")
                                        .font(.headline).padding(.horizontal,16).frame(height:38)
                                        .foregroundStyle(.black).background(.white,in:Capsule())
                                }.buttonStyle(.plain)
                            }.foregroundStyle(.white).padding(20).padding(.top,40)
                                .background(LinearGradient(colors:[.clear,.black.opacity(0.7)],startPoint:.top,endPoint:.bottom))
                        }.clipShape(.rect(cornerRadius:20)).id("liveTop")
                    HStack {
                        if case .landscape = engine.selected {
                            Label("Motion",systemImage:"wind")
                            Slider(value:$engine.speed,in:0.25...2).frame(maxWidth:145)
                            Text(engine.speed.formatted(.number.locale(Locale(identifier:"en")).precision(.fractionLength(1)))+"×").monospacedDigit()
                        } else { Label("Silent loop",systemImage:"speaker.slash") }
                        Spacer()
                        Button("Import Video",systemImage:"plus") { filter = "All"; engine.selectFiles() }
                            .keyboardShortcut("o")
                    }
                    DayCycleControls(engine:engine, allDisplays:allDisplays)
                    if let active = engine.active {
                        HStack {
                            Image(systemName:"waveform").foregroundStyle(Color.accentColor)
                            Text(active.name).lineLimit(1).font(.headline)
                            Text(engine.pauseReason ?? (active.category == "My Videos" ? "Playing on desktop" : "Playing · up to \(engine.mode.rawValue) fps")).foregroundStyle(.secondary)
                            Spacer()
                            Button(engine.manual ? "Resume":"Pause") { engine.manual.toggle() }
                            Button("Stop") { engine.stop() }
                        }.padding(12).background(.quaternary,in:.rect(cornerRadius:12))
                    }
                    if !engine.error.isEmpty { Text(engine.error).foregroundStyle(.red) }
                    HStack {
                        Text("Motion Library").font(.title2.bold())
                        Spacer()
                        Picker("Category",selection:$filter) {
                            Text("All").tag("All")
                            ForEach(Landscape.allCases) { scene in Text(scene.category).tag(scene.category) }
                            Text("My Videos").tag("My Videos")
                        }.labelsHidden().frame(width:150)
                    }
                    if filter == "My Videos" && engine.videos.isEmpty {
                        Text("Import a local MP4 or MOV to get started.").foregroundStyle(.secondary)
                    }
                    LazyVGrid(columns:[GridItem(.adaptive(minimum:160),spacing:16)],spacing:18) {
                        ForEach(engine.collection.filter { filter == "All" || $0.category == filter }) { item in
                            MotionCard(engine:engine,item:item)
                        }
                    }
                    Text("Live wallpapers run while Duinlicht is open. Your regular wallpaper returns when you stop playback.").font(.callout).foregroundStyle(.secondary)
                }.padding(24)
            }.onChange(of:engine.selected) { _,_ in
                preview = true
                withAnimation(reduceMotion ? nil : .easeInOut(duration:0.25)) { reader.scrollTo("liveTop",anchor:.top) }
            }
        }
    }
}

private struct DayCycleControls: View {
    let engine: LiveEngine
    let allDisplays: Bool
    @LiveState private var expanded = false

    var body: some View {
        VStack(alignment:.leading, spacing:10) {
            HStack {
                Button { expanded.toggle() } label: {
                    Label("Day Cycle", systemImage:"sun.horizon").font(.headline)
                    Image(systemName:expanded ? "chevron.up" : "chevron.down").font(.caption)
                }.buttonStyle(.plain)
                Spacer()
                Toggle("Day Cycle", isOn:Binding(get:{ engine.cycling }, set:{ enabled in
                    if enabled { engine.start(all:allDisplays, cycle:true) }
                    else { engine.stop() }
                })).labelsHidden().toggleStyle(.switch)
            }
            Text("Switch scenes by local time and resume when Duinlicht opens.")
                .font(.callout).foregroundStyle(.secondary)
            if expanded {
                ForEach(DayPart.allCases, id: \.self) { part in
                    HStack {
                        Text(String(format:"%02d:00", part.rawValue)).monospacedDigit().foregroundStyle(.secondary)
                        Text(part.title)
                        Spacer()
                        Picker(part.title, selection:Binding(get:{ engine.scene(for:part) },
                            set:{ engine.choose($0, for:part) })) {
                            ForEach(Landscape.allCases) { scene in Text(scene.rawValue).tag(scene) }
                        }.labelsHidden().frame(width:170)
                    }
                }
            }
        }.padding(14).background(.quaternary,in:.rect(cornerRadius:12))
    }
}
