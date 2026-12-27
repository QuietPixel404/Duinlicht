import Foundation

enum Wallhaven {
    struct Response: Decodable {
        struct Entry: Decodable {
            struct Thumbs: Decodable { let large:String }
            let id, purity, path:String
            let dimension_x,dimension_y:Int
            let thumbs:Thumbs
            var photo:Photo? {
                guard purity == "sfw",dimension_x >= 3840, dimension_y >= 2160,
                      dimension_x > dimension_y,
                      let file = URL(string:path), file.host == "w.wallhaven.cc",
                      let preview = URL(string:thumbs.large), preview.host == "th.wallhaven.cc",
                      Network.allowed(file), Network.allowed(preview),
                      ["jpg","jpeg","png","webp"].contains(file.pathExtension.lowercased()) else { return nil }
                return Photo(title:"\(dimension_x) × \(dimension_y)",group:"Wallhaven",url:file,
                             credit:"Wallhaven · " + id,thumbnail:preview)
            }
        }
        struct Meta:Decodable { let current_page,last_page:Int; let seed:String? }
        let data:[Entry]
        let meta:Meta
    }
    static let translations = ["bergen":"mountains","berg":"mountain","natuur":"nature","zee":"sea",
        "oceaan":"ocean","oceanen":"ocean","bos":"forest","strand":"beach","nacht":"night",
        "architectuur":"architecture","minimalisme":"minimalism","sneeuw":"snow","stad":"city",
        "zonsondergang":"sunset","ruimte":"space","auto’s":"cars","noorderlicht":"aurora borealis",
        "ijsland":"iceland","waterval":"waterfall","sterren":"stars","landschap":"landscape"]
    static func address(_ query:String, section:String, page:Int, seed:String?) -> URL {
        let term = query.trimmingCharacters(in:.whitespacesAndNewlines)
        let topic = Topic.all.first { $0.id == section }
        let search = term.isEmpty ? topic?.term ?? "" : translations[term.lowercased()] ?? term
        let sort = !search.isEmpty ? "relevance" : section == "Nieuwste" ? "date_added" :
            section == "Willekeurig" ? "random" : "toplist"
        var params = ["sorting":sort,"purity":"100","atleast":"3840x2160","page":String(page)]
        if !search.isEmpty { params["q"] = search }
        if sort == "random", let seed { params["seed"] = seed }
        return URL(string:"https://wallhaven.cc/api/v1/search")!.appending(
            queryItems:params.sorted { $0.key < $1.key }.map { URLQueryItem(name:$0.key,value:$0.value) })
    }

    actor Limit {
        private var starts:[Date] = []
        func check() throws {
            starts.removeAll { $0.timeIntervalSinceNow < -60 }
            guard starts.count < 45 else { throw ServiceError(reason:"Even geduld. Probeer het over een minuut opnieuw.") }
            starts.append(Date())
        }
    }
    static let limit = Limit()
    static func request(_ url:URL) async throws -> Response {
        try Task.checkCancellation()
        try await limit.check()
        let data = try await Network.fetch(url)
        return try JSONDecoder().decode(Response.self,from:data)
    }
}
