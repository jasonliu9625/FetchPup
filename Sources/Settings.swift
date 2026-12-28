import SwiftUI

private struct BreedIllustration: NSViewRepresentable {
    let breed: Breed
    let selected: Bool

    final class PortraitView: NSView {
        override var isFlipped: Bool { true }
        var puppy = Puppy(heading:1.10,time:1,sit:1)
        override func draw(_ dirtyRect: NSRect) {
            let c = NSGraphicsContext.current!.cgContext
            c.saveGState()
            c.translateBy(x:bounds.midX,y:bounds.midY+13)
            c.scaleBy(x:1.26,y:1.26)
            puppy.draw()
            c.restoreGState()
        }
    }
    func makeNSView(context: Context) -> PortraitView { PortraitView() }
    func updateNSView(_ view: PortraitView, context: Context) {
        view.puppy.breed = breed
        view.puppy.waiting = selected ? 1.4 : 0
        view.needsDisplay = true
    }
}

struct DogSettings: View {
    @State var selection: Breed
    @AppStorage("followDistance") private var distance: FollowDistance = .medium
    @AppStorage("typingMode") private var mode: TypingMode = .smart
    let onChoose: (Breed) -> Void
    var body: some View {
        VStack(alignment:.leading, spacing:16) {
            Text("小狗形象").font(.title2.bold())
            HStack(spacing:12) {
                ForEach(Breed.allCases) { breed in
                    let chosen = selection == breed
                    Button {
                        selection = breed
                        onChoose(breed)
                    } label: {
                        VStack(spacing:0) {
                            BreedIllustration(breed:breed,selected:chosen)
                                .frame(width:128,height:105)
                                .allowsHitTesting(false)
                            Text(breed.name).font(.system(size:14,weight:.medium))
                                .foregroundStyle(.primary).padding(.bottom,14)
                        }
                        .background(RoundedRectangle(cornerRadius:16).fill(Color(nsColor:.controlBackgroundColor)))
                        .overlay(RoundedRectangle(cornerRadius:16).stroke(chosen ? Color.accentColor : .secondary.opacity(0.2),lineWidth:chosen ? 2 : 1))
                        .overlay(alignment:.topTrailing) {
                            if chosen {
                                Image(systemName:"checkmark.circle.fill").font(.system(size:16))
                                    .foregroundStyle(Color.accentColor).padding(8)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(breed.name)
                    .accessibilityAddTraits(chosen ? .isSelected : [])
                }
            }
            Divider()
            Text("离球距离").font(.headline)
            choices(FollowDistance.allCases,selection:$distance) { $0.name }
            Text("打字时").font(.headline)
            choices(TypingMode.allCases,selection:$mode) { $0.name }
            Text(mode.detail)
                .font(.callout)
                .foregroundStyle(.secondary)
                .frame(width:408,alignment:.leading)
                .fixedSize(horizontal:false,vertical:true)
        }
        .padding(24)
        .fixedSize()
    }

    private func choices<T: Hashable>(_ items: [T], selection: Binding<T>, label: @escaping (T) -> String) -> some View {
        HStack(spacing:4) {
            ForEach(items,id: \.self) { item in
                let active = selection.wrappedValue == item
                Button {
                    selection.wrappedValue = item
                } label: {
                    Text(label(item))
                        .fontWeight(active ? .semibold : .regular)
                        .frame(maxWidth:.infinity,minHeight:30)
                        .foregroundStyle(active ? Color.white : .primary)
                        .background(RoundedRectangle(cornerRadius:7).fill(active ? Color.accentColor : .clear))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(active ? .isSelected : [])
            }
        }
        .padding(3)
        .frame(width:408)
        .background(RoundedRectangle(cornerRadius:10).fill(.secondary.opacity(0.12)))
    }
}
