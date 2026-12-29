import SwiftUI

struct AlbumActions: View {
    let model: Library
    let album: Album
    var body: some View {
        Button("Rename",systemImage:"pencil") { model.draft = AlbumDraft(original:album) }
        Button("Delete Collection",systemImage:"trash",role:.destructive) { model.deleting = album }
    }
}

struct Membership: View {
    let model: Library
    let photo: Photo
    var body: some View {
        ForEach(model.albums) { album in
            Toggle(album.name,isOn:Binding(get:{ album.photos.contains { $0.id == photo.id } },
                set:{ _ in model.toggleMembership(photo,in:album) }))
        }
        Divider()
        Button("New Collection…",systemImage:"plus") { model.draft = AlbumDraft(photo:photo) }
    }
}

struct AlbumEditor: View {
    let model: Library
    let draft: AlbumDraft
    @Environment(\.dismiss) private var dismiss
    @StudioState private var name = ""
    var clean: String { name.trimmingCharacters(in:.whitespacesAndNewlines) }
    var duplicate: Bool {
        model.albums.contains { $0.id != draft.original?.id && $0.name.localizedCaseInsensitiveCompare(clean) == .orderedSame }
    }
    var body: some View {
        VStack(alignment:.leading,spacing:16) {
            Label(draft.original == nil ? "New Collection" : "Rename Collection",systemImage:"rectangle.stack").font(.title2.bold())
            TextField("Collection name",text:$name).textFieldStyle(.roundedBorder)
            if duplicate { Text("This name is already in use.").foregroundStyle(.secondary) }
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button(draft.original == nil ? "Create" : "Save") {
                    if let original = draft.original {
                        if let i = model.albums.firstIndex(where:{ $0.id == original.id }) { model.albums[i].name = clean }
                    } else {
                        let album = Album(name:clean,photos:draft.photo.map { [$0] } ?? [])
                        model.albums.append(album)
                        if draft.photo == nil { model.show(album.key) }
                        else { model.message = "Added to " + clean }
                    }
                    dismiss()
                }.keyboardShortcut(.defaultAction).disabled(clean.isEmpty || duplicate)
            }
        }.padding(24).frame(width:370).onAppear { name = draft.original?.name ?? "" }
    }
}

struct StudioHome: View {
    let model: Library
    @Environment(\.accessibilityReduceMotion) private var reduced
    @StudioState private var scene = Landscape.aurora
    @StudioState private var moving = true
    private let highlights: [Landscape] = [.aurora,.harbor,.orbit]
    var body: some View {
        ScrollView {
            VStack(alignment:.leading,spacing:22) {
                Color.clear.aspectRatio(2.12,contentMode:.fit)
                    .overlay { LiveSurface(engine:model.live,item:.landscape(scene),moving:moving && !reduced).id(scene) }
                    .overlay { LinearGradient(colors:[.clear,.black.opacity(0.75)],startPoint:.center,endPoint:.bottom) }
                    .overlay(alignment:.topTrailing) {
                        if !reduced {
                            Button { moving.toggle() } label: {
                                Image(systemName:moving ? "pause.fill":"play.fill").frame(width:34,height:34)
                                    .background(.black.opacity(0.4),in:Circle())
                            }.accessibilityLabel("Toggle preview").padding(18)
                        }
                    }
                    .overlay(alignment:.bottomLeading) {
                        HStack(alignment:.bottom) {
                            VStack(alignment:.leading,spacing:6) {
                                Label("NEW IN LIVE STUDIO",systemImage:"waveform").font(.caption.bold()).tracking(1.6)
                                Text(scene.rawValue).font(.system(size:36,weight:.bold,design:.rounded))
                            }
                            Spacer()
                            Button {
                                model.live.selected = .landscape(scene)
                                model.show("Live Studio")
                            } label: {
                                Label("Open in Studio",systemImage:"arrow.up.right").font(.headline)
                                    .padding(.horizontal,18).frame(height:40).foregroundStyle(.black).background(.white,in:Capsule())
                            }
                        }.padding(24)
                    }.foregroundStyle(.white).buttonStyle(.plain).clipShape(.rect(cornerRadius:22))
                HStack(spacing:16) {
                    ForEach(highlights) { item in
                        Button { scene = item } label: {
                            Color.clear.aspectRatio(2.4,contentMode:.fit)
                                .overlay { DuneCanvas(scene:item,time:0) }
                                .overlay(alignment:.bottomLeading) {
                                    Text(item.rawValue).font(.headline).foregroundStyle(.white).padding(12)
                                        .frame(maxWidth:.infinity,alignment:.leading)
                                        .background(LinearGradient(colors:[.clear,.black.opacity(0.7)],startPoint:.top,endPoint:.bottom))
                                }.clipShape(.rect(cornerRadius:14))
                                .overlay { RoundedRectangle(cornerRadius:17).stroke(scene == item ? Color.accentColor : .clear,lineWidth:2).padding(-3) }
                        }.buttonStyle(.plain)
                    }
                }
                HStack {
                    Text("Your Library").font(.title2.bold())
                    Spacer()
                    Button("New Collection",systemImage:"plus") { model.draft = AlbumDraft() }
                }
                LazyVGrid(columns:[GridItem(.adaptive(minimum:175),spacing:14)],spacing:14) {
                    card("Favorites","Favorites","heart.fill",model.favorites)
                    card("History","History","clock",model.history)
                    card("Duinlicht","Duinlicht","sun.horizon",Photo.picks)
                    ForEach(model.albums) { album in
                        card(album.key,album.name,"rectangle.stack",album.photos)
                            .contextMenu { AlbumActions(model:model,album:album) }
                    }
                }
            }.padding(26)
        }.background(LinearGradient(colors:[.indigo.opacity(0.11),.clear],startPoint:.topLeading,endPoint:.bottom))
        .background(Color(nsColor:.windowBackgroundColor))
    }
    func card(_ key:String,_ name:String,_ symbol:String,_ photos:[Photo]) -> some View {
        Button { model.show(key) } label: {
            HStack {
                Group {
                    if let cover = photos.first { PreviewImage(photo:cover) }
                    else { Image(systemName:symbol).font(.title2).foregroundStyle(Color.accentColor) }
                }.frame(width:46,height:46).background(.quaternary).clipShape(.rect(cornerRadius:10))
                VStack(alignment:.leading,spacing:3) {
                    Text(name).font(.headline).lineLimit(1)
                    Text(photos.count == 1 ? "1 photo" : "\(photos.count) photos").foregroundStyle(.secondary).font(.callout)
                }
                Spacer()
            }.padding(10)
                .frame(maxWidth:.infinity,alignment:.leading)
                .background(.quaternary.opacity(0.55),in:.rect(cornerRadius:14))
                .contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
}
private typealias StudioState<Value> = SwiftUI.State<Value>
