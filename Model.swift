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

    // Derive the link so saved favorites keep their original Codable and Hashable identity.
    var wallhavenPage: URL? {
        guard url.host == "w.wallhaven.cc", url.scheme == "https" else { return nil }
        let prefix = "Wallhaven · "
        let filename = url.deletingPathExtension().lastPathComponent
        let key = credit.hasPrefix(prefix) ? String(credit.dropFirst(prefix.count)) :
            (filename.hasPrefix("wallhaven-") ? String(filename.dropFirst(10)) : "")
        guard !key.isEmpty, key.utf8.count <= 32,
              key.utf8.allSatisfy({ (48...57).contains($0) || (97...122).contains($0) }) else { return nil }
        return URL(string:"https://wallhaven.cc/w/" + key)
    }

    static let picks = ["Afterglow","Sea Breeze","Moonlight","Amber"].enumerated().compactMap { i, name -> Photo? in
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
        .map { Photo(title: $0.deletingPathExtension().lastPathComponent, group:"On This Mac", url:$0, credit:"Apple") }

    func source(width:Int) -> URL {
        if url.host == "w.wallhaven.cc" { return width < 1000 ? thumbnail ?? url : url }
        guard url.host == "images.unsplash.com" else { return width < 2000 ? thumbnail ?? url : url }
        return url.appending(queryItems:[.init(name:"w",value:String(width)),
            .init(name:"fm",value:"jpg"),.init(name:"q",value:width > 2000 ? "93" : "83")])
    }
}

struct ServiceError: LocalizedError {
    static func message(_ error: Error, fallback: String) -> String {
        if let service = error as? ServiceError { return service.reason }
        if let network = error as? URLError {
            switch network.code {
            case .notConnectedToInternet: return "You’re offline. Check your internet connection."
            case .timedOut: return "The request timed out. Please try again."
            case .cannotDecodeContentData: return "This image could not be opened."
            default: return "Could not reach the image provider. Please try again later."
            }
        }
        if error is DecodingError { return "Wallhaven returned an unexpected response. Please try again later." }
        return fallback
    }
    let reason:String
    var errorDescription:String? { reason }
}

struct Topic: Identifiable {
    let id, symbol, term:String
    static let all = [
        Topic(id:"Nature",symbol:"leaf",term:"nature"),
        Topic(id:"Mountains",symbol:"mountain.2",term:"mountains"),
        Topic(id:"Oceans",symbol:"water.waves",term:"ocean"),
        Topic(id:"Architecture",symbol:"building.2",term:"architecture"),
        Topic(id:"Minimalism",symbol:"circle.lefthalf.filled",term:"minimalism")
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
        request.setValue("Duinlicht/4.0 (macOS wallpaper browser; Apple URLSession)",forHTTPHeaderField:"User-Agent")
        let (data, response) = try await URLSession.shared.data(for:request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            let detail = status == 429 ? "Wallhaven’s request limit has been reached. Try again in a minute." : "Please try again later."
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

struct Album: Codable, Identifiable {
    var id = UUID()
    var name: String
    var photos: [Photo] = []
    var key: String { "album-" + id.uuidString }
}
struct AlbumDraft: Identifiable {
    var id = UUID()
    var original: Album?
    var photo: Photo?
}

@MainActor @Observable final class Library {
    var draft: AlbumDraft?
    var deleting: Album?
    var albums: [Album] = loadAlbums() {
        didSet {
            if let data = try? JSONEncoder().encode(albums) {
                UserDefaults.standard.set(data, forKey:"photoAlbums")
            }
        }
    }
    static func loadAlbums() -> [Album] {
        guard let data = UserDefaults.standard.data(forKey:"photoAlbums"),
              var list = try? JSONDecoder().decode([Album].self, from:data) else { return [] }
        for i in list.indices { list[i].photos = list[i].photos.map(restore) }
        return list
    }
    var album: Album? { albums.first { $0.key == section } }
    func toggleMembership(_ photo: Photo, in album: Album) {
        guard let i = albums.firstIndex(where:{ $0.id == album.id }) else { return }
        if albums[i].photos.contains(where:{ $0.id == photo.id }) {
            albums[i].photos.removeAll { $0.id == photo.id }
            if !filtering, section == album.key, selected.id == photo.id, let first = items.first { selected = first }
        } else { albums[i].photos.insert(photo, at:0) }
    }
    func deleteAlbum(_ album: Album) {
        if section == album.key { show("Home") }
        albums.removeAll { $0.id == album.id }
    }
    var live = LiveEngine()
    var section = "Home"
    var selected = Photo.picks[0]
    var favorites = read("favorites") { didSet { save(favorites,"favorites") } }
    var history = read("history") { didSet { save(history,"history") } }
    var imported = read("imported") { didSet { save(imported,"imported") } }
    var busy = false
    var message = ""
    var query = ""
    var filtering:Bool { !query.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty }
    var heading:String { filtering ? "Search Results" : (album?.name ?? section) }
    var online:Bool {
        filtering || ["Popular","Latest","Random"].contains(section) || Topic.all.contains { $0.id == section }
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
                    else { issue = "No new 4K landscape images on this page." }
                }
            } catch {
                guard !Task.isCancelled else { return }
                pending = false
                next = page
                issue = ServiceError.message(error, fallback:"Could not load wallpapers. Please try again.")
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
    static func appearance(_ value:String?) -> String {
        switch value {
        case "Licht", "Light": "Light"
        case "Donker", "Dark": "Dark"
        default: "System"
        }
    }
    var theme = appearance(UserDefaults.standard.string(forKey:"theme")) {
        didSet { UserDefaults.standard.set(theme,forKey:"theme") }
    }
    var scheme: ColorScheme? { theme == "Light" ? .light : theme == "Dark" ? .dark : nil }
    static func read(_ name:String) -> [Photo] {
        guard let data = UserDefaults.standard.data(forKey:name) else { return [] }
        return ((try? JSONDecoder().decode([Photo].self,from:data)) ?? []).map(restore)
    }
    static func restore(_ photo: Photo) -> Photo {
        if photo.group == "Duinlicht", let pick = Photo.picks.first(where: { $0.url.lastPathComponent == photo.url.lastPathComponent }) { return pick }
        let group = ["Op deze Mac":"On This Mac", "Geïmporteerd":"Imported"][photo.group] ?? photo.group
        let titles = ["Bergmeer":"Mountain Lake", "Bergpanorama":"Mountain Panorama",
            "Branding":"Surf", "In het bos":"In the Woods", "Sneeuwtoppen":"Snowy Peaks",
            "Aan de kust":"By the Coast", "Zand":"Sand", "Noorderlicht":"Northern Lights",
            "Het dal":"The Valley", "Door de kloof":"Through the Canyon", "Mist":"Mist",
            "Ochtendlicht":"Morning Light", "Hoogland":"Highlands", "Zeezicht":"Sea View",
            "Glas en staal":"Glass and Steel", "Sterrenhemel":"Starry Sky",
            "Duinen":"Dunes", "Gletsjer":"Glacier", "Golfslag":"Waves", "Alpentoppen":"Alpine Peaks"]
        let title = photo.url.host == "images.unsplash.com" ? titles[photo.title] ?? photo.title : photo.title
        return Photo(title:title,group:group,url:photo.url,credit:photo.credit == "Lokale foto" ? "Local photo" : photo.credit,link:photo.link,thumbnail:photo.thumbnail)
    }
    func save(_ photos:[Photo],_ name:String) { UserDefaults.standard.set(try? JSONEncoder().encode(photos),forKey:name) }
    var items:[Photo] {
        if online { return feed }
        return switch section {
        case "On This Mac": Photo.local
        case "Duinlicht": Photo.picks
        case "Favorites": favorites
        case "History": history
        case "Imported": imported
        default: album?.photos ?? []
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
            if !filtering, section == "Favorites", let first = items.first { selected = first }
        } else { favorites.insert(p,at:0) }
    }
    func run(_ action:@escaping @MainActor () async throws -> Void) {
        guard !busy else { return }
        busy = true
        message = ""
        Task {
            defer { busy = false }
            do { try await action() }
            catch { message = ServiceError.message(error, fallback:"Could not save or apply this wallpaper. Check the file and its permissions.") }
        }
    }
    func addPhotos() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.jpeg,.png,.heic,.webP]
        panel.allowsMultipleSelection = true
        panel.directoryURL = URL.downloadsDirectory
        panel.title = "Add Photos"
        panel.prompt = "Add"
        guard panel.runModal() == .OK else { return }
        for url in panel.urls.reversed() {
            guard CGImageSourceCreateWithURL(url as CFURL,nil) != nil else { continue }
            imported.removeAll { $0.url == url }
            imported.insert(Photo(title:url.deletingPathExtension().lastPathComponent,
                                  group:"Imported",url:url,credit:"Local photo"),at:0)
        }
        show("Imported")
    }
    func markTime() { UserDefaults.standard.set(Date(),forKey:"lastChange") }
    func tick() {
        guard live.active == nil, interval > 0, !busy, let last = UserDefaults.standard.object(forKey:"lastChange") as? Date,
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
            panel.title = "Save Wallpaper"
            panel.prompt = "Save"
            panel.nameFieldLabel = "Save As"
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
                message = "Saved to " + destination.deletingLastPathComponent().lastPathComponent
                return
            }
            for screen in NSScreen.screens.prefix(allScreens ? NSScreen.screens.count : 1) {
                try NSWorkspace.shared.setDesktopImageURL(file,for:screen,options:[:])
            }
            live.stop()
            markTime()
            history = Array(([p] + history.filter { $0 != p }).prefix(50))
            message = "Wallpaper set · " + p.title
        }
    }
}
