import Foundation

struct AppSession: Codable, Equatable {
    let userId: Int
    let providerId: Int?
    let fullName: String
    let email: String
    let phoneNumber: String
    let role: UserRole
    let emailVerified: Bool
    let accessToken: String
    let refreshToken: String
}

enum UserRole: String, Codable, CaseIterable {
    case customer = "CUSTOMER"
    case provider = "PROVIDER"
    case admin = "ADMIN"
    case support = "SUPPORT"

    var displayName: String {
        switch self {
        case .customer:
            return "Customer"
        case .provider:
            return "Provider"
        case .admin:
            return "Admin"
        case .support:
            return "Support"
        }
    }

    var demoDescription: String {
        switch self {
        case .customer:
            return "Browse providers, request bookings, and track notifications."
        case .provider:
            return "Manage incoming jobs, chat with customers, and progress work."
        case .admin:
            return "Review disputes, monitor payments, and oversee operations."
        case .support:
            return "Follow escalations, check timelines, and keep customers updated."
        }
    }
}

struct PagedResponse<Value: Decodable>: Decodable {
    let content: [Value]
    let totalElements: Int?
    let totalPages: Int?
    let number: Int?
    let size: Int?
}

struct AuthPayload: Codable {
    let userId: Int
    let providerId: Int?
    let fullName: String
    let email: String
    let phoneNumber: String
    let role: UserRole
    let emailVerified: Bool
    let accessToken: String
    let refreshToken: String

    var session: AppSession {
        AppSession(
            userId: userId,
            providerId: providerId,
            fullName: fullName,
            email: email,
            phoneNumber: phoneNumber,
            role: role,
            emailVerified: emailVerified,
            accessToken: accessToken,
            refreshToken: refreshToken
        )
    }
}

struct CustomerProfile: Codable {
    let id: Int
    let fullName: String
    let email: String
    let phoneNumber: String
    let avatarUrl: String?
}

struct CustomerAddress: Codable, Identifiable, Hashable {
    let id: Int
    let label: String
    let value: String
    let note: String?
    let defaultAddress: Bool
}

struct ServiceOfferingRecord: Codable, Identifiable, Hashable {
    let id: Int
    let providerId: Int
    let providerName: String
    let providerCity: String
    let providerBio: String
    let verificationStatus: String
    let averageRating: Decimal?
    let reviewCount: Int?
    let serviceRadiusKm: Int?
    let latitude: Double?
    let longitude: Double?
    let category: String
    let serviceName: String
    let pricingType: String
    let price: Decimal
    let estimatedDurationMinutes: Int
}

struct ProviderReviewRecord: Codable, Identifiable, Hashable {
    let id: Int
    let bookingId: Int
    let customerId: Int
    let customerName: String
    let providerId: Int
    let rating: Int
    let qualityRating: Int?
    let punctualityRating: Int?
    let professionalismRating: Int?
    let comment: String?
    let providerResponse: String?
    let createdAt: String
}

enum FeedReactionType: String, Codable {
    case like = "LIKE"
    case repost = "REPOST"
}

struct FeedCommentRecord: Codable, Identifiable, Hashable {
    let id: Int
    let offeringId: Int
    let authorId: Int
    let authorName: String
    let content: String
    let createdAt: Date
}

struct FeedPostRecord: Codable, Identifiable, Hashable {
    let id: Int
    let providerId: Int
    let providerName: String
    let providerAvatarUrl: String?
    let category: String
    let serviceName: String
    let caption: String?
    let city: String
    let verified: Bool
    let rating: Decimal?
    let reviewCount: Int
    let likes: Int
    let comments: Int
    let reposts: Int
    let likedByViewer: Bool
    let repostedByViewer: Bool
    let commentPreview: [FeedCommentRecord]
}

struct ReactionToggleRecord: Codable {
    let offeringId: Int
    let type: FeedReactionType
    let active: Bool
    let likes: Int
    let reposts: Int
    let comments: Int
}

enum BookingStatusValue: String, Codable {
    case requested = "REQUESTED"
    case accepted = "ACCEPTED"
    case inProgress = "IN_PROGRESS"
    case completed = "COMPLETED"
    case declined = "DECLINED"
    case expired = "EXPIRED"
    case cancelled = "CANCELLED"
    case reviewable = "REVIEWABLE"

    var displayLabel: String {
        switch self {
        case .requested:
            return "Requested"
        case .accepted:
            return "Accepted"
        case .inProgress:
            return "In Progress"
        case .completed:
            return "Completed"
        case .declined:
            return "Declined"
        case .expired:
            return "Expired"
        case .cancelled:
            return "Cancelled"
        case .reviewable:
            return "Reviewable"
        }
    }

    var isUpcoming: Bool {
        switch self {
        case .requested, .accepted, .inProgress:
            return true
        case .completed, .declined, .expired, .cancelled, .reviewable:
            return false
        }
    }
}

struct BookingRecord: Codable, Identifiable, Hashable {
    let id: Int
    let status: BookingStatusValue
    let customerId: Int
    let customerName: String
    let providerId: Int
    let providerName: String
    let serviceOfferingId: Int
    let serviceName: String
    let estimatedDurationMinutes: Int?
    let scheduledFor: Date
    let address: String
    let notes: String?
    let quotedPrice: Decimal
    let cancelledReason: String?
    let createdAt: String?

    var isPast: Bool {
        !status.isUpcoming || scheduledFor < Date()
    }
}

struct BookableDayRecord: Codable, Identifiable, Hashable {
    let rawDate: String
    let dayOfWeek: Int
    let dayName: String
    let enabled: Bool
    let startTime: String?
    let endTime: String?
    let slots: [BookableSlotRecord]

    enum CodingKeys: String, CodingKey {
        case rawDate = "date"
        case dayOfWeek
        case dayName
        case enabled
        case startTime
        case endTime
        case slots
    }

    var id: String { rawDate }

    var date: Date? {
        ServeHubDate.localDay.date(from: rawDate)
    }
}

struct BookableSlotRecord: Codable, Hashable, Identifiable {
    let startsAt: Date
    let endsAt: Date
    let label: String

    var id: String { startsAt.ISO8601Format() }
}

struct LoginRequestBody: Encodable {
    let email: String
    let password: String
}

struct RegisterRequestBody: Encodable {
    let fullName: String
    let email: String
    let phoneNumber: String
    let password: String
    let role: UserRole
    let city: String?
    let serviceRadiusKm: Int?
    let bio: String?
}

struct RefreshRequestBody: Encodable {
    let refreshToken: String
}

struct UpdateCustomerProfileRequestBody: Encodable {
    let fullName: String
    let email: String
    let phoneNumber: String
    let avatarUrl: String?
}

struct CreateCustomerAddressRequestBody: Encodable {
    let label: String
    let value: String
    let note: String?
    let defaultAddress: Bool
}

struct CreateBookingRequestBody: Encodable {
    let customerId: Int?
    let providerId: Int
    let serviceOfferingId: Int
    let scheduledFor: Date
    let address: String
    let notes: String?
}

struct CreateReviewRequestBody: Encodable {
    let rating: Int
    let qualityRating: Int
    let punctualityRating: Int
    let professionalismRating: Int
    let comment: String
}

struct BookingReasonRequestBody: Encodable {
    let reason: String
}

struct BookingRescheduleRequestBody: Encodable {
    let newScheduledFor: Date
    let reason: String?
}

enum PaymentStatusRecord: String, Codable {
    case initiated = "INITIATED"
    case authorized = "AUTHORIZED"
    case captured = "CAPTURED"
    case failed = "FAILED"
    case refunded = "REFUNDED"

    var label: String {
        switch self {
        case .initiated: return "Initiated"
        case .authorized: return "Authorized"
        case .captured: return "Captured"
        case .failed: return "Failed"
        case .refunded: return "Refunded"
        }
    }
}

struct PaymentRecord: Codable, Identifiable, Hashable {
    let id: Int
    let bookingId: Int
    let status: PaymentStatusRecord
    let grossAmount: Decimal
    let commissionAmount: Decimal
    let providerNetAmount: Decimal
    let reference: String
    let updatedAt: Date
}

enum DisputeStatusRecord: String, Codable {
    case open = "OPEN"
    case inReview = "IN_REVIEW"
    case resolved = "RESOLVED"
    case closed = "CLOSED"

    var label: String {
        switch self {
        case .open: return "Open"
        case .inReview: return "In Review"
        case .resolved: return "Resolved"
        case .closed: return "Closed"
        }
    }
}

struct DisputeRecord: Codable, Identifiable, Hashable {
    let id: Int
    let bookingId: Int
    let openedById: Int
    let openedByName: String
    let reason: String
    let status: DisputeStatusRecord
    let resolutionType: String?
    let resolutionNotes: String?
    let resolvedByName: String?
    let createdAt: String
    let updatedAt: String
}

struct CreateDisputeRequestBody: Encodable {
    let bookingId: Int
    let reason: String
}

struct BookingEventRecord: Codable, Identifiable, Hashable {
    let id: Int
    let eventType: String
    let detail: String
    let occurredAt: Date
}

struct ChatMessageRecord: Codable, Identifiable, Hashable {
    let id: Int
    let bookingId: Int
    let senderId: Int
    let senderName: String
    let content: String
    let sentAt: Date
    let clientMessageId: String?
}

struct CreateChatMessageRequestBody: Encodable {
    let content: String
    let clientMessageId: String?
}

struct NotificationRecord: Codable, Identifiable, Hashable {
    let id: Int
    let type: String
    let title: String
    let message: String
    let read: Bool
    let link: String?
    let createdAt: String
}

struct MessageResponse: Codable {
    let message: String
}

struct ForgotPasswordRequestBody: Encodable {
    let email: String
}

struct ResetPasswordRequestBody: Encodable {
    let token: String
    let newPassword: String
}

enum ServeHubDate {
    static let localDay: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    static let shortDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_ZA")
        formatter.timeZone = TimeZone(identifier: "Africa/Johannesburg")
        formatter.dateFormat = "EEE, d MMM"
        return formatter
    }()

    static let dateTime: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_ZA")
        formatter.timeZone = TimeZone(identifier: "Africa/Johannesburg")
        formatter.dateFormat = "d MMM yyyy 'at' HH:mm"
        return formatter
    }()

    static let time: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_ZA")
        formatter.timeZone = TimeZone(identifier: "Africa/Johannesburg")
        formatter.dateFormat = "HH:mm"
        return formatter
    }()
}

enum ServeHubFormatting {
    static let currency: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_ZA")
        formatter.numberStyle = .currency
        formatter.currencyCode = "ZAR"
        formatter.maximumFractionDigits = 0
        formatter.minimumFractionDigits = 0
        return formatter
    }()

    static func currencyString(from value: Decimal) -> String {
        currency.string(from: value as NSDecimalNumber) ?? "R0"
    }
}

extension FeedPostRecord {
    func updatingReaction(_ reaction: ReactionToggleRecord) -> FeedPostRecord {
        FeedPostRecord(
            id: id,
            providerId: providerId,
            providerName: providerName,
            providerAvatarUrl: providerAvatarUrl,
            category: category,
            serviceName: serviceName,
            caption: caption,
            city: city,
            verified: verified,
            rating: rating,
            reviewCount: reviewCount,
            likes: reaction.likes,
            comments: reaction.comments,
            reposts: reaction.reposts,
            likedByViewer: reaction.type == .like ? reaction.active : likedByViewer,
            repostedByViewer: reaction.type == .repost ? reaction.active : repostedByViewer,
            commentPreview: commentPreview
        )
    }
}
