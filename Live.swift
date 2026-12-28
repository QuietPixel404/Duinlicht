import SwiftUI
import AVFoundation
import IOKit.ps

enum LiveItem: Hashable, Identifiable {
    case landscape(Landscape)
    case video(URL)
    var id:String {
        switch self {
        case .landscape(let scene): scene.id
        case .video(let file): file.absoluteString
        }
    }
    var name:String {
        switch self {
        case .landscape(let scene): scene.rawValue
        case .video(let url): url.deletingPathExtension().lastPathComponent
        }
    }
    var category:String {
        switch self {
        case .landscape(let scene): scene.category
        case .video: "My Videos"
        }
    }
}

@MainActor final class LoopView: NSView {
    let player = AVQueuePlayer()
    let surface = AVPlayerLayer()
    var looper:AVPlayerLooper?
    var url:URL?
    var running = false
    var task:Task<Void,Never>?
    override init(frame:NSRect) {
        super.init(frame:frame)
        wantsLayer = true
        player.isMuted = true
        surface.player = player
        surface.videoGravity = .resizeAspectFill
        layer?.addSublayer(surface)
    }
    required init?(coder:NSCoder) { nil }
    override func layout() { super.layout(); surface.frame = bounds }
    func reset() {
        task?.cancel()
        player.pause()
        looper?.disableLooping()
        looper = nil
        player.removeAllItems()
    }
    static func silentAsset(_ url:URL) async throws -> AVMutableComposition {
        let asset = AVURLAsset(url:url)
        let composition = AVMutableComposition()
        guard let video = try await asset.loadTracks(withMediaType:.video).first,
              let track = composition.addMutableTrack(withMediaType:.video,preferredTrackID:kCMPersistentTrackID_Invalid)
        else { throw ServiceError(reason:"Choose a playable MP4 or MOV video.") }
        let range = try await video.load(.timeRange)
        guard range.duration.seconds > 0, range.duration.seconds.isFinite else {
            throw ServiceError(reason:"This video has no playable duration.")
        }
        try track.insertTimeRange(range,of:video,at:.zero)
        track.preferredTransform = try await video.load(.preferredTransform)
        return composition
    }
    func update(_ file:URL, playing:Bool) {
        running = playing
        if file == url {
            if running { player.play() } else { player.pause() }
            return
        }
        reset()
        url = file
        task = Task { [weak self] in
            guard let asset = try? await Self.silentAsset(file), let self, !Task.isCancelled else { return }
            self.looper = AVPlayerLooper(player:self.player,templateItem:AVPlayerItem(asset:asset))
            if self.running { self.player.play() }
        }
    }
}

struct MovieLoop: NSViewRepresentable {
    let file:URL
    let playing:Bool
    func makeNSView(context:Context) -> LoopView { LoopView(frame:.zero) }
    func updateNSView(_ view:LoopView,context:Context) { view.update(file,playing:playing) }
    static func dismantleNSView(_ view:LoopView, coordinator:()) { view.reset() }
}

enum DayPart: Int, CaseIterable {
    case morning = 6, afternoon = 12, evening = 18, night = 22

    static func at(hour: Int) -> DayPart {
        allCases.last { $0.rawValue <= hour } ?? .night
    }
    static var current: DayPart { at(hour: Calendar.current.component(.hour, from: Date())) }
    var title: String {
        switch self {
        case .morning: "Morning"
        case .afternoon: "Afternoon"
        case .evening: "Evening"
        case .night: "Night"
        }
    }
    var fallback: Landscape {
        switch self {
        case .morning: .blossom
        case .afternoon: .breeze
        case .evening: .afterglow
        case .night: .moon
        }
    }
}

@MainActor @Observable final class LiveEngine: NSObject {
    var videos = (UserDefaults.standard.array(forKey:"liveVideos") as? [String] ?? []).map { URL(fileURLWithPath:$0) } {
        didSet { UserDefaults.standard.set(videos.map(\.path),forKey:"liveVideos") }
    }
    var selected:LiveItem = .landscape(.afterglow)
    var active:LiveItem?
    var manual = false
    var locked = false
    var asleep = false
    var fullscreen = false
    var battery = false
    var batteryPause = UserDefaults.standard.object(forKey:"batteryPause") as? Bool ?? true {
        didSet { UserDefaults.standard.set(batteryPause,forKey:"batteryPause"); check() }
    }
    var fullPause = UserDefaults.standard.object(forKey:"fullPause") as? Bool ?? true {
        didSet { UserDefaults.standard.set(fullPause,forKey:"fullPause"); check() }
    }
    var speed = min(2, max(0.25, UserDefaults.standard.object(forKey:"motionSpeed") as? Double ?? 1.0)) {
        didSet { UserDefaults.standard.set(speed, forKey:"motionSpeed") }
    }
    private(set) var cycling = false
    private var choices = UserDefaults.standard.dictionary(forKey:"dayScenes") as? [String:String] ?? [:]
    func scene(for part: DayPart) -> Landscape {
        choices[part.title].flatMap(Landscape.init(rawValue:)) ?? part.fallback
    }
    func choose(_ scene: Landscape, for part: DayPart) {
        choices[part.title] = scene.rawValue
        UserDefaults.standard.set(choices, forKey:"dayScenes")
        check()
    }
    func restoreCycle(all: Bool) {
        guard UserDefaults.standard.bool(forKey:"dayCycle"), active == nil else { return }
        start(all:all, cycle:true)
    }
    var pauseReason:String? {
        if manual { return "Paused" }
        if asleep || locked { return "Display asleep or locked" }
        if batteryPause && battery { return "Paused on battery" }
        if fullPause && fullscreen { return "Paused for full screen" }
        return nil
    }
    var error = ""
    var allDisplays = false
    @ObservationIgnored private var panels:[NSWindow] = []
    @ObservationIgnored private var monitor:Timer?
    var collection:[LiveItem] { Landscape.allCases.map(LiveItem.landscape) + videos.map(LiveItem.video) }
    override init() {
        super.init()
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(self,selector:#selector(sleepNow),name:NSWorkspace.screensDidSleepNotification,object:nil)
        center.addObserver(self,selector:#selector(wake),name:NSWorkspace.screensDidWakeNotification,object:nil)
        center.addObserver(self,selector:#selector(lock),name:NSWorkspace.sessionDidResignActiveNotification,object:nil)
        center.addObserver(self,selector:#selector(unlock),name:NSWorkspace.sessionDidBecomeActiveNotification,object:nil)
        let dc = DistributedNotificationCenter.default()
        dc.addObserver(self,selector:#selector(lock),name:.init("com.apple.screenIsLocked"),object:nil)
        dc.addObserver(self,selector:#selector(unlock),name:.init("com.apple.screenIsUnlocked"),object:nil)
        NotificationCenter.default.addObserver(self,selector:#selector(rebuild),name:NSApplication.didChangeScreenParametersNotification,object:nil)
    }
    @objc func sleepNow() { asleep = true }
    @objc func wake() { asleep = false; check() }
    @objc func lock() { locked = true }
    @objc func unlock() { locked = false; check() }
    func check() {
        guard active != nil, !locked, !asleep, !manual else { return }
        if let source = IOPSCopyPowerSourcesInfo()?.takeRetainedValue() {
            battery = IOPSGetProvidingPowerSourceType(source)?.takeUnretainedValue() as String? == "Battery Power"
        }
        fullscreen = fullPause && Self.covered()
        if cycling && pauseReason == nil {
            let next = LiveItem.landscape(scene(for:.current))
            if next != active {
                if selected == active { selected = next }
                active = next
                rebuild()
            }
        }
    }
    static func covered() -> Bool {
        guard let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier,
              pid != ProcessInfo.processInfo.processIdentifier,
              let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly,.excludeDesktopElements],kCGNullWindowID) as? [[String:Any]] else { return false }
        let displays = NSScreen.screens.compactMap { screen -> CGRect? in
            guard let id = screen.deviceDescription[.init("NSScreenNumber")] as? UInt32 else { return nil }
            return CGDisplayBounds(id)
        }
        return windows.contains { window in
            guard window[kCGWindowOwnerPID as String] as? Int32 == pid,
                  window[kCGWindowLayer as String] as? Int == 0,
                  let dict = window[kCGWindowBounds as String] as? NSDictionary,
                  let frame = CGRect(dictionaryRepresentation:dict) else { return false }
            return displays.contains { frame.contains($0.insetBy(dx:2,dy:2)) }
        }
    }
    func selectFiles() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.mpeg4Movie,.quickTimeMovie]
        panel.allowsMultipleSelection = true
        panel.prompt = "Add Videos"
        guard panel.runModal() == .OK else { return }
        let files = panel.urls
        error = ""
        Task {
            for file in files {
                guard (try? await LoopView.silentAsset(file)) != nil else {
                    error = "Could not read " + file.lastPathComponent
                    continue
                }
                if !videos.contains(file) { videos.append(file) }
                selected = .video(file)
            }
        }
    }
    func start(all:Bool, cycle:Bool = false) {
        if cycle { selected = .landscape(scene(for:.current)) }
        if case .video(let file) = selected, !FileManager.default.isReadableFile(atPath:file.path) {
            error = "Video unavailable. Add the file again."
            return
        }
        stop()
        error = ""
        allDisplays = all
        cycling = cycle
        UserDefaults.standard.set(cycle, forKey:"dayCycle")
        active = selected
        check()
        rebuild()
        monitor = Timer.scheduledTimer(withTimeInterval:3,repeats:true) { [weak self] _ in
            Task { @MainActor in self?.check() }
        }
    }
    @objc func rebuild() {
        guard let active else { return }
        closePanels()
        for screen in NSScreen.screens.prefix(allDisplays ? NSScreen.screens.count : 1) {
            let window = NSWindow(contentRect:screen.frame,styleMask:.borderless,backing:.buffered,defer:false)
            window.isReleasedWhenClosed = false
            window.hasShadow = false
            window.level = NSWindow.Level(rawValue:Int(CGWindowLevelForKey(.desktopWindow))+1)
            window.collectionBehavior = [.canJoinAllSpaces,.stationary,.ignoresCycle]
            window.ignoresMouseEvents = true
            window.canHide = false
            window.contentView = NSHostingView(rootView:LiveSurface(engine:self,item:active,desktop:true).ignoresSafeArea())
            window.setFrame(screen.frame,display:true)
            window.orderFrontRegardless()
            panels.append(window)
        }
    }
    private func closePanels() {
        for window in panels { window.orderOut(nil); window.contentView = nil; window.close() }
        panels.removeAll()
    }
    func stop() {
        cycling = false
        UserDefaults.standard.set(false, forKey:"dayCycle")
        monitor?.invalidate()
        monitor = nil
        closePanels()
        active = nil
        manual = false
        fullscreen = false
    }
}
