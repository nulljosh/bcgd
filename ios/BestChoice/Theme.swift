import SwiftUI
import CoreText

// The website's look (brand/tokens.css): teal, deep teal, charcoal, sage and a light grey surface.
// Headings are Choice Display, our cut of Barlow Condensed; everything else is Open Sans.
extension Color {
    static let teal = Color(red: 0x1B / 255, green: 0x59 / 255, blue: 0x59 / 255)
    static let deep = Color(red: 0x13 / 255, green: 0x40 / 255, blue: 0x40 / 255)
    static let charcoal = Color(red: 0x3A / 255, green: 0x3E / 255, blue: 0x40 / 255)
    static let sage = Color(red: 0x8D / 255, green: 0xA6 / 255, blue: 0xA6 / 255)
    static let surface = Color(red: 0xF2 / 255, green: 0xF2 / 255, blue: 0xF2 / 255)
    static let ink = Color(red: 0x0E / 255, green: 0x30 / 255, blue: 0x30 / 255)
    static let planks = Color(red: 0x1D / 255, green: 0x1F / 255, blue: 0x20 / 255)
    static let alert = Color(red: 0x9E / 255, green: 0x1C / 255, blue: 0x1C / 255)
}

enum Typeface {
    /// Each file is named after the font inside it. The Open Sans weights are cut from the variable
    /// font into real files, because a variable font's weights go by different names on a Mac and
    /// an iPhone.
    static let names = ["BarlowCondensed-Bold", "BarlowCondensed-SemiBold", "OpenSans-Regular", "OpenSans-SemiBold", "OpenSans-Bold"]

    /// Fonts are registered here, not in Info.plist. A name that fails to load falls back to the
    /// system font without a word, so debug builds stop instead.
    static func register() {
        for f in names {
            guard let url = Bundle.main.url(forResource: f, withExtension: "ttf") else { assertionFailure("missing \(f).ttf"); continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
        for n in names { assert(UIFont(name: n, size: 12) != nil, "font \(n) did not load") }
    }
}

extension Font {
    static func head(_ size: CGFloat, relativeTo style: Font.TextStyle = .title) -> Font {
        .custom("BarlowCondensed-Bold", size: size, relativeTo: style)
    }
    static func subhead(_ size: CGFloat, relativeTo style: Font.TextStyle = .headline) -> Font {
        .custom("BarlowCondensed-SemiBold", size: size, relativeTo: style)
    }
    static func copy(_ size: CGFloat = 16, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("OpenSans-Regular", size: size, relativeTo: style)
    }
    static func copyBold(_ size: CGFloat = 16, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("OpenSans-SemiBold", size: size, relativeTo: style)
    }
    static func label(_ size: CGFloat = 14) -> Font {
        .custom("OpenSans-Bold", size: size, relativeTo: .subheadline)
    }
}

// MARK: - Buttons: the site's two capsules. Call is charcoal, Book is teal.

struct Capsule50: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var still
    var fill: Color
    var text: Color = .white
    var outline: Color? = nil

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.label(14))
            .tracking(0.4)
            .textCase(.uppercase)
            .multilineTextAlignment(.center)
            .foregroundStyle(text)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 50)
            // A capsule at one line; a label that wraps at large text keeps its corners off the glyph.
            .background(fill, in: RoundedRectangle(cornerRadius: 25))
            .overlay { if let outline { RoundedRectangle(cornerRadius: 25).strokeBorder(outline, lineWidth: 2) } }
            .opacity(configuration.isPressed ? 0.8 : 1)
            .scaleEffect(configuration.isPressed && !still ? 0.98 : 1)
            .animation(still ? nil : .easeInOut(duration: 0.2), value: configuration.isPressed)
    }
}

/// "CALL ANYTIME (604) 240-0180" and "BOOK A SERVICE", stacked, as under every section of the site.
struct CallAndBook: View {
    @EnvironmentObject private var router: Router
    var service: String? = nil
    var onDark = false

    var body: some View {
        VStack(spacing: 12) {
            Link(destination: Shop.tel) { Label("Call anytime \(Shop.phoneText)", systemImage: "phone.fill") }
                .buttonStyle(Capsule50(fill: .charcoal, outline: onDark ? .white : nil))
            Button { router.book(service) } label: { Label("Book a service", systemImage: "calendar") }
                .buttonStyle(Capsule50(fill: .teal, outline: onDark ? .white : nil))
        }
    }
}

// MARK: - Pieces

/// Section heading: Choice Display, deep teal, tracking opened a touch like the web cut.
struct Heading: View {
    let text: String
    var size: CGFloat = 30
    var color: Color = .deep
    var centered = false

    init(_ text: String, size: CGFloat = 30, color: Color = .deep, centered: Bool = false) {
        self.text = text; self.size = size; self.color = color; self.centered = centered
    }

    var body: some View {
        Text(text)
            .font(.head(size))
            .tracking(size * 0.016)
            .foregroundStyle(color)
            .multilineTextAlignment(centered ? .center : .leading)
            .frame(maxWidth: .infinity, alignment: centered ? .center : .leading)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }
}

/// The site's card: light grey, a deep teal line along the bottom.
struct SiteCard: ViewModifier {
    var fill: Color = .surface
    func body(content: Content) -> some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(fill)
            .overlay(alignment: .bottom) { Rectangle().fill(Color.deep).frame(height: 3) }
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

extension View {
    func siteCard(fill: Color = .surface) -> some View { modifier(SiteCard(fill: fill)) }
}

struct RoundIcon: View {
    let symbol: String
    var size: CGFloat = 44
    var square = false

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Color.teal, in: RoundedRectangle(cornerRadius: square ? 10 : size / 2, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// The hero's slanted bottom edge.
struct Slant: Shape {
    var drop: CGFloat = 28
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: r.origin)
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - drop))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

/// A picture from the website's img folder, which ships inside the app as is.
struct SitePhoto: View {
    let path: String
    var body: some View {
        if let image = Photos.load(path) {
            Image(uiImage: image).resizable()
        } else {
            Color.surface
        }
    }
}

enum Photos {
    private static let cache = NSCache<NSString, UIImage>()
    static func load(_ path: String) -> UIImage? {
        if let hit = cache.object(forKey: path as NSString) { return hit }
        guard let url = Bundle.main.resourceURL?.appendingPathComponent("img/\(path)"),
              let image = UIImage(contentsOfFile: url.path) else { return nil }
        cache.setObject(image, forKey: path as NSString)
        return image
    }
}

/// The dark wood band behind page titles, as on every page of the site.
struct PlanksBand<Content: View>: View {
    var drop: CGFloat = 28
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(.horizontal, 16)
            .padding(.top, 32)
            .padding(.bottom, 32 + drop)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                ZStack {
                    Color.planks
                    SitePhoto(path: "planks-carbon-oak.webp").scaledToFill()
                    Color.black.opacity(0.5)
                }
                .accessibilityHidden(true)
                .allowsHitTesting(false)
            }
            .clipShape(Slant(drop: drop))
    }
}

/// Wrapping row of pills, for the towns. The homepage centres its rows; a form lines them up.
struct Flow: Layout {
    var spacing: CGFloat = 8
    var centered = false

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(proposal.width ?? .infinity, subviews)
        return CGSize(width: proposal.width ?? rows.width, height: rows.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = arrange(bounds.width, subviews)
        // How far each row reaches, to share out the space left beside it.
        var ends: [CGFloat: CGFloat] = [:]
        for (i, p) in rows.points.enumerated() {
            ends[p.y] = max(ends[p.y] ?? 0, p.x + min(subviews[i].sizeThatFits(.unspecified).width, bounds.width))
        }
        for (i, p) in rows.points.enumerated() {
            let wide = subviews[i].sizeThatFits(.unspecified).width > bounds.width
            let indent = centered ? max(0, bounds.width - (ends[p.y] ?? 0)) / 2 : 0
            subviews[i].place(at: CGPoint(x: bounds.minX + indent + p.x, y: bounds.minY + p.y), proposal: wide ? ProposedViewSize(width: bounds.width, height: nil) : .unspecified)
        }
    }

    private func arrange(_ width: CGFloat, _ subviews: Subviews) -> (points: [CGPoint], width: CGFloat, height: CGFloat) {
        var points: [CGPoint] = []
        var x: CGFloat = 0, y: CGFloat = 0, line: CGFloat = 0, widest: CGFloat = 0
        for s in subviews {
            var size = s.sizeThatFits(.unspecified)
            // A pill wider than the row wraps inside it instead of running off the screen.
            if size.width > width { size = s.sizeThatFits(ProposedViewSize(width: width, height: nil)) }
            if x > 0 && x + size.width > width { x = 0; y += line + spacing; line = 0 }
            points.append(CGPoint(x: x, y: y))
            x += size.width + spacing
            line = max(line, size.height)
            widest = max(widest, x - spacing)
        }
        return (points, widest, y + line)
    }
}

/// A town, as the homepage draws it: teal, white, Choice Display.
struct Pill: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.head(17, relativeTo: .subheadline))
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .background(Color.teal, in: Capsule())
    }
}

struct Stars: View {
    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<5, id: \.self) { _ in Image(systemName: "star.fill") }
        }
        .font(.footnote)
        .foregroundStyle(Color.teal)
        .accessibilityElement()
        .accessibilityLabel("5 out of 5 stars")
    }
}
