import SwiftUI

struct Provider: Identifiable, Hashable {
    let id: Int
    let name: String
    let type: String
    let rating: Double
    let reviews: Int
    let price: String
    let imageURL: String
    let city: String
    let bio: String
    let serviceRadiusKm: Int?
    let serviceOfferingId: Int?
    let estimatedDurationMinutes: Int?
    let latitude: Double?
    let longitude: Double?

    init(
        id: Int,
        name: String,
        type: String,
        rating: Double,
        reviews: Int,
        price: String,
        imageURL: String,
        city: String = "Johannesburg",
        bio: String = "",
        serviceRadiusKm: Int? = nil,
        serviceOfferingId: Int? = nil,
        estimatedDurationMinutes: Int? = nil,
        latitude: Double? = nil,
        longitude: Double? = nil
    ) {
        self.id = id
        self.name = name
        self.type = type
        self.rating = rating
        self.reviews = reviews
        self.price = price
        self.imageURL = imageURL
        self.city = city
        self.bio = bio
        self.serviceRadiusKm = serviceRadiusKm
        self.serviceOfferingId = serviceOfferingId
        self.estimatedDurationMinutes = estimatedDurationMinutes
        self.latitude = latitude
        self.longitude = longitude
    }

    init(offering: ServiceOfferingRecord) {
        self.init(
            id: offering.providerId,
            name: offering.providerName,
            type: offering.category,
            rating: NSDecimalNumber(decimal: offering.averageRating ?? 0).doubleValue,
            reviews: offering.reviewCount ?? 0,
            price: ServeHubFormatting.currencyString(from: offering.price),
            imageURL: SHImages.providerImage(for: offering.category, providerName: offering.providerName),
            city: offering.providerCity,
            bio: offering.providerBio,
            serviceRadiusKm: offering.serviceRadiusKm,
            serviceOfferingId: offering.id,
            estimatedDurationMinutes: offering.estimatedDurationMinutes,
            latitude: offering.latitude,
            longitude: offering.longitude
        )
    }
}

struct ServiceCategory: Identifiable {
    let id: String
    let label: String
    let imageURL: String
}

struct HeroSlide: Identifiable {
    let id: Int
    let headline: [String]
    let sub: String
    let pillColor: Color
    let imageURL: String
}

struct ReviewItem: Identifiable {
    let id: Int
    let name: String
    let initials: String
    let color: Color
    let rating: Int
    let date: String
    let text: String
}

extension ReviewItem {
    init(review: ProviderReviewRecord) {
        self.init(
            id: review.id,
            name: review.customerName,
            initials: review.customerName
                .split(separator: " ")
                .prefix(2)
                .compactMap { $0.first }
                .map(String.init)
                .joined(),
            color: ReviewPalette.color(for: review.customerName),
            rating: review.rating,
            date: review.createdAt,
            text: review.comment ?? "Customer left a rating without additional notes."
        )
    }
}

private enum ReviewPalette {
    static let colors: [Color] = [
        Color(hex: "E8A87C"),
        Color(hex: "7CB9E8"),
        Color(hex: "A87CE8"),
        Color(hex: "90EE90"),
        Color(hex: "FFB6C1"),
        Color(hex: "FFD580")
    ]

    static func color(for name: String) -> Color {
        let value = abs(name.hashValue) % colors.count
        return colors[value]
    }
}

enum SHData {
    static let scrollCategories: [ServiceCategory] = [
        .init(id: "all", label: "All", imageURL: SHImages.cleaning),
        .init(id: "cleaning", label: "Cleaning", imageURL: SHImages.cleaning),
        .init(id: "plumbing", label: "Plumbing", imageURL: SHImages.plumbing),
        .init(id: "electric", label: "Electrical", imageURL: SHImages.electrical),
        .init(id: "hvac", label: "HVAC", imageURL: SHImages.hvac),
        .init(id: "beauty", label: "Beauty", imageURL: SHImages.beauty),
    ]

    static let gridCategories: [ServiceCategory] = [
        .init(id: "cleaning", label: "Cleaning", imageURL: SHImages.cleaning),
        .init(id: "plumbing", label: "Plumbing", imageURL: SHImages.plumbing),
        .init(id: "electrical", label: "Electrical", imageURL: SHImages.electrical),
        .init(id: "hvac", label: "HVAC", imageURL: SHImages.hvac),
        .init(id: "landscaping", label: "Landscaping", imageURL: SHImages.landscaping),
        .init(id: "moving", label: "Moving", imageURL: SHImages.moving),
        .init(id: "beauty", label: "Beauty", imageURL: SHImages.beauty),
        .init(id: "security", label: "Security", imageURL: SHImages.electrical),
    ]

    static let providers: [Provider] = [
        .init(id: 1, name: "Deep Clean Pro", type: "Cleaning", rating: 4.9, reviews: 281, price: "R49", imageURL: SHImages.cleaning),
        .init(id: 2, name: "AquaFix Plumbing", type: "Plumbing", rating: 4.8, reviews: 143, price: "R65", imageURL: SHImages.plumbing),
        .init(id: 3, name: "BrightSpark Elec.", type: "Electrical", rating: 5.0, reviews: 97, price: "R75", imageURL: SHImages.electrical),
        .init(id: 4, name: "CoolAir HVAC", type: "HVAC", rating: 4.7, reviews: 188, price: "R90", imageURL: SHImages.hvac),
        .init(id: 5, name: "GreenThumb Garden", type: "Landscaping", rating: 4.9, reviews: 64, price: "R55", imageURL: SHImages.landscaping),
        .init(id: 6, name: "GlowUp Beauty", type: "Beauty", rating: 4.8, reviews: 312, price: "R40", imageURL: SHImages.beauty),
    ]

    static let heroSlides: [HeroSlide] = [
        .init(id: 0, headline: ["First Booking", "Free"], sub: "New users · valid through 30 April", pillColor: .shGreen, imageURL: SHImages.hero1),
        .init(id: 1, headline: ["Premium Home", "Services"], sub: "Vetted pros, at your doorstep", pillColor: .shBlue, imageURL: SHImages.hero2),
        .init(id: 2, headline: ["Book in", "60 Seconds"], sub: "Fast, easy scheduling anytime", pillColor: .shRed, imageURL: SHImages.hero3),
    ]
}
