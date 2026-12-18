//
//  Icons.swift
//  Planout
//

import SwiftUI

nonisolated struct Icon: Equatable, Hashable, Sendable {
    let paths: [String]
    var filled: Bool = false

    init(_ path: String, filled: Bool = false) {
        self.paths = [path]
        self.filled = filled
    }

    init(paths: [String], filled: Bool = false) {
        self.paths = paths
        self.filled = filled
    }
}

nonisolated enum Icons {

    static let moon = Icon("M20.5 14.8A8.6 8.6 0 0 1 9.2 3.5a9 9 0 1 0 11.3 11.3Z")
    static let film = Icon("M3.5 6.5h17v11h-17zM8.5 6.5v11M15.5 6.5v11M3.5 12h17")
    static let dine = Icon("M7 3v7a2 2 0 0 0 4 0V3M9 10v11M17.5 3c-1.4 1.6-2 3.2-2 5.2s.6 3 2 3.2V21")
    static let cup = Icon("M4.5 8.5h11v4.5a5 5 0 0 1-5 5h-1a5 5 0 0 1-5-5V8.5ZM15.5 9.5H18a2.5 2.5 0 0 1 0 5h-2.5M7.5 3v2M12 3v2")
    static let walk = Icon("M13.5 4.8a1.6 1.6 0 1 0 0-.1M12.5 21l.8-6-3-2.6V8.4l3.7 1.6 1.9 2.9M10.4 21 9 17")
    static let couch = Icon("M4.5 12V9.2a2 2 0 0 1 2-2h11a2 2 0 0 1 2 2V12M3.5 12h17v6h-17zM6.5 18v2M17.5 18v2")
    static let noodle = Icon("M5 9.5h14l-1.3 8a2 2 0 0 1-2 1.7H8.3a2 2 0 0 1-2-1.7L5 9.5ZM9 9.5C9 6 10.4 4 12 4s3 2 3 5.5")
    static let candle = Icon("M12 4c1.6 1.6 2.2 2.6 2.2 3.7A2.2 2.2 0 0 1 12 10a2.2 2.2 0 0 1-2.2-2.3C9.8 6.6 10.4 5.6 12 4ZM8.5 12h7v8h-7z")
    static let cloud = Icon("M7 17.5h9a3.6 3.6 0 0 0 .4-7.2 5.2 5.2 0 0 0-9.9 1.4A3.5 3.5 0 0 0 7 17.5Z")
    static let pin = Icon("M12 21c4.3-4.4 6.5-7.6 6.5-10.4A6.5 6.5 0 0 0 5.5 10.6C5.5 13.4 7.7 16.6 12 21ZM12 12.2a1.8 1.8 0 1 0 0-3.6 1.8 1.8 0 0 0 0 3.6Z")
    static let phone = Icon("M8.2 3.5H5.6a1.6 1.6 0 0 0-1.6 1.7c.4 8 6.8 14.4 14.8 14.8a1.6 1.6 0 0 0 1.7-1.6v-2.6a1.6 1.6 0 0 0-1.2-1.6l-2.8-.7a1.6 1.6 0 0 0-1.6.5l-1 1.1a12.5 12.5 0 0 1-5.4-5.4l1.1-1a1.6 1.6 0 0 0 .5-1.6l-.7-2.8a1.6 1.6 0 0 0-1.6-1.2Z")
    static let person = Icon("M12 11.2a3.6 3.6 0 1 0 0-7.2 3.6 3.6 0 0 0 0 7.2ZM5 20.2a7 7 0 0 1 14 0")
    static let couple = Icon("M12 20.5 5.2 13.6a4.3 4.3 0 1 1 6.8-5.2 4.3 4.3 0 1 1 6.8 5.2L12 20.5Z")
    static let friends = Icon("M9 11a3.4 3.4 0 1 0 0-6.8A3.4 3.4 0 0 0 9 11ZM2.8 19.6a6.2 6.2 0 0 1 12.4 0M16.6 5.1a3.4 3.4 0 0 1 0 6.6M17.4 13.9a6.2 6.2 0 0 1 3.8 5.7")
    static let family = Icon("M8 10.5a2.8 2.8 0 1 0 0-5.6 2.8 2.8 0 0 0 0 5.6ZM3 19.5a5 5 0 0 1 10 0M16 12.5a2.4 2.4 0 1 0 0-4.8 2.4 2.4 0 0 0 0 4.8ZM13.5 19.5a3.6 3.6 0 0 1 7.2 0")
    static let leaf = Icon("M20 4c0 8.5-5.2 12.5-10.5 12.5a4.8 4.8 0 0 1 0-9.5C13.5 7 16.5 6 20 4ZM4 20c3.6-3.8 6-5.8 8.5-6.8")
    static let bolt = Icon("M13.2 3 5.6 13.6h5.2l-.8 7.4 8.4-11h-5.2V3Z")
    static let sparkle = Icon("M12 3.5l2 5.7 5.7 2-5.7 2-2 5.7-2-5.7-5.7-2 5.7-2 2-5.7ZM18.5 16.5l.8 2 2 .8-2 .8-.8 2-.8-2-2-.8 2-.8.8-2Z")
    static let home = Icon("M4 10.4 12 4l8 6.4V19a1.6 1.6 0 0 1-1.6 1.6H5.6A1.6 1.6 0 0 1 4 19v-8.6ZM9.6 20.6v-6h4.8v6")
    static let locate = Icon("M20 4 4 10.6l6.8 2.6 2.6 6.8L20 4Z")
    static let globe = Icon("M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18ZM3.5 12h17M12 3c2.4 2.5 3.6 5.5 3.6 9s-1.2 6.5-3.6 9c-2.4-2.5-3.6-5.5-3.6-9S9.6 5.5 12 3Z")
    static let instagram = Icon("M7.8 3.5h8.4a4.3 4.3 0 0 1 4.3 4.3v8.4a4.3 4.3 0 0 1-4.3 4.3H7.8a4.3 4.3 0 0 1-4.3-4.3V7.8a4.3 4.3 0 0 1 4.3-4.3ZM12 15.6a3.6 3.6 0 1 0 0-7.2 3.6 3.6 0 0 0 0 7.2ZM17.1 6.9h.01")
    static let facebook = Icon("M14.5 20.5v-7h2.6l.4-3h-3V8.6c0-.9.3-1.5 1.6-1.5h1.6V4.4a20 20 0 0 0-2.3-.1c-2.3 0-3.9 1.4-3.9 4v2.2H8.9v3h2.6v7")
    static let compass = Icon("M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18ZM15.6 8.4l-2 5.2-5.2 2 2-5.2 5.2-2Z")
    static let user = Icon("M12 11.6a3.8 3.8 0 1 0 0-7.6 3.8 3.8 0 0 0 0 7.6ZM4.8 20.4a7.2 7.2 0 0 1 14.4 0")
    static let crown = Icon("M4 8.5 8 13l4-7 4 7 4-4.5-1.6 9.5H5.6L4 8.5Z")
    static let bookmark = Icon("M6.5 4h11v16.5L12 16.6l-5.5 3.9V4Z")
    static let wand = Icon("M5 19 15.5 8.5M17 3.5l.9 2.3 2.3.9-2.3.9-.9 2.3-.9-2.3-2.3-.9 2.3-.9L17 3.5Z")
    static let infinity = Icon("M8.4 8.5a3.5 3.5 0 1 0 0 7c3.5 0 3.7-7 7.2-7a3.5 3.5 0 1 1 0 7c-3.5 0-3.7-7-7.2-7Z")
    static let clock = Icon("M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18ZM12 7.5V12l3 1.8")
    static let music = Icon("M9 18.2V6l10-2v12.2M9 18.2a2.5 2.5 0 1 1-5 0 2.5 2.5 0 0 1 5 0ZM19 16.2a2.5 2.5 0 1 1-5 0 2.5 2.5 0 0 1 5 0Z")
    static let sunset = Icon("M4 18.5h16M12 3.5v3M6.2 7.2l2.1 2.1M17.8 7.2l-2.1 2.1M17 18.5a5 5 0 0 0-10 0")
    static let wine = Icon("M8 3h8l-.4 5.2a3.6 3.6 0 0 1-7.2 0L8 3ZM12 11.8V20M8.5 20h7")
    static let sweet = Icon("M7.6 10.2a4.4 4.4 0 1 1 8.8 0M6.8 10.2h10.4L12 21 6.8 10.2Z")
    static let pencil = Icon("M4 20h4L19 9a2.8 2.8 0 0 0-4-4L4 16v4ZM13.5 6.5l4 4")

    static let arrowRight = Icon("M5 12h13m-5-6 6 6-6 6")
    static let arrowLeft = Icon("M19 12H6m5-6-6 6 6 6")
    static let chevronRight = Icon("m9 5 7 7-7 7")
    static let close = Icon("M6 6l12 12M18 6 6 18")
    static let plus = Icon("M12 5v14M5 12h14")
    static let minus = Icon("M5 12h14")
    static let check = Icon("M5 12.8 9.5 17 19 7.5")
    static let share = Icon("M12 14.5V3.5M8.2 7.2 12 3.5l3.8 3.7M8.5 10H7a1.8 1.8 0 0 0-1.8 1.8v6.9A1.8 1.8 0 0 0 7 20.5h10a1.8 1.8 0 0 0 1.8-1.8v-6.9A1.8 1.8 0 0 0 17 10h-1.5")
    static let refresh = Icon("M4 12a8 8 0 0 1 13.7-5.6L20 8.5M20 4v4.5h-4.5M20 12a8 8 0 0 1-13.7 5.6L4 15.5M4 20v-4.5h4.5")
    static let shield = Icon("M12 3.5 5 6.2v5.1c0 4.3 2.9 7.6 7 9.2 4.1-1.6 7-4.9 7-9.2V6.2L12 3.5Z")

    static let apple = Icon(
        "M16.6 12.7c0-2.3 1.9-3.4 2-3.5-1.1-1.6-2.8-1.8-3.4-1.8-1.5-.2-2.8.8-3.5.8s-1.9-.8-3.1-.8c-1.6 0-3 .9-3.8 2.3-1.6 2.8-.4 7 1.2 9.3.8 1.1 1.7 2.4 2.9 2.3 1.2 0 1.6-.7 3.1-.7s1.8.7 3.1.7c1.3 0 2.1-1.1 2.8-2.3.9-1.3 1.3-2.6 1.3-2.7 0 0-2.5-1-2.6-3.6ZM14.3 5.6c.6-.8 1.1-1.9 1-3-1 0-2.2.6-2.9 1.5-.6.7-1.2 1.9-1 3 1.1.1 2.2-.6 2.9-1.5Z",
        filled: true
    )

    static let google = Icon(paths: [
        "M21 12.2A9 9 0 1 1 18.4 6",
        "M21 12.2h-8.4",
    ])
}

struct IconView: View {
    let icon: Icon
    var size: CGFloat = 20
    var color: Color = Theme.Ink.dim
    var lineWidth: CGFloat = 1.5

    var body: some View {
        ZStack {
            ForEach(Array(icon.paths.enumerated()), id: \.offset) { _, data in
                let shape = SVGShape(data: data)
                if icon.filled {
                    shape.fill(color)
                } else {
                    shape.stroke(
                        color,
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
                    )
                }
            }
        }
        .frame(width: size, height: size)
    }
}

#Preview("Icon set") {
    let all: [(String, Icon)] = [
        ("moon", Icons.moon), ("film", Icons.film), ("dine", Icons.dine), ("cup", Icons.cup),
        ("walk", Icons.walk), ("couch", Icons.couch), ("noodle", Icons.noodle),
        ("candle", Icons.candle), ("cloud", Icons.cloud), ("pin", Icons.pin),
        ("person", Icons.person), ("couple", Icons.couple), ("friends", Icons.friends),
        ("family", Icons.family), ("leaf", Icons.leaf), ("bolt", Icons.bolt),
        ("sparkle", Icons.sparkle), ("home", Icons.home), ("compass", Icons.compass),
        ("user", Icons.user), ("crown", Icons.crown), ("bookmark", Icons.bookmark),
        ("wand", Icons.wand), ("infinity", Icons.infinity), ("clock", Icons.clock),
        ("music", Icons.music), ("arrowRight", Icons.arrowRight), ("arrowLeft", Icons.arrowLeft),
        ("chevron", Icons.chevronRight), ("close", Icons.close), ("check", Icons.check),
        ("share", Icons.share), ("refresh", Icons.refresh), ("shield", Icons.shield),
        ("apple", Icons.apple), ("google", Icons.google),
    ]

    return ScrollView {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 22) {
            ForEach(all, id: \.0) { name, icon in
                VStack(spacing: 8) {
                    IconView(icon: icon, size: 28, color: Theme.Palette.accentBright)
                    Text(name).font(Typo.micro).foregroundStyle(Theme.Ink.quaternary)
                }
            }
        }
        .padding(24)
    }
    .background(Theme.Grad.app)
}
