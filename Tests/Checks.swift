import Foundation

@main struct Checks {
    static func main() async throws {
        precondition(Library.appearance("Donker") == "Dark" && Library.appearance("Licht") == "Light")
        let library = Library()
        let previousFavorites = library.favorites
        defer { library.favorites = previousFavorites }
        library.favorites = []
        library.show("Favorites")
        precondition(library.items.isEmpty && !library.online)
        library.show("Duinlicht")
        library.toggle(Photo.picks[1])
        library.toggle(Photo.picks[2])
        let reopened = Library()
        reopened.show("Favorites")
        precondition(reopened.items == [Photo.picks[2], Photo.picks[1]])
        precondition(reopened.selected == Photo.picks[2])
        reopened.query = "ocean"
        reopened.feed = [Photo.picks[0]]
        reopened.show("Favorites")
        precondition(reopened.query.isEmpty && reopened.feed.isEmpty && !reopened.online)
        precondition(reopened.items == reopened.favorites && reopened.items.count == 2)
        reopened.toggle(reopened.selected)
        precondition(reopened.selected == Photo.picks[1] && reopened.items.count == 1)
        reopened.toggle(reopened.selected)
        precondition(reopened.items.isEmpty && Library().favorites.isEmpty)
        print("OK: Favorites navigation, search reset, persistence and removal")
        let album = Album(name:"Favorites")
        let prior = library.albums
        defer { library.albums = prior }
        library.albums.append(album)
        library.show(album.key)
        precondition(library.items.isEmpty && !library.online)
        for photo in Photo.picks { library.toggleMembership(photo,in:album) }
        precondition(Library().albums.last?.photos == Array(Photo.picks.reversed()))
        library.selected = Photo.picks[0]
        library.toggleMembership(library.selected,in:album)
        precondition(library.items.count == 3 && library.selected == library.items.first)
        library.deleteAlbum(album)
        precondition(library.section == "Home" && Library().albums.count == prior.count)
        print("OK: collection storage, selection, removal and deletion")
        let old = Photo(title:"Avondgloed",group:"Duinlicht",url:Photo.picks[0].url)
        precondition(Library.restore(old) == Photo.picks[0])
        let favorite = Photo(title:"Bergmeer",group:"Natuur",url:URL(string:"https://images.unsplash.com/photo-example")!)
        precondition(Library.restore(favorite).title == "Mountain Lake")
        precondition(ServiceError.message(URLError(.timedOut),fallback:"").contains("timed out"))
        let photos = Photo.local + Photo.picks
        precondition(Photo.picks.count == 4)
        let decoded = try JSONDecoder().decode([Photo].self,from:JSONEncoder().encode(photos))
        precondition(decoded == photos)
        for p in photos {
            let image = try await Network.preview(p,width:480)
            precondition(image.width <= 480)
        }
        let fixture = #"""
        {"data":[{"id":"abc123","dimension_x":3840,"dimension_y":2160,"purity":"sfw",
        "path":"https://w.wallhaven.cc/full/ab/wallhaven-abc123.png",
        "thumbs":{"large":"https://th.wallhaven.cc/lg/ab/abc123.jpg"}}],
        "meta":{"current_page":1,"last_page":3,"seed":"abc123"}}
        """#
        func decode(_ json:String) throws -> Photo? {
            try JSONDecoder().decode(Wallhaven.Response.self,from:Data(json.utf8)).data.first?.photo
        }
        let valid = try decode(fixture)
        precondition(valid?.source(width:480).host == "th.wallhaven.cc")
        precondition(valid?.source(width:5120).pathExtension == "png")
        for (from,to) in [("sfw","nsfw"),("sfw","sketchy"),("3840","3839"),("2160","2159"),
                          ("2160","5000"),("w.wallhaven.cc","bad.example"),("https:","http:")] {
            let invalid = try decode(fixture.replacingOccurrences(of:from,with:to))
            precondition(invalid == nil)
        }
        for (section,sort) in [("Popular","toplist"),("Latest","date_added"),("Random","random"),("Mountains","relevance")] {
            let url = Wallhaven.address("",section:section,page:2,seed:"abc123")
            let params = URLComponents(url:url,resolvingAgainstBaseURL:false)!.queryItems!
            precondition(params.contains(.init(name:"sorting",value:sort)))
            precondition(params.contains(.init(name:"purity",value:"100")))
            precondition(params.contains(.init(name:"atleast",value:"3840x2160")))
            precondition(params.contains(.init(name:"seed",value:"abc123")) == (sort == "random"))
        }
        let search = Wallhaven.address(" Bergen ",section:"Popular",page:1,seed:nil)
        precondition(search.query!.contains("q=mountains"))
        let limiter = Wallhaven.Limit()
        for _ in 1...45 { try await limiter.check() }
        do { try await limiter.check(); fatalError("Rate limit") } catch is ServiceError {}
        print("OK: local previews, persistence, Wallhaven filters, sorting, pagination parameters and rate limit")
    }
}
