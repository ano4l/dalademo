import SwiftUI

// MARK: - ServeHub Color Palette (matching Figma exactly)
extension Color {
    // Primary brand
    static let shGreen      = Color(hex: "2D7A3E")
    static let shGreenBright = Color(hex: "5CDB80")
    static let shGreenDark  = Color(hex: "1B5E20")
    static let shBannerBg   = Color(hex: "121812")

    // Text hierarchy
    static let shText       = Color(hex: "111111")
    static let shText2      = Color(hex: "767676")
    static let shText3      = Color(hex: "999999")

    // Surfaces
    static let shBg         = Color(hex: "F8F9FA")
    static let shLight      = Color(hex: "F5F5F5")
    static let shCream      = Color(hex: "EDE8DF")
    static let shCard       = Color.white
    static let shSearchBg   = Color(hex: "F1F3F5")
    static let shBorder     = Color(hex: "EBEBEB")

    // Accents
    static let shStar       = Color(hex: "FFC107")
    static let shLive       = Color(hex: "4CAF50")
    static let shAmber      = Color(hex: "FCD34D")
    static let shBlue       = Color(hex: "4A8FE8")
    static let shRed        = Color(hex: "E05A4A")
    static let shPurple     = Color(hex: "A87CE8")
    static let shTeal       = Color(hex: "2DD4BF")

    // Glass morphism (dark pages)
    static let glassBg      = Color.white.opacity(0.07)
    static let glassBorder  = Color.white.opacity(0.14)
    static let glassBgLight = Color.white.opacity(0.72)

    // Hex initializer
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default: (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Glass Morphism Modifiers

struct GlassBackground: ViewModifier {
    var dark: Bool = false

    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial)
            .overlay(
                RoundedRectangle(cornerRadius: 26)
                    .stroke(dark ? Color.white.opacity(0.14) : Color.white.opacity(0.80), lineWidth: 1)
            )
    }
}

extension View {
    func glassBackground(dark: Bool = false) -> some View {
        modifier(GlassBackground(dark: dark))
    }
}

// MARK: - Image URLs (matching ServeHubUI exactly)

enum SHImages {
    static let cleaning    = "https://images.unsplash.com/photo-1652829069968-4ded3e30f411?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&w=400"
    static let plumbing    = "https://images.unsplash.com/photo-1529836349180-223cd77d8cb6?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&w=400"
    static let electrical  = "https://images.unsplash.com/photo-1610056494052-6a4f83a8368c?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&w=400"
    static let beauty      = "https://images.unsplash.com/photo-1711274091943-5aae912e6985?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&w=400"
    static let landscaping = "https://images.unsplash.com/photo-1632320668827-1f2cc4713b9f?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&w=400"
    static let moving      = "https://images.unsplash.com/photo-1700165644892-3dd6b67b25bc?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&w=400"
    static let hvac        = "https://images.unsplash.com/photo-1761330440311-16e160cad236?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&w=400"

    // Hero slides
    static let hero1 = "https://images.unsplash.com/photo-1758273238564-806f750a2cce?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&w=800"
    static let hero2 = "https://images.unsplash.com/photo-1613545325268-9265e1609167?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&w=800"
    static let hero3 = "https://images.unsplash.com/photo-1606676539940-12768ce0e762?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&w=800"

    static func providerImage(for category: String, providerName: String) -> String {
        switch category.lowercased() {
        case "cleaning":
            return cleaning
        case "plumbing":
            return plumbing
        case "electrical":
            return electrical
        case "beauty":
            return beauty
        case "landscaping":
            return landscaping
        case "moving":
            return moving
        case "hvac":
            return hvac
        default:
            let hash = abs(providerName.hashValue) % 6
            switch hash {
            case 0:
                return cleaning
            case 1:
                return plumbing
            case 2:
                return electrical
            case 3:
                return beauty
            case 4:
                return landscaping
            default:
                return hvac
            }
        }
    }
}

// MARK: - Reusable Components

struct AsyncImageView: View {
    let url: String
    var contentMode: ContentMode = .fill

    var body: some View {
        AsyncImage(url: URL(string: url)) { phase in
            switch phase {
            case .success(let image):
                image.resizable().aspectRatio(contentMode: contentMode)
            case .failure:
                Rectangle().fill(Color.shLight)
                    .overlay(Image(systemName: "photo").foregroundColor(.shText3))
            case .empty:
                Rectangle().fill(Color.shLight)
                    .overlay(ProgressView().tint(.shText3))
            @unknown default:
                Rectangle().fill(Color.shLight)
            }
        }
    }
}

struct StarRatingView: View {
    let rating: Double
    var size: CGFloat = 14

    var body: some View {
        HStack(spacing: 1) {
            Image(systemName: "star.fill")
                .font(.system(size: size))
                .foregroundColor(.shStar)
            Text(rating == 5.0 ? "5" : String(format: "%.1f", rating))
                .font(.system(size: size - 2, weight: .medium))
                .foregroundColor(.shText2)
        }
    }
}
