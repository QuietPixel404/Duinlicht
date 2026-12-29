import SwiftUI

struct PhotoTile: View {
    let model: Library
    let photo: Photo
    let select: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @TileState private var hovering = false
    private var favorite:Bool { model.favorites.contains(photo) }
    private var chosen:Bool { photo == model.selected }
    var body: some View {
        Button(action:select) {
            PreviewImage(photo:photo)
                .aspectRatio(1.62,contentMode:.fit)
                .scaleEffect(hovering && !reduceMotion ? 1.035 : 1)
                .overlay(alignment:.bottomLeading) {
                    if hovering || photo.group != "Wallhaven" {
                        Text(photo.title).lineLimit(1).font(.caption.weight(.semibold))
                            .foregroundStyle(.white).padding(10)
                            .frame(maxWidth:.infinity,alignment:.leading).padding(.top,16)
                            .background(LinearGradient(colors:[.clear,.black.opacity(0.65)],startPoint:.top,endPoint:.bottom))
                    }
                }
                .clipShape(.rect(cornerRadius:12))
                .overlay { RoundedRectangle(cornerRadius:12).strokeBorder(.white.opacity(0.12)) }
                .overlay {
                    if chosen {
                        RoundedRectangle(cornerRadius:15).stroke(Color.accentColor,lineWidth:2.5).padding(-3)
                    }
                }
                .contentShape(.rect(cornerRadius:12))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(photo.credit + " " + photo.title)
        .overlay(alignment:.topTrailing) {
            if hovering || favorite {
                Button { model.toggle(photo) } label: {
                    Image(systemName:favorite ? "heart.fill" : "heart")
                        .foregroundStyle(favorite ? Color.pink : Color.white)
                        .frame(width:28,height:28).background(.black.opacity(0.55),in:Circle())
                }.buttonStyle(.plain).padding(7).accessibilityLabel("Toggle Favorite")
            }
        }
        .onHover { hovering = $0 }
        .animation(reduceMotion ? nil : .easeOut(duration:0.16),value:hovering)
        .contextMenu {
            if let page = photo.wallhavenPage {
                Link(destination:page) { Label("Open on Wallhaven",systemImage:"arrow.up.right.square") }
            }
            Button("Set as Wallpaper",systemImage:"desktopcomputer") { model.apply(photo) }.disabled(model.busy)
            Button(favorite ? "Remove from Favorites" : "Add to Favorites",systemImage:"heart") { model.toggle(photo) }
            Menu("Collections") { Membership(model:model,photo:photo) }
            Button("Save As…",systemImage:"square.and.arrow.down") { model.apply(photo,export:true) }.disabled(model.busy)
        }
    }
}

private typealias TileState<Value> = SwiftUI.State<Value>

struct FeaturedPhoto: View {
    let model:Library
    let photo:Photo
    private var favorite:Bool { model.favorites.contains(photo) }
    func step(_ delta:Int) {
        let items = model.items
        guard let i = items.firstIndex(of:photo) else { return }
        model.selected = items[(i + delta + items.count) % items.count]
        model.message = ""
    }
    func arrow(_ delta:Int) -> some View {
        Button { step(delta) } label: {
            Image(systemName:delta < 0 ? "chevron.left" : "chevron.right")
                .font(.body.bold()).frame(width:34,height:34).contentShape(Circle())
        }.accessibilityLabel(delta < 0 ? "Previous Photo" : "Next Photo")
    }
    var body: some View {
        PreviewImage(photo:photo,width:1800)
            .aspectRatio(2.0,contentMode:.fit)
            .overlay(alignment:.topLeading) {
                if let page = photo.wallhavenPage {
                    Link(destination:page) {
                        Label("Open on Wallhaven",systemImage:"arrow.up.right.square")
                            .font(.callout.weight(.semibold)).foregroundStyle(.white)
                            .padding(.horizontal,12).frame(height:34)
                            .background(.black.opacity(0.65),in:Capsule())
                    }.buttonStyle(.plain).help(page.absoluteString).padding(16)
                }
            }
            .overlay(alignment:.topTrailing) {
                if model.items.count > 1 {
                    HStack(spacing:0) {
                        arrow(-1)
                        Rectangle().fill(.white.opacity(0.3)).frame(width:1,height:14)
                        arrow(1)
                    }.buttonStyle(.plain).foregroundStyle(.white)
                     .background(.black.opacity(0.44),in:Capsule())
                     .overlay { Capsule().strokeBorder(.white.opacity(0.18)) }.padding(16)
                }
            }
            .overlay(alignment:.bottom) {
                HStack(spacing:10) {
                    VStack(alignment:.leading,spacing:4) {
                        Text(photo.group == "Wallhaven" ? "Wallhaven" : photo.title)
                            .font(.title2.bold()).lineLimit(1)
                        Label(photo.group == "Wallhaven" ? photo.title : photo.credit,systemImage:"photo")
                            .font(.callout.weight(.medium)).foregroundStyle(.white.opacity(0.88)).lineLimit(1)
                    }
                    Spacer()
                    Menu { Membership(model:model,photo:photo) } label: {
                        Image(systemName:"rectangle.stack.badge.plus").font(.title3)
                            .frame(width:38,height:38).background(.black.opacity(0.45),in:Circle())
                    }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
                     .help("Collections").accessibilityLabel("Collections")
                    Button { model.toggle(photo) } label: {
                        Image(systemName:favorite ? "heart.fill" : "heart")
                            .font(.title3.weight(.medium)).foregroundStyle(favorite ? Color.pink : Color.white)
                            .frame(width:38,height:38).background(.ultraThinMaterial,in:Circle())
                            .environment(\.colorScheme,.dark)
                    }.help("Toggle Favorite").accessibilityLabel("Toggle Favorite")
                    Button { model.apply(photo) } label: {
                        Label("Set as Wallpaper",systemImage:"desktopcomputer")
                            .font(.body.weight(.semibold)).foregroundStyle(.black)
                            .padding(.horizontal,16).frame(height:38).background(.white,in:Capsule())
                    }.disabled(model.busy)
                }.buttonStyle(.plain).foregroundStyle(.white).padding(20).padding(.top,50)
                 .background(LinearGradient(colors:[.clear,.black.opacity(0.72)],startPoint:.top,endPoint:.bottom))
            }
            .clipShape(.rect(cornerRadius:20))
            .overlay { RoundedRectangle(cornerRadius:20).strokeBorder(.white.opacity(0.12)) }
            .shadow(color:.black.opacity(0.12),radius:9,y:5)
    }
}
