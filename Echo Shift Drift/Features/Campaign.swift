import SwiftUI

struct HomePage: View {
    @EnvironmentObject var hub: Hub
    var body: some View {
        GeometryReader { geo in
            let available = geo.size.height
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 8) {
                        BrandMark().frame(width: 34, height: 30)
                        Micro("Echo Shift", Paint.paper, 13)
                        Spacer()
                        Button {
                            hub.tab(.profile)
                        } label: {
                            HStack(spacing: 9) {
                                Text(hub.profile.name).font(sans(12, true)).foregroundColor(Paint.muted).lineLimit(1)
                                Avatar(image: hub.photo, size: 31)
                            }
                        }.accessibilityLabel("Open player profile")
                    }.frame(height: 38).padding(.bottom, 1)
                    if let l = hub.currentCampaign {
                        ZStack(alignment: .topLeading) {
                            Plate(number: l.chapter + 1)
                            LinearGradient(
                                stops: [
                                    .init(color: .black.opacity(0.13), location: 0),
                                    .init(color: .clear, location: 0.46),
                                    .init(color: .black.opacity(0.12), location: 0.72),
                                    .init(color: Paint.base.opacity(0.83), location: 1),
                                ], startPoint: .top, endPoint: .bottom)
                            FrameMarks()
                            VStack(alignment: .leading, spacing: 0) {
                                HStack(spacing: 7) {
                                    Circle().fill(Paint.ice).frame(width: 6, height: 6)
                                    Micro("Dual-dimension puzzle", Paint.paper, 9)
                                }
                                VStack(alignment: .leading, spacing: -23) {
                                    Text("ECHO")
                                    Text("SHIFT")
                                }.font(display(min(85, max(65, available * 0.112)))).tracking(-4.8).foregroundColor(
                                    Paint.paper
                                ).padding(.top, 8).accessibilityLabel("Echo Shift")
                                Spacer()
                                HStack(alignment: .bottom) {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Micro("Chapter " + two(l.chapter + 1), Paint.ice, 9)
                                        Text(Chapter.names[l.chapter]).font(sans(23, true))
                                    }
                                    Spacer()
                                    let position = (hub.levels.firstIndex(of: l) ?? 0) % 10
                                    VStack(alignment: .trailing, spacing: 8) {
                                        Micro("FIELD " + two(position + 1) + " / 10", Paint.paper, 9)
                                        Ticks(count: 10, filled: position + 1).frame(width: 75)
                                    }
                                }
                            }.padding(21)
                        }.frame(height: max(272, min(390, available * 0.475))).box(12)
                        Button {
                            hub.continueCampaign()
                        } label: {
                            HStack(spacing: 13) {
                                Image(systemName: "play.fill").font(.system(size: 15))
                                VStack(alignment: .leading, spacing: 1) {
                                    Micro(
                                        l.id.replacingOccurrences(of: "C", with: "FIELD ").replacingOccurrences(
                                            of: "-", with: ".") + "  /  " + l.name, Paint.base.opacity(0.72), 9)
                                    Text("Enter campaign").font(sans(19, true))
                                }
                                Spacer()
                                Image(systemName: "arrow.right").font(.system(size: 19, weight: .semibold))
                            }.foregroundColor(Paint.base).padding(.horizontal, 18).frame(height: 60).background(
                                Paint.fire
                            ).clipShape(RoundedRectangle(cornerRadius: 9))
                        }.accessibilityLabel("Enter campaign")
                    }
                    SectionLine(text: "Game modes", link: "View all") { hub.navigate(.modes) }.padding(.top, 3)
                    HStack(spacing: 12) {
                        ModeTile(title: "Endless", category: "GENERATIVE", art: 7, accent: Paint.ice) {
                            hub.navigate(.endless)
                        }
                        ModeTile(title: "Level editor", category: "WORKSHOP", art: 8, accent: Paint.violet) {
                            hub.navigate(.workshop)
                        }
                    }.frame(height: max(125, min(192, available * 0.222)))
                }.padding(.horizontal, 20).padding(.top, 5).padding(.bottom, 15).frame(maxWidth: 580)
            }.frame(maxWidth: .infinity)
        }
    }
}

struct ModeTile: View {
    var title: String
    var category: String
    var art: Int
    var accent: Color
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            ZStack(alignment: .bottomLeading) {
                Plate(number: art)
                LinearGradient(
                    colors: [.clear, Paint.base.opacity(0.03), Paint.base.opacity(0.94)], startPoint: .top,
                    endPoint: .bottom)
                VStack(alignment: .leading, spacing: 2) {
                    Micro(category, accent, 8)
                    HStack {
                        Text(title).font(sans(19, true)).foregroundColor(Paint.paper)
                        Spacer()
                        Image(systemName: "arrow.up.right").font(.system(size: 12, weight: .semibold)).foregroundColor(
                            accent)
                    }
                }.padding(13)
            }.box(10)
        }.accessibilityLabel(title)
    }
}

struct ContentPage<Content: View>: View {
    var content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 17) { content }.frame(maxWidth: 580).padding(.horizontal, 20).padding(
                .top, 6
            ).padding(.bottom, 22).frame(maxWidth: .infinity)
        }
    }
}

struct ModesPage: View {
    @EnvironmentObject var hub: Hub
    var body: some View {
        ContentPage {
            PageTop(label: "Mission control")
            PageTitle(tag: "Field access", text: "GAME MODES")
            ForEach(0..<3, id: \.self) { i in
                Button {
                    if i == 0 { hub.navigate(.chapters) } else { hub.navigate(i == 1 ? .endless : .workshop) }
                } label: {
                    ZStack(alignment: .bottomLeading) {
                        Plate(number: [1, 7, 8][i])
                        LinearGradient(colors: [.clear, Paint.base.opacity(0.86)], startPoint: .top, endPoint: .bottom)
                        HStack(alignment: .bottom) {
                            VStack(alignment: .leading, spacing: 3) {
                                Micro(
                                    ["60 FIELDS · 6 CHAPTERS", "PROCEDURAL FIELDS", "LOCAL CREATION"][i], Paint.ice, 9)
                                Text(["Campaign", "Endless", "Level editor"][i]).font(display(34))
                            }
                            Spacer()
                            Image(systemName: "arrow.up.right")
                        }.padding(17)
                    }.frame(height: 144).box()
                }
            }
            LineRow(icon: "hand.draw", title: "Flight school", note: "Practice mirrored movement.") {
                hub.navigate(.tutorial)
            }
        }
    }
}

struct AtlasPage: View {
    @EnvironmentObject var hub: Hub
    var body: some View {
        ContentPage {
            HStack {
                BrandMark().frame(width: 32, height: 29)
                Micro("Campaign", Paint.paper, 12)
                Spacer()
                Micro("\(hub.progress.campaignCount) / 60 FIELDS", Paint.ice)
            }.frame(height: 37)
            PageTitle(tag: "Campaign directory", text: "CHAPTER ATLAS")
            ForEach(0..<6, id: \.self) { ch in
                let chapter = hub.levels.filter { $0.chapter == ch }
                let done = chapter.filter { hub.progress.results[$0.id] != nil }.count
                let open = chapter.first.map(hub.unlocked) ?? false
                Button {
                    hub.navigate(.levels(ch))
                } label: {
                    ZStack(alignment: .leading) {
                        Plate(number: ch + 1)
                        LinearGradient(
                            colors: [Paint.base.opacity(0.86), Paint.base.opacity(0.34), .clear], startPoint: .leading,
                            endPoint: .trailing)
                        HStack {
                            VStack(alignment: .leading, spacing: 5) {
                                Micro("Chapter " + two(ch + 1), open ? Paint.ice : Paint.muted, 9)
                                Text(Chapter.names[ch].uppercased()).font(display(30)).tracking(-0.9)
                                HStack(spacing: 7) {
                                    Ticks(count: 10, filled: done).frame(width: 65)
                                    Micro("\(done) / 10", Paint.paper, 8)
                                }
                            }
                            Spacer()
                            Image(systemName: open ? "arrow.up.right" : "lock.fill").font(
                                .system(size: 12, weight: .semibold)
                            ).foregroundColor(Paint.paper).padding(9).background(Paint.base.opacity(0.7)).clipShape(
                                Circle())
                        }.padding(.horizontal, 16)
                    }.frame(height: 100).box()
                }.accessibilityLabel("Chapter \(ch+1), \(Chapter.names[ch])")
            }
        }
    }
}
struct LevelsPage: View {
    @EnvironmentObject var hub: Hub
    var chapter: Int
    var body: some View {
        let levels = hub.levels.filter { $0.chapter == chapter }
        ContentPage {
            PageTop(label: "Chapter atlas", right: "\(two(chapter+1)) / 06")
            ZStack(alignment: .bottomLeading) {
                Plate(number: chapter + 1)
                LinearGradient(colors: [.clear, Paint.base.opacity(0.9)], startPoint: .top, endPoint: .bottom)
                VStack(alignment: .leading, spacing: 2) {
                    Micro("Chapter " + two(chapter + 1), Paint.ice)
                    Text(Chapter.names[chapter].uppercased()).font(display(43)).tracking(-1.6)
                    Text(Chapter.notes[chapter]).font(sans(13))
                }.padding(17)
            }.frame(height: 174).box()
            SectionLine(text: "Fields", link: "Flight school") { hub.navigate(.tutorial) }
            VStack(spacing: 0) {
                ForEach(Array(levels.enumerated()), id: \.element.id) { i, l in
                    let open = hub.unlocked(l)
                    let record = hub.progress.results[l.id]
                    Button {
                        hub.start(l, restore: true)
                    } label: {
                        HStack(spacing: 13) {
                            Text(two(i + 1)).font(.system(size: 17, weight: .medium, design: .monospaced))
                                .foregroundColor(open ? Paint.ice : Paint.muted)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(l.name).font(sans(15, true))
                                Micro(
                                    record.map { "Best · \($0.moves) moves" } ?? "Par · \(l.par) moves", Paint.muted, 8)
                            }
                            Spacer()
                            Image(systemName: open ? (record == nil ? "arrow.right" : "checkmark.circle") : "lock")
                                .font(.system(size: 13)).foregroundColor(open ? Paint.fire : Paint.muted)
                        }.padding(.horizontal, 15).frame(height: 52).contentShape(Rectangle())
                    }.disabled(!open).accessibilityLabel("Field \(i+1), \(l.name)")
                    if i < levels.count - 1 { Divider().background(Paint.line) }
                }
            }.box()
        }
    }
}
