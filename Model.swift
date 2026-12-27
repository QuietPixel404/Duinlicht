import SwiftUI
import UniformTypeIdentifiers
import ServiceManagement
import ImageIO

struct Photo: Codable, Identifiable, Hashable, Sendable {
    let title: String
    let group: String
    let url: URL
    var credit = "Duinlicht"
    var link: URL?
    var thumbnail: URL?
    var id: String { url.absoluteString }

    static let picks = ["Avondgloed","Zeebries","Maanlicht","Amber"].enumerated().compactMap { i, name -> Photo? in
        let file = "dune-\(i)"
        let url = Bundle.main.url(forResource:file,withExtension:"png") ??
            URL(fileURLWithPath:FileManager.default.currentDirectoryPath).appending(path:"Assets/\(file).png")
        guard FileManager.default.fileExists(atPath:url.path) else { return nil }
        return Photo(title:name,group:"Duinlicht",url:url)
    }
    static let local = ((try? FileManager.default.contentsOfDirectory(
        at: URL(fileURLWithPath: "/System/Library/Desktop Pictures"), includingPropertiesForKeys: nil)) ?? [])
        .filter { ["heic","jpg","png"].contains($0.pathExtension.lowercased()) }
        .sorted { $0.lastPathComponent < $1.lastPathComponent }
        .map { Photo(title: $0.deletingPathExtension().lastPathComponent, group:"Op deze Mac", url:$0, credit:"Apple") }

    func source(width:Int) -> URL {
        if url.host == "w.wallhaven.cc" { return width < 1000 ? thumbnail ?? url : url }
        guard url.host == "images.unsplash.com" else { return width < 2000 ? thumbnail ?? url : url }
        return url.appending(queryItems:[.init(name:"w",value:String(width)),
            .init(name:"fm",value:"jpg"),.init(name:"q",value:width > 2000 ? "93" : "83")])
    }
}

struct ServiceError: LocalizedError {
    let reason:String
    var errorDescription:String? { reason }
}

struct Topic: Identifiable {
    let id, symbol, term:String
    static let all = [
        Topic(id:"Natuur",symbol:"leaf",term:"nature"),
        Topic(id:"Bergen",symbol:"mountain.2",term:"mountains"),
        Topic(id:"Oceanen",symbol:"water.waves",term:"ocean"),
        Topic(id:"Architectuur",symbol:"building.2",term:"architecture"),
        Topic(id:"Minimalisme",symbol:"circle.lefthalf.filled",term:"minimalism")
    ]
}

enum Network {
    static func allowed(_ url:URL) -> Bool {
        guard url.scheme == "https", let host = url.host, url.user == nil,
              url.password == nil, url.port == nil else { return false }
        return ["wallhaven.cc","w.wallhaven.cc","th.wallhaven.cc","images.unsplash.com","upload.wikimedia.org","commons.wikimedia.org","api.openverse.org"].contains(host)
            || host.hasSuffix(".staticflickr.com")
    }

    static func fetch(_ url: URL) async throws -> Data {
        guard allowed(url) else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url:url, timeoutInterval:25)
        request.setValue("Duinlicht/3.0 (macOS wallpaper browser; Apple URLSession)",forHTTPHeaderField:"User-Agent")
        let (data, response) = try await URLSession.shared.data(for:request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            let detail = status == 429 ? "Wallhaven is tijdelijk begrensd. Wacht een minuut." : "Probeer het later opnieuw."
            throw ServiceError(reason:"(HTTP \(status)) · " + detail)
        }
        return data
    }

    static func preview(_ photo: Photo, width: Int) async throws -> CGImage {
        let url = photo.source(width:width)
        let data:Data
        if url.isFileURL {
            data = try Data(contentsOf:url, options:.mappedIfSafe)
        } else {
            do { data = try await fetch(url) }
            catch {
                try Task.checkCancellation()
                guard width > 500, url != photo.url else { throw error }
                data = try await fetch(photo.url)
            }
        }
        guard let src = CGImageSourceCreateWithData(data as CFData,nil),
              let image = CGImageSourceCreateThumbnailAtIndex(src,0,[
                kCGImageSourceCreateThumbnailFromImageAlways:true,
                kCGImageSourceCreateThumbnailWithTransform:true,
                kCGImageSourceThumbnailMaxPixelSize:width] as CFDictionary) else { throw URLError(.cannotDecodeContentData) }
        return image
    }

}

@MainActor @Observable final class Library {
    var section = "Populair"
    var selected = Photo.picks[0]
    var favorites = read("favorites") { didSet { save(favorites,"favorites") } }
    var history = read("history") { didSet { save(history,"history") } }
    var imported = read("imported") { didSet { save(imported,"imported") } }
    var busy = false
    var message = ""
    var query = ""
    var filtering:Bool { !query.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty }
    var heading:String { filtering ? "Zoekresultaten" : section }
    var online:Bool {
        filtering || ["Populair","Nieuwste","Willekeurig"].contains(section) || Topic.all.contains { $0.id == section }
    }
    var feed:[Photo] = []
    var pending = false
    var next:Int? = nil
    var issue = ""
    private var seed:String?
    private var request:Task<Void,Never>?
    func refresh() {
        request?.cancel()
        pending = false
        feed = []
        next = nil
        seed = nil
        issue = ""
        message = ""
        if online { load(1, delay:filtering) }
        else if let first = items.first { selected = first }
    }
    func load(_ page:Int, delay:Bool = false) {
        guard online, !pending else { return }
        pending = true
        issue = ""
        let address = Wallhaven.address(query,section:section,page:page,seed:seed)
        request = Task {
            do {
                if delay { try await Task.sleep(for:.milliseconds(500)) }
                let response = try await Wallhaven.request(address)
                try Task.checkCancellation()
                var seen = Set(feed.map(\.id))
                let batch = response.data.compactMap(\.photo).filter { seen.insert($0.id).inserted }
                if feed.isEmpty, let first = batch.first { selected = first }
                feed.append(contentsOf:batch)
                seed = response.meta.seed ?? seed
                next = response.meta.current_page < response.meta.last_page ? page+1 : nil
                pending = false
                if batch.isEmpty, let next {
                    if feed.isEmpty && next <= 3 { load(next) }
                    else { issue = "Geen nieuwe liggende 4K-foto’s op deze pagina." }
                }
            } catch {
                guard !Task.isCancelled else { return }
                pending = false
                next = page
                issue = error.localizedDescription
            }
        }
    }
    var interval = UserDefaults.standard.integer(forKey:"hours") {
        didSet {
            UserDefaults.standard.set(interval,forKey:"hours")
            markTime()
        }
    }
    var allScreens = UserDefaults.standard.bool(forKey:"allScreens") {
        didSet { UserDefaults.standard.set(allScreens,forKey:"allScreens") }
    }
    var theme = UserDefaults.standard.string(forKey:"theme") ?? "Systeem" {
        didSet { UserDefaults.standard.set(theme,forKey:"theme") }
    }
    var scheme: ColorScheme? { theme == "Licht" ? .light : theme == "Donker" ? .dark : nil }
    static func read(_ name:String) -> [Photo] {
        guard let data = UserDefaults.standard.data(forKey:name) else { return [] }
        return (try? JSONDecoder().decode([Photo].self,from:data)) ?? []
    }
    func save(_ photos:[Photo],_ name:String) { UserDefaults.standard.set(try? JSONEncoder().encode(photos),forKey:name) }
    var items:[Photo] {
        if online { return feed }
        return switch section {
        case "Op deze Mac": Photo.local
        case "Duinlicht": Photo.picks
        case "Favorieten": favorites
        case "Geschiedenis": history
        case "Geïmporteerd": imported
        default: []
        }
    }
    func show(_ name:String) {
        section = name
        query = ""
        refresh()
    }
    func toggle(_ p:Photo) {
        if favorites.contains(p) {
            favorites.removeAll { $0 == p }
            if !filtering, section == "Favorieten", let first = items.first { selected = first }
        } else { favorites.insert(p,at:0) }
    }
    func run(_ action:@escaping @MainActor () async throws -> Void) {
        guard !busy else { return }
        busy = true
        message = ""
        Task {
            defer { busy = false }
            do { try await action() }
            catch { message = error.localizedDescription }
        }
    }
    func addPhotos() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.jpeg,.png,.heic,.webP]
        panel.allowsMultipleSelection = true
        panel.directoryURL = URL.downloadsDirectory
        panel.prompt = "Voeg toe"
        guard panel.runModal() == .OK else { return }
        for url in panel.urls.reversed() {
            guard CGImageSourceCreateWithURL(url as CFURL,nil) != nil else { continue }
            imported.removeAll { $0.url == url }
            imported.insert(Photo(title:url.deletingPathExtension().lastPathComponent,
                                  group:"Geïmporteerd",url:url,credit:"Lokale foto"),at:0)
        }
        show("Geïmporteerd")
    }
    func markTime() { UserDefaults.standard.set(Date(),forKey:"lastChange") }
    func tick() {
        guard interval > 0, !busy, let last = UserDefaults.standard.object(forKey:"lastChange") as? Date,
              Date().timeIntervalSince(last) >= Double(interval)*3600 else { return }
        let pool = favorites.isEmpty ? Photo.picks : favorites
        if let next = pool.filter({ $0 != history.first }).randomElement() ?? pool.first {
            apply(next)
        }
    }
    func apply(_ p:Photo, export:Bool = false) {
        var destination:URL?
        if export {
            let panel = NSSavePanel()
            panel.nameFieldStringValue = p.title.replacingOccurrences(of:"/",with:"-") + "." + (p.url.pathExtension.isEmpty ? "jpg" : p.url.pathExtension)
            guard panel.runModal() == .OK, let url = panel.url else { return }
            destination = url
        }
        run { [self] in
            var file = p.url
            if !file.isFileURL {
                let data = try await Network.fetch(p.source(width:5120))
                guard NSImage(data:data)?.isValid == true else { throw URLError(.cannotDecodeContentData) }
                let dir = URL.applicationSupportDirectory.appending(path:"Duinlicht")
                try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
                file = dir.appendingPathComponent(String(p.url.lastPathComponent.prefix(100)) + (p.url.pathExtension.isEmpty ? ".jpg" : ""))
                try data.write(to:file,options:.atomic)
            }
            if let destination {
                try Data(contentsOf:file).write(to:destination,options:.atomic)
                message = "Bewaard in " + destination.deletingLastPathComponent().lastPathComponent
                return
            }
            for screen in NSScreen.screens.prefix(allScreens ? NSScreen.screens.count : 1) {
                try NSWorkspace.shared.setDesktopImageURL(file,for:screen,options:[:])
            }
            markTime()
            history = Array(([p] + history.filter { $0 != p }).prefix(50))
            message = "Achtergrond ingesteld · " + p.title
        }
    }
}
