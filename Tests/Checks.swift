import Foundation

@main struct Checks {
    static func main() async throws {
        precondition(Library.appearance("Donker") == "Dark" && Library.appearance("Licht") == "Light")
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
        let saved = try JSONDecoder().decode(Photo.self,from:JSONEncoder().encode(valid!))
        precondition(saved.wallhavenPage?.absoluteString == "https://wallhaven.cc/w/abc123")
        var older = saved
        older.credit = "Wallhaven"
        precondition(older.wallhavenPage == saved.wallhavenPage)
        older.credit = "Wallhaven · ../bad"
        precondition(older.wallhavenPage == nil)
        precondition(Photo.picks.first?.wallhavenPage == nil)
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
