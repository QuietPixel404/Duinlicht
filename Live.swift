import QuartzCore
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

enum PlaybackMode: Int, CaseIterable {
    case eco = 10, balanced = 20, smooth = 30
    var label: String {
        switch self {
        case .eco: "Eco"
        case .balanced: "Balanced"
        case .smooth: "Smooth"
        }
    }
    var interval: TimeInterval { 1.0 / Double(rawValue) }
}

// All desktop windows share a clock independent of the gallery's SwiftUI timeline.
struct FramePacer {
    let interval: TimeInterval
    var last: TimeInterval?
    var next: TimeInterval = 0

    mutating func advance(_ now: TimeInterval) -> TimeInterval? {
        guard let previous = last else {
            last = now
            next = now + interval
            return nil
        }
        guard now >= next - 0.002 else { return nil }
        let elapsed = now - previous
        // Stay aligned to the display. Never replay a queue of missed frames.
        next = now - next >= interval * 0.5 ? now + interval : next + interval
        last = now
        return min(elapsed,interval * 1.5)
    }
}

@MainActor @Observable final class DesktopClock: NSObject {
    private(set) var time: TimeInterval = 0
    @ObservationIgnored private var pacer = FramePacer(interval:0.05)
    @ObservationIgnored private var link: CADisplayLink?
    @ObservationIgnored private var fallback: Timer?
    @ObservationIgnored private var backgroundTimer: DispatchSourceTimer?
    @ObservationIgnored private var backgroundMode = false
    @ObservationIgnored var render: ((TimeInterval) -> Void)?
    var usingBackgroundTimer: Bool { backgroundTimer != nil }
    @ObservationIgnored private var activity: NSObjectProtocol?
    @ObservationIgnored private var speed = 1.0
    @ObservationIgnored private var displayID: UInt32?
    @ObservationIgnored private var frames = 0
    @ObservationIgnored private var late = 0
    @ObservationIgnored private var maxGap = 0.0
    @ObservationIgnored private var lastArrival: TimeInterval?

    @ObservationIgnored private var lastCallback: TimeInterval?
    @ObservationIgnored private var maxCallbackGap = 0.0
    @ObservationIgnored private var elapsed = 0.0
    @ObservationIgnored private var samples = 0
    @ObservationIgnored private var severe = 0
    @ObservationIgnored private var delayedSource = 0
    @ObservationIgnored private var maxSourceLag = 0.0

    var report: String {
        """
        Duinlicht 5.1.4 | Desktop clock | \(backgroundTimer != nil ? "minimized · dispatch" : link == nil ? (fallback == nil ? "paused" : "timer") : "display link")
        Target: \(Int((1/pacer.interval).rounded())) fps
        Frame updates: \(frames)
        Active seconds: \(String(format:"%.1f",elapsed))
        Average updates/s: \(String(format:"%.2f",elapsed > 0 ? Double(samples)/elapsed : 0))
        Gaps above 1.5 frame intervals: \(late)
        Longest gap: \(Int((maxGap*1000).rounded())) ms
        Gaps above 150 ms: \(severe)
        Longest raw callback gap: \(Int((maxCallbackGap*1000).rounded())) ms
        Callbacks past their display deadline: \(delayedSource)
        Max deadline overrun: \(Int((maxSourceLag*1000).rounded())) ms
        App callbacks only, excluding pauses. Displayed frames may differ.
        """
    }
    private func tick(_ target: TimeInterval) {
        let now = CACurrentMediaTime()
        if let prior = lastCallback { maxCallbackGap = max(maxCallbackGap,now-prior) }
        lastCallback = now
        if link != nil && now > target {
            delayedSource += 1
            maxSourceLag = max(maxSourceLag,now-target)
        }
        let dt: TimeInterval
        if backgroundTimer != nil {
            // The dispatch source already runs at the target rate. Applying the
            // display-link gate here would drop slightly early timer callbacks.
            dt = min(max(0,now-(pacer.last ?? now)),pacer.interval*1.5)
            pacer.last = now
        } else {
            guard let step = pacer.advance(target) else { return }
            dt = step
        }
        if let prior = lastArrival {
            let gap = now-prior
            samples += 1
            elapsed += gap
            if gap > 0.150 { severe += 1 }
            if gap > pacer.interval*1.5 { late += 1 }
            maxGap = max(maxGap,gap)
        }
        frames += 1
        lastArrival = now
        time += dt * speed
        render?(time)
    }
    @objc private func refresh(_ sender: CADisplayLink) {
        guard sender === link else { return }
        tick(sender.targetTimestamp)
    }
    func resetStats() {
        lastCallback = nil; maxCallbackGap = 0; elapsed = 0; samples = 0
        severe = 0; delayedSource = 0; maxSourceLag = 0
        frames = 0; late = 0; maxGap = 0; lastArrival = nil
    }
    func update(playing: Bool, mode: PlaybackMode, speed: Double, minimized: Bool) {
        self.speed = speed
        let screen = playing ? NSScreen.screens.first : nil
        let id = screen?.deviceDescription[.init("NSScreenNumber")] as? UInt32
        if playing && minimized == backgroundMode && (link != nil || fallback != nil || backgroundTimer != nil) &&
            displayID == id && pacer.interval == mode.interval { return }
        if minimized != backgroundMode { resetStats() }
        backgroundMode = minimized
        backgroundTimer?.cancel()
        backgroundTimer = nil
        link?.invalidate()
        link = nil
        fallback?.invalidate()
        fallback = nil
        lastArrival = nil
        lastCallback = nil
        guard playing else {
            if let activity { ProcessInfo.processInfo.endActivity(activity) }
            activity = nil
            return
        }
        if activity == nil {
            activity = ProcessInfo.processInfo.beginActivity(
                options:.userInitiatedAllowingIdleSystemSleep,
                reason:"Animate the visible desktop wallpaper")
        }
        if pacer.interval != mode.interval { resetStats() }
        displayID = id
        pacer = FramePacer(interval:mode.interval)
        if minimized {
            // Dispatch coalesces missed events. Do not accumulate a backlog of frames.
            let source = DispatchSource.makeTimerSource(queue:.main)
            source.schedule(deadline:.now()+mode.interval,repeating:mode.interval,leeway:.milliseconds(1))
            pacer.last = CACurrentMediaTime()
            source.setEventHandler { [weak self] in
                MainActor.assumeIsolated {
                    guard let self, self.backgroundTimer != nil else { return }
                    self.tick(CACurrentMediaTime())
                }
            }
            backgroundTimer = source
            source.resume()
        } else if let screen {
            let driver = screen.displayLink(target:self,selector:#selector(refresh(_:)))
            let fps = Float(mode.rawValue)
            // 30 Hz cannot supply evenly spaced 20 fps updates. Request 60
            // for Balanced, but still render only every third refresh.
            let cadence: Float = mode == .balanced ? 60 : fps
            driver.preferredFrameRateRange = CAFrameRateRange(minimum:cadence,maximum:cadence,preferred:cadence)
            link = driver
            driver.add(to:.main,forMode:.common)
        } else {
            let timer = Timer(timeInterval:mode.interval,repeats:true) { [weak self] timer in
                guard let self else { timer.invalidate(); return }
                MainActor.assumeIsolated { self.tick(CACurrentMediaTime()) }
            }
            fallback = timer
            RunLoop.main.add(timer,forMode:.common)
        }
    }
}

@MainActor @Observable final class LiveEngine: NSObject {
    var videos = (UserDefaults.standard.array(forKey:"liveVideos") as? [String] ?? []).map { URL(fileURLWithPath:$0) } {
        didSet { UserDefaults.standard.set(videos.map(\.path),forKey:"liveVideos") }
    }
    var selected:LiveItem = .landscape(.afterglow)
    var active:LiveItem?
    let desktopClock = DesktopClock()
    private(set) var galleryMinimized = false
    @ObservationIgnored private weak var galleryWindow: NSWindow?

    func observeGallery(_ window: NSWindow) {
        guard galleryWindow !== window else { return }
        let center = NotificationCenter.default
        if let previous = galleryWindow {
            for name in [NSWindow.didMiniaturizeNotification, NSWindow.didDeminiaturizeNotification, NSWindow.willCloseNotification] {
                center.removeObserver(self,name:name,object:previous)
            }
        }
        galleryWindow = window
        for name in [NSWindow.didMiniaturizeNotification, NSWindow.didDeminiaturizeNotification, NSWindow.willCloseNotification] {
            center.addObserver(self,selector:#selector(galleryChanged(_:)),name:name,object:window)
        }
        setMinimized(window.isMiniaturized)
    }
    @objc private func galleryChanged(_ note: Notification) {
        setMinimized(note.name == NSWindow.didMiniaturizeNotification)
    }
    private func setMinimized(_ value: Bool) {
        guard value != galleryMinimized else { return }
        galleryMinimized = value
        syncClock()
    }
    var manual = false { didSet { check() } }
    var locked = false
    var asleep = false
    var fullscreen = false
    var battery = false
    var mode = PlaybackMode(rawValue:UserDefaults.standard.integer(forKey:"sceneFPS")) ?? .balanced {
        didSet { UserDefaults.standard.set(mode.rawValue,forKey:"sceneFPS"); syncClock() }
    }
    var pauseHidden = UserDefaults.standard.bool(forKey:"pauseHidden") {
        didSet { UserDefaults.standard.set(pauseHidden,forKey:"pauseHidden"); check() }
    }
    private var hiddenDesktop = false
    var batteryPause = UserDefaults.standard.object(forKey:"batteryPause") as? Bool ?? true {
        didSet { UserDefaults.standard.set(batteryPause,forKey:"batteryPause"); check() }
    }
    var fullPause = UserDefaults.standard.object(forKey:"fullPause") as? Bool ?? true {
        didSet { UserDefaults.standard.set(fullPause,forKey:"fullPause"); check() }
    }
    var speed = min(2, max(0.25, UserDefaults.standard.object(forKey:"motionSpeed") as? Double ?? 1.0)) {
        didSet { UserDefaults.standard.set(speed, forKey:"motionSpeed"); syncClock() }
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
        if pauseHidden && hiddenDesktop { return "Paused while covered" }
        return nil
    }
    var error = ""
    var allDisplays = false
    @ObservationIgnored private var panels:[NSWindow] = []
    @ObservationIgnored private var monitor:Timer?
    var collection:[LiveItem] { Landscape.allCases.map(LiveItem.landscape) + videos.map(LiveItem.video) }
    override init() {
        super.init()
        desktopClock.render = { [weak self] time in
            guard let self, case .landscape(let scene) = self.active else { return }
            for panel in self.panels {
                guard let host = panel.contentView as? NSHostingView<DuneCanvas> else { continue }
                self.drawDesktop(host,scene:scene,time:time)
            }
        }
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(self,selector:#selector(sleepNow),name:NSWorkspace.screensDidSleepNotification,object:nil)
        center.addObserver(self,selector:#selector(wake),name:NSWorkspace.screensDidWakeNotification,object:nil)
        center.addObserver(self,selector:#selector(lock),name:NSWorkspace.sessionDidResignActiveNotification,object:nil)
        center.addObserver(self,selector:#selector(unlock),name:NSWorkspace.sessionDidBecomeActiveNotification,object:nil)
        let dc = DistributedNotificationCenter.default()
        dc.addObserver(self,selector:#selector(lock),name:.init("com.apple.screenIsLocked"),object:nil)
        dc.addObserver(self,selector:#selector(unlock),name:.init("com.apple.screenIsUnlocked"),object:nil)
        NotificationCenter.default.addObserver(self,selector:#selector(screenChanged),name:NSApplication.didChangeScreenParametersNotification,object:nil)
    }
    func drawDesktop(_ host: NSHostingView<DuneCanvas>,scene: Landscape,time: TimeInterval) {
        host.rootView = DuneCanvas(scene:scene,time:time)
        if galleryMinimized {
            host.layoutSubtreeIfNeeded()
            host.displayIfNeeded()
        }
    }
    private func syncClock() {
        let animated: Bool
        if case .landscape = active { animated = pauseReason == nil }
        else { animated = false }
        desktopClock.update(playing:animated,mode:mode,speed:speed,minimized:galleryMinimized)
    }
    @objc func sleepNow() { asleep = true; syncClock() }
    @objc func wake() { asleep = false; check() }
    @objc func lock() { locked = true; syncClock() }
    @objc func unlock() { locked = false; check() }
    @ObservationIgnored private var probe: Task<Void,Never>?
    func check() {
        probe?.cancel()
        probe = nil
        defer { syncClock() }
        guard active != nil, !locked, !asleep, !manual else { return }
        if !fullPause { fullscreen = false }
        let pid = fullPause ? NSWorkspace.shared.frontmostApplication?.processIdentifier : nil
        let needsBattery = batteryPause
        if pid != nil || needsBattery {
            // WindowServer and power queries can block. Never wait for them on the UI thread.
            let displays = pid == nil ? [] : NSScreen.screens.compactMap {
                $0.deviceDescription[.init("NSScreenNumber")] as? UInt32
            }
            probe = Task { [weak self] in
                let result = await Task.detached(priority:.utility) {
                    let covered = Self.covered(pid:pid,displayIDs:displays)
                    var onBattery: Bool?
                    if needsBattery, let source = IOPSCopyPowerSourcesInfo()?.takeRetainedValue() {
                        onBattery = IOPSGetProvidingPowerSourceType(source)?.takeUnretainedValue() as String? == "Battery Power"
                    }
                    return (covered,onBattery)
                }.value
                guard !Task.isCancelled, let self, active != nil, !asleep, !locked, !manual else { return }
                if let power = result.1, battery != power { battery = power }
                if fullscreen != result.0 { fullscreen = result.0 }
                updateCycle()
                syncClock()
            }
        } else { fullscreen = false }
        let hidden = pauseHidden && !panels.isEmpty && panels.allSatisfy {
            !$0.occlusionState.contains(.visible)
        }
        if hiddenDesktop != hidden { hiddenDesktop = hidden }
        updateCycle()
    }
    private func updateCycle() {
        if cycling && pauseReason == nil {
            let next = LiveItem.landscape(scene(for:.current))
            if next != active {
                if selected == active { selected = next }
                active = next
                rebuild()
            }
        }
    }
    nonisolated static func covered(pid:Int32?,displayIDs:[UInt32]) -> Bool {
        guard let pid, pid != ProcessInfo.processInfo.processIdentifier,
              !displayIDs.isEmpty,
              let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly,.excludeDesktopElements],kCGNullWindowID) as? [[String:Any]] else { return false }
        let displays = displayIDs.map { CGDisplayBounds($0) }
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
        desktopClock.resetStats()
        active = selected
        check()
        rebuild()
        monitor = Timer.scheduledTimer(withTimeInterval:3,repeats:true) { [weak self] _ in
            Task { @MainActor in self?.check() }
        }
        monitor?.tolerance = 0.3
    }
    @objc func screenChanged() {
        guard active != nil else { return }
        let targets = NSScreen.screens.prefix(allDisplays ? NSScreen.screens.count : 1)
        syncClock()
        if targets.count == panels.count && zip(panels,targets).allSatisfy({ $0.frame == $1.frame }) { return }
        rebuild()
        check()
    }
    @objc private func visibilityChanged(_ notification: Notification) {
        guard let window = notification.object as? NSWindow, panels.contains(window),
              window.occlusionState.contains(.visible), hiddenDesktop || fullscreen else { return }
        check()
    }
    private func rebuild() {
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
            switch active {
            case .landscape(let scene):
                let host = NSHostingView(rootView:DuneCanvas(scene:scene,time:desktopClock.time))
                host.sizingOptions = []
                window.contentView = host
            case .video:
                window.contentView = NSHostingView(rootView:LiveSurface(engine:self,item:active,desktop:true).ignoresSafeArea())
            }
            window.setFrame(screen.frame,display:true)
            window.orderFrontRegardless()
            panels.append(window)
            NotificationCenter.default.addObserver(self,selector:#selector(visibilityChanged(_:)),
                name:NSWindow.didChangeOcclusionStateNotification,object:window)
        }
    }
    private func closePanels() {
        for window in panels {
            NotificationCenter.default.removeObserver(self,name:NSWindow.didChangeOcclusionStateNotification,object:window)
            window.orderOut(nil)
            window.contentView = nil
            window.close()
        }
        panels.removeAll()
        hiddenDesktop = false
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
