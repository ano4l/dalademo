import Foundation
import SwiftUI

@MainActor
final class AppState: ObservableObject {
    @Published var hasCompletedOnboarding: Bool
    @Published var isAuthenticated: Bool
    @Published var userName: String
    @Published var selectedTab: Tab = .home
    @Published var savedProviderIDs: Set<Int>

    @Published var isLoadingBootstrap = false
    @Published var isLoadingProviders = false
    @Published var isLoadingBookings = false
    @Published var isLoadingProfile = false
    @Published var isLoadingFeed = false
    @Published var globalError: String?

    @Published var providers: [Provider] = []
    @Published var bookings: [BookingRecord] = []
    @Published var customerProfile: CustomerProfile?
    @Published var addresses: [CustomerAddress] = []
    @Published var feedPosts: [FeedPostRecord] = []
    @Published var providerOfferings: [Int: [ServiceOfferingRecord]] = [:]
    @Published var providerReviews: [Int: [ProviderReviewRecord]] = [:]
    @Published var providerAvailability: [Int: [BookableDayRecord]] = [:]
    @Published var bookingPayments: [Int: PaymentRecord] = [:]
    @Published var bookingDisputes: [Int: DisputeRecord] = [:]
    @Published var bookingEvents: [Int: [BookingEventRecord]] = [:]
    @Published var bookingMessages: [Int: [ChatMessageRecord]] = [:]
    @Published var notifications: [NotificationRecord] = []
    @Published var focusedBookingID: Int?
    @Published var focusedDisputeBookingID: Int?
    @Published var requiresReauthentication = false
    @Published var reauthenticationReason: String?
    @Published private(set) var demoRole: UserRole

    enum Tab: String, CaseIterable {
        case home, browse, bookings, liked, profile
    }

    private let apiClient: APIClient
    private let defaults: UserDefaults
    private let demoModeEnabled: Bool
    private let sessionKey = "servehub.session"
    private let savedProvidersKey = "servehub.savedProviderIDs"
    private let demoRoleKey = "servehub.demoRole"
    private var hasLoadedInitialData = false
    private var activeSession: AppSession?

    init(
        apiClient: APIClient = APIClient(),
        defaults: UserDefaults = .standard,
        demoModeEnabled: Bool? = nil
    ) {
        self.apiClient = apiClient
        self.defaults = defaults
        let resolvedDemoMode = demoModeEnabled ?? AppState.defaultDemoMode()
        self.demoModeEnabled = resolvedDemoMode
        let resolvedDemoRole = AppState.defaultDemoRole(defaults: defaults)
        self.demoRole = resolvedDemoRole

        let storedSavedIDs = defaults.array(forKey: savedProvidersKey) as? [Int] ?? []
        self.savedProviderIDs = Set(storedSavedIDs)

        if let data = defaults.data(forKey: sessionKey),
           let session = try? JSONDecoder().decode(AppSession.self, from: data) {
            self.activeSession = session
            self.hasCompletedOnboarding = true
            self.isAuthenticated = true
            self.userName = session.fullName
            self.selectedTab = AppState.defaultTab(for: session.role)
        } else if self.demoModeEnabled {
            self.hasCompletedOnboarding = true
            self.isAuthenticated = true
            self.userName = AppState.demoIdentity(for: resolvedDemoRole).profile.fullName
            self.selectedTab = AppState.defaultTab(for: resolvedDemoRole)
        } else {
            self.hasCompletedOnboarding = false
            self.isAuthenticated = false
            self.userName = ""
        }

        if self.demoModeEnabled && activeSession == nil {
            seedDemoExperience()
        }
    }

    var upcomingBookings: [BookingRecord] {
        bookings
            .filter { $0.status.isUpcoming }
            .sorted { $0.scheduledFor < $1.scheduledFor }
    }

    var pastBookings: [BookingRecord] {
        bookings
            .filter(\.isPast)
            .sorted { $0.scheduledFor > $1.scheduledFor }
    }

    var defaultAddressValue: String {
        addresses.first(where: \.defaultAddress)?.value ?? ""
    }

    var customerInitials: String {
        let parts = userName.split(separator: " ").prefix(2)
        let initials = parts.compactMap { $0.first }.map(String.init).joined()
        return initials.isEmpty ? "SH" : initials
    }

    var currentUserRole: UserRole {
        activeSession?.role ?? demoRole
    }

    var unreadNotificationCount: Int {
        notifications.filter { !$0.read }.count
    }

    var isUsingDemoExperience: Bool {
        shouldUseDemoData
    }

    var canSwitchDemoRole: Bool {
        shouldUseDemoData
    }

    var currentAccountModeLabel: String {
        shouldUseDemoData ? "Demo workspace" : "Live account"
    }

    var currentAccountModeDetail: String {
        shouldUseDemoData
            ? "Seeded ServeHub data with instant actions and role switching."
            : "Connected to live ServeHub backend"
    }

    private var shouldUseDemoData: Bool {
        demoModeEnabled && activeSession == nil
    }

    func toggleSaved(_ id: Int) {
        if savedProviderIDs.contains(id) {
            savedProviderIDs.remove(id)
        } else {
            savedProviderIDs.insert(id)
        }
        defaults.set(Array(savedProviderIDs).sorted(), forKey: savedProvidersKey)
    }

    func skipToMain() {
        seedDemoExperience()
    }

    func switchDemoRole(to role: UserRole) {
        guard canSwitchDemoRole else {
            return
        }
        demoRole = role
        defaults.set(role.rawValue, forKey: demoRoleKey)
        seedDemoExperience()
    }

    func resetDemoExperience() {
        guard canSwitchDemoRole else {
            return
        }
        seedDemoExperience()
    }

    func openTab(_ tab: Tab) {
        selectedTab = tab
    }

    func openBookingDetail(bookingId: Int) {
        focusedBookingID = bookingId
        selectedTab = .bookings
    }

    func openDisputeCenter(bookingId: Int? = nil) {
        focusedDisputeBookingID = bookingId
        selectedTab = .profile
    }

    func bootstrapSessionIfNeeded() async {
        if shouldUseDemoData {
            if !hasLoadedInitialData {
                seedDemoExperience()
            }
            return
        }
        guard activeSession != nil, !hasLoadedInitialData, !isLoadingBootstrap else {
            return
        }
        do {
            try await refreshAppData(force: true)
        } catch {
            globalError = error.localizedDescription
        }
    }

    func signIn(email: String, password: String) async throws {
        let payload: AuthPayload = try await apiClient.post(
            "auth/login",
            body: LoginRequestBody(
                email: email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
                password: password
            )
        )
        applyAuthenticatedSession(payload.session)
        try await refreshAppData(force: true)
    }

    func signUp(fullName: String, email: String, phoneNumber: String, password: String) async throws {
        let payload: AuthPayload = try await apiClient.post(
            "auth/register",
            body: RegisterRequestBody(
                fullName: fullName.trimmingCharacters(in: .whitespacesAndNewlines),
                email: email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
                phoneNumber: phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines),
                password: password,
                role: .customer,
                city: nil,
                serviceRadiusKm: nil,
                bio: nil
            )
        )
        applyAuthenticatedSession(payload.session)
        try await refreshAppData(force: true)
    }

    func requestPasswordReset(email: String) async throws -> String {
        let normalizedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !normalizedEmail.isEmpty else {
            throw APIError.server("Enter your email address first.")
        }
        if shouldUseDemoData {
            return "If this email is registered, a reset link has been sent."
        }
        let response: MessageResponse = try await apiClient.post(
            "auth/forgot-password",
            body: ForgotPasswordRequestBody(email: normalizedEmail)
        )
        return response.message
    }

    func resetPassword(token: String, newPassword: String) async throws -> String {
        let normalizedToken = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedToken.isEmpty else {
            throw APIError.server("Paste the reset token first.")
        }
        guard newPassword.count >= 8 else {
            throw APIError.server("Password must be at least 8 characters.")
        }
        if shouldUseDemoData {
            return "Password has been reset successfully."
        }
        let response: MessageResponse = try await apiClient.post(
            "auth/reset-password",
            body: ResetPasswordRequestBody(token: normalizedToken, newPassword: newPassword)
        )
        return response.message
    }

    func signOut() {
        activeSession = nil
        hasLoadedInitialData = false
        defaults.removeObject(forKey: sessionKey)

        guard !demoModeEnabled else {
            seedDemoExperience()
            return
        }

        hasCompletedOnboarding = false
        isAuthenticated = false
        userName = ""
        requiresReauthentication = false
        reauthenticationReason = nil
        providers = []
        bookings = []
        customerProfile = nil
        addresses = []
        feedPosts = []
        providerOfferings = [:]
        providerReviews = [:]
        providerAvailability = [:]
        bookingPayments = [:]
        bookingDisputes = [:]
        bookingEvents = [:]
        bookingMessages = [:]
        notifications = []
        globalError = nil
    }

    func refreshAppData(force: Bool = false) async throws {
        if shouldUseDemoData {
            seedDemoExperience()
            return
        }
        guard activeSession != nil else {
            return
        }
        if isLoadingBootstrap && !force {
            return
        }

        isLoadingBootstrap = true
        globalError = nil
        defer { isLoadingBootstrap = false }

        async let providerResult = fetchProviders()
        async let bookingResult = fetchBookings()
        async let profileResult = fetchCustomerProfile()
        async let addressResult = fetchAddresses()

        let (loadedProviders, offeringsByProvider) = try await providerResult
        providers = loadedProviders
        providerOfferings = offeringsByProvider

        bookings = try await bookingResult
        customerProfile = try await profileResult
        addresses = try await addressResult

        userName = customerProfile?.fullName ?? activeSession?.fullName ?? userName
        hasCompletedOnboarding = true
        isAuthenticated = true
        hasLoadedInitialData = true
    }

    func reloadProviders() async {
        isLoadingProviders = true
        defer { isLoadingProviders = false }
        do {
            let (loadedProviders, offeringsByProvider) = try await fetchProviders()
            providers = loadedProviders
            providerOfferings = offeringsByProvider
        } catch {
            globalError = error.localizedDescription
        }
    }

    func reloadBookings() async {
        isLoadingBookings = true
        defer { isLoadingBookings = false }
        do {
            bookings = try await fetchBookings()
        } catch {
            globalError = error.localizedDescription
        }
    }

    func reloadCustomerProfile() async {
        isLoadingProfile = true
        defer { isLoadingProfile = false }
        do {
            customerProfile = try await fetchCustomerProfile()
            addresses = try await fetchAddresses()
            userName = customerProfile?.fullName ?? userName
        } catch {
            globalError = error.localizedDescription
        }
    }

    func loadProviderDetail(providerId: Int, durationMinutes: Int = 60) async {
        if shouldUseDemoData {
            loadDemoProviderDetail(providerId: providerId, durationMinutes: durationMinutes)
            return
        }
        do {
            async let offeringsResult: PagedResponse<ServiceOfferingRecord> = apiClient.get(
                "catalog/services/providers/\(providerId)/offerings",
                queryItems: [URLQueryItem(name: "size", value: "20")]
            )
            async let reviewsResult: PagedResponse<ProviderReviewRecord> = apiClient.get(
                "providers/\(providerId)/reviews",
                queryItems: [URLQueryItem(name: "size", value: "10")]
            )
            async let availabilityResult: [BookableDayRecord] = apiClient.get(
                "providers/\(providerId)/availability/slots",
                queryItems: [
                    URLQueryItem(name: "days", value: "14"),
                    URLQueryItem(name: "durationMinutes", value: "\(durationMinutes)")
                ]
            )

            let fetchedOfferings = try await offeringsResult
            let fetchedReviews = try await reviewsResult
            let fetchedAvailability = try await availabilityResult

            providerOfferings[providerId] = fetchedOfferings.content.sorted { lhs, rhs in
                decimalToDouble(lhs.price) < decimalToDouble(rhs.price)
            }
            providerReviews[providerId] = fetchedReviews.content
            providerAvailability[providerId] = fetchedAvailability
        } catch {
            globalError = error.localizedDescription
        }
    }

    func reloadFeed(category: String? = nil, query: String? = nil) async {
        isLoadingFeed = true
        defer { isLoadingFeed = false }
        do {
            feedPosts = try await fetchFeed(category: category, query: query)
        } catch {
            globalError = error.localizedDescription
        }
    }

    func searchProviders(query: String) async throws -> [Provider] {
        let normalizedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedQuery.isEmpty else {
            if providers.isEmpty {
                let (loadedProviders, offeringsByProvider) = try await fetchProviders()
                providers = loadedProviders
                providerOfferings.merge(offeringsByProvider) { _, new in new }
            }
            return providers
        }

        if shouldUseDemoData {
            let searchValue = normalizedQuery.lowercased()
            return providers.filter { provider in
                provider.name.lowercased().contains(searchValue)
                    || provider.type.lowercased().contains(searchValue)
                    || provider.city.lowercased().contains(searchValue)
                    || (providerOfferings[provider.id] ?? []).contains { offering in
                        offering.serviceName.lowercased().contains(searchValue)
                    }
            }
        }

        let page: PagedResponse<ServiceOfferingRecord> = try await apiClient.get(
            "catalog/services/offerings",
            queryItems: [
                URLQueryItem(name: "query", value: normalizedQuery),
                URLQueryItem(name: "size", value: "24")
            ]
        )
        let (mappedProviders, offeringsByProvider) = mapProviders(from: page.content)
        providerOfferings.merge(offeringsByProvider) { _, new in new }
        return mappedProviders
    }

    func toggleFeedLike(offeringId: Int) async {
        if shouldUseDemoData {
            toggleDemoFeedLike(offeringId: offeringId)
            return
        }
        guard isAuthenticated else {
            globalError = "Sign in to like services and save your feed activity."
            return
        }

        do {
            let reaction: ReactionToggleRecord = try await withAuthorizedRequest { token in
                try await self.apiClient.post(
                    "social/feed/\(offeringId)/likes/toggle",
                    body: EmptyRequestBody(),
                    token: token
                )
            }

            if let index = feedPosts.firstIndex(where: { $0.id == offeringId }) {
                feedPosts[index] = feedPosts[index].updatingReaction(reaction)
            }
        } catch {
            globalError = error.localizedDescription
        }
    }

    func updateProfile(fullName: String, email: String, phoneNumber: String) async throws {
        if shouldUseDemoData {
            let updated = CustomerProfile(
                id: customerProfile?.id ?? 9001,
                fullName: fullName.trimmingCharacters(in: .whitespacesAndNewlines),
                email: email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
                phoneNumber: phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines),
                avatarUrl: customerProfile?.avatarUrl
            )
            customerProfile = updated
            userName = updated.fullName
            return
        }
        let updated: CustomerProfile = try await withAuthorizedRequest { token in
            try await self.apiClient.put(
                "customers/me",
                body: UpdateCustomerProfileRequestBody(
                    fullName: fullName.trimmingCharacters(in: .whitespacesAndNewlines),
                    email: email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
                    phoneNumber: phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines),
                    avatarUrl: self.customerProfile?.avatarUrl
                ),
                token: token
            )
        }
        customerProfile = updated
        userName = updated.fullName
        if var session = activeSession {
            session = AppSession(
                userId: session.userId,
                providerId: session.providerId,
                fullName: updated.fullName,
                email: updated.email,
                phoneNumber: updated.phoneNumber,
                role: session.role,
                emailVerified: session.emailVerified,
                accessToken: session.accessToken,
                refreshToken: session.refreshToken
            )
            persistSession(session)
        }
    }

    func addAddress(label: String, value: String, note: String?, isDefault: Bool) async throws {
        if shouldUseDemoData {
            let nextId = (addresses.map(\.id).max() ?? 2000) + 1
            if isDefault {
                addresses = addresses.map {
                    CustomerAddress(id: $0.id, label: $0.label, value: $0.value, note: $0.note, defaultAddress: false)
                }
            }
            addresses.insert(
                CustomerAddress(
                    id: nextId,
                    label: label.trimmingCharacters(in: .whitespacesAndNewlines),
                    value: value.trimmingCharacters(in: .whitespacesAndNewlines),
                    note: note?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfBlank,
                    defaultAddress: isDefault
                ),
                at: 0
            )
            return
        }
        let created: CustomerAddress = try await withAuthorizedRequest { token in
            try await self.apiClient.post(
                "customers/me/addresses",
                body: CreateCustomerAddressRequestBody(
                    label: label.trimmingCharacters(in: .whitespacesAndNewlines),
                    value: value.trimmingCharacters(in: .whitespacesAndNewlines),
                    note: note?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfBlank,
                    defaultAddress: isDefault
                ),
                token: token
            )
        }
        if isDefault {
            addresses = addresses.map {
                CustomerAddress(id: $0.id, label: $0.label, value: $0.value, note: $0.note, defaultAddress: false)
            }
        }
        addresses.insert(created, at: 0)
    }

    func createBooking(
        providerId: Int,
        serviceOfferingId: Int,
        scheduledFor: Date,
        address: String,
        notes: String?
    ) async throws -> BookingRecord {
        if shouldUseDemoData {
            let offering = (providerOfferings[providerId] ?? []).first(where: { $0.id == serviceOfferingId })
            let provider = providers.first(where: { $0.id == providerId })
            let created = BookingRecord(
                id: (bookings.map(\.id).max() ?? 3000) + 1,
                status: .requested,
                customerId: customerProfile?.id ?? 9001,
                customerName: customerProfile?.fullName ?? userName,
                providerId: providerId,
                providerName: provider?.name ?? "ServeHub Provider",
                serviceOfferingId: serviceOfferingId,
                serviceName: offering?.serviceName ?? provider?.type ?? "Service",
                estimatedDurationMinutes: offering?.estimatedDurationMinutes ?? provider?.estimatedDurationMinutes ?? 60,
                scheduledFor: scheduledFor,
                address: address.trimmingCharacters(in: .whitespacesAndNewlines),
                notes: notes?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfBlank,
                quotedPrice: offering?.price ?? 650,
                cancelledReason: nil,
                createdAt: DemoSnapshot.isoString(for: Date())
            )
            bookings.insert(created, at: 0)
            return created
        }
        let created: BookingRecord = try await withAuthorizedRequest { token in
            try await self.apiClient.post(
                "bookings",
                body: CreateBookingRequestBody(
                    customerId: nil,
                    providerId: providerId,
                    serviceOfferingId: serviceOfferingId,
                    scheduledFor: scheduledFor,
                    address: address.trimmingCharacters(in: .whitespacesAndNewlines),
                    notes: notes?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfBlank
                ),
                token: token
            )
        }
        bookings.insert(created, at: 0)
        return created
    }

    func cancelBooking(bookingId: Int, reason: String) async throws {
        let trimmedReason = reason.trimmingCharacters(in: .whitespacesAndNewlines)
        let safeReason = trimmedReason.isEmpty ? "Cancelled from iOS app." : trimmedReason

        if shouldUseDemoData {
            guard let index = bookings.firstIndex(where: { $0.id == bookingId }) else {
                throw APIError.server("Demo booking not found.")
            }
            let booking = bookings[index]
            guard booking.status == .requested || booking.status == .accepted else {
                throw APIError.server("Only requested or accepted bookings can be cancelled.")
            }
            bookings[index] = BookingRecord(
                id: booking.id,
                status: .cancelled,
                customerId: booking.customerId,
                customerName: booking.customerName,
                providerId: booking.providerId,
                providerName: booking.providerName,
                serviceOfferingId: booking.serviceOfferingId,
                serviceName: booking.serviceName,
                estimatedDurationMinutes: booking.estimatedDurationMinutes,
                scheduledFor: booking.scheduledFor,
                address: booking.address,
                notes: booking.notes,
                quotedPrice: booking.quotedPrice,
                cancelledReason: safeReason,
                createdAt: booking.createdAt
            )
            return
        }

        let updated: BookingRecord = try await withAuthorizedRequest { token in
            try await self.apiClient.post(
                "bookings/\(bookingId)/cancel",
                body: BookingReasonRequestBody(reason: safeReason),
                token: token
            )
        }
        if let index = bookings.firstIndex(where: { $0.id == bookingId }) {
            bookings[index] = updated
        } else {
            bookings.insert(updated, at: 0)
        }
    }

    func rebook(booking: BookingRecord) async throws -> BookingRecord {
        if !providers.contains(where: { $0.id == booking.providerId }) {
            let (loadedProviders, offeringsByProvider) = try await fetchProviders()
            providers = loadedProviders
            providerOfferings.merge(offeringsByProvider) { _, new in new }
        }

        if providerOfferings[booking.providerId] == nil || providerOfferings[booking.providerId]?.isEmpty == true {
            await loadProviderDetail(providerId: booking.providerId, durationMinutes: booking.estimatedDurationMinutes ?? 60)
        }

        let offeringId = resolvedOfferingID(for: booking)
        let nextDate = nextBookableDate(from: booking.scheduledFor)
        return try await createBooking(
            providerId: booking.providerId,
            serviceOfferingId: offeringId,
            scheduledFor: nextDate,
            address: booking.address,
            notes: booking.notes
        )
    }

    func rescheduleBooking(bookingId: Int, newScheduledFor: Date, reason: String?) async throws {
        let trimmedReason = reason?.trimmingCharacters(in: .whitespacesAndNewlines)
        let safeReason = trimmedReason?.isEmpty == true ? nil : trimmedReason

        if shouldUseDemoData {
            guard let index = bookings.firstIndex(where: { $0.id == bookingId }) else {
                throw APIError.server("Demo booking not found.")
            }
            let booking = bookings[index]
            guard booking.status == .requested || booking.status == .accepted else {
                throw APIError.server("Only requested or accepted bookings can be rescheduled.")
            }
            bookings[index] = BookingRecord(
                id: booking.id,
                status: booking.status,
                customerId: booking.customerId,
                customerName: booking.customerName,
                providerId: booking.providerId,
                providerName: booking.providerName,
                serviceOfferingId: booking.serviceOfferingId,
                serviceName: booking.serviceName,
                estimatedDurationMinutes: booking.estimatedDurationMinutes,
                scheduledFor: newScheduledFor,
                address: booking.address,
                notes: booking.notes,
                quotedPrice: booking.quotedPrice,
                cancelledReason: booking.cancelledReason,
                createdAt: booking.createdAt
            )
            return
        }

        let updated: BookingRecord = try await withAuthorizedRequest { token in
            try await self.apiClient.post(
                "bookings/\(bookingId)/reschedule",
                body: BookingRescheduleRequestBody(
                    newScheduledFor: newScheduledFor,
                    reason: safeReason
                ),
                token: token
            )
        }
        if let index = bookings.firstIndex(where: { $0.id == bookingId }) {
            bookings[index] = updated
        } else {
            bookings.insert(updated, at: 0)
        }
    }

    func loadPaymentForBooking(_ bookingId: Int) async {
        if shouldUseDemoData {
            if bookingPayments[bookingId] == nil,
               let booking = bookings.first(where: { $0.id == bookingId }) {
                bookingPayments[bookingId] = PaymentRecord(
                    id: 50_000 + bookingId,
                    bookingId: bookingId,
                    status: .authorized,
                    grossAmount: booking.quotedPrice,
                    commissionAmount: percentage(of: booking.quotedPrice, percent: 12),
                    providerNetAmount: percentage(of: booking.quotedPrice, percent: 88),
                    reference: "demo_pay_\(bookingId)",
                    updatedAt: Date()
                )
            }
            return
        }

        do {
            let payment: PaymentRecord = try await withAuthorizedRequest { token in
                try await self.apiClient.get("payments/booking/\(bookingId)", token: token)
            }
            bookingPayments[bookingId] = payment
        } catch {
            // Keep UI resilient when payment has not yet been created server-side.
        }
    }

    func authorizePaymentForBooking(_ bookingId: Int) async throws {
        if shouldUseDemoData {
            if let existing = bookingPayments[bookingId] {
                bookingPayments[bookingId] = PaymentRecord(
                    id: existing.id,
                    bookingId: existing.bookingId,
                    status: .authorized,
                    grossAmount: existing.grossAmount,
                    commissionAmount: existing.commissionAmount,
                    providerNetAmount: existing.providerNetAmount,
                    reference: existing.reference,
                    updatedAt: Date()
                )
            } else if let booking = bookings.first(where: { $0.id == bookingId }) {
                bookingPayments[bookingId] = PaymentRecord(
                    id: 50_000 + bookingId,
                    bookingId: bookingId,
                    status: .authorized,
                    grossAmount: booking.quotedPrice,
                    commissionAmount: percentage(of: booking.quotedPrice, percent: 12),
                    providerNetAmount: percentage(of: booking.quotedPrice, percent: 88),
                    reference: "demo_pay_\(bookingId)",
                    updatedAt: Date()
                )
            }
            return
        }

        let payment: PaymentRecord = try await withAuthorizedRequest { token in
            try await self.apiClient.post(
                "payments/booking/\(bookingId)/authorize",
                body: EmptyRequestBody(),
                token: token
            )
        }
        bookingPayments[bookingId] = payment
    }

    func capturePaymentForBooking(_ bookingId: Int) async throws {
        if shouldUseDemoData {
            if let existing = bookingPayments[bookingId] {
                bookingPayments[bookingId] = PaymentRecord(
                    id: existing.id,
                    bookingId: existing.bookingId,
                    status: .captured,
                    grossAmount: existing.grossAmount,
                    commissionAmount: existing.commissionAmount,
                    providerNetAmount: existing.providerNetAmount,
                    reference: existing.reference,
                    updatedAt: Date()
                )
            }
            return
        }

        let payment: PaymentRecord = try await withAuthorizedRequest { token in
            try await self.apiClient.post(
                "payments/booking/\(bookingId)/capture",
                body: EmptyRequestBody(),
                token: token
            )
        }
        bookingPayments[bookingId] = payment
    }

    func refundPaymentForBooking(_ bookingId: Int) async throws {
        if shouldUseDemoData {
            if let existing = bookingPayments[bookingId] {
                bookingPayments[bookingId] = PaymentRecord(
                    id: existing.id,
                    bookingId: existing.bookingId,
                    status: .refunded,
                    grossAmount: existing.grossAmount,
                    commissionAmount: existing.commissionAmount,
                    providerNetAmount: existing.providerNetAmount,
                    reference: existing.reference,
                    updatedAt: Date()
                )
            }
            return
        }

        let payment: PaymentRecord = try await withAuthorizedRequest { token in
            try await self.apiClient.post(
                "payments/booking/\(bookingId)/refund",
                body: EmptyRequestBody(),
                token: token
            )
        }
        bookingPayments[bookingId] = payment
    }

    func loadDisputes() async {
        if shouldUseDemoData {
            return
        }

        do {
            let page: PagedResponse<DisputeRecord> = try await withAuthorizedRequest { token in
                try await self.apiClient.get(
                    "disputes",
                    queryItems: [URLQueryItem(name: "size", value: "50")],
                    token: token
                )
            }
            for dispute in page.content {
                bookingDisputes[dispute.bookingId] = dispute
            }
        } catch {
            // Non-blocking for bookings UI.
        }
    }

    func fileDispute(bookingId: Int, reason: String) async throws {
        let trimmedReason = reason.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedReason.isEmpty else {
            throw APIError.server("Please share a reason for the dispute.")
        }

        if shouldUseDemoData {
            bookingDisputes[bookingId] = DisputeRecord(
                id: 70_000 + bookingId,
                bookingId: bookingId,
                openedById: activeSession?.userId ?? customerProfile?.id ?? 9001,
                openedByName: userName.ifBlank("ServeHub User"),
                reason: trimmedReason,
                status: .open,
                resolutionType: nil,
                resolutionNotes: nil,
                resolvedByName: nil,
                createdAt: DemoSnapshot.isoString(for: Date()),
                updatedAt: DemoSnapshot.isoString(for: Date())
            )
            return
        }

        let dispute: DisputeRecord = try await withAuthorizedRequest { token in
            try await self.apiClient.post(
                "disputes",
                body: CreateDisputeRequestBody(bookingId: bookingId, reason: trimmedReason),
                token: token
            )
        }
        bookingDisputes[bookingId] = dispute
    }

    func loadBookingEvents(_ bookingId: Int) async {
        if shouldUseDemoData {
            if bookingEvents[bookingId] == nil {
                bookingEvents[bookingId] = makeDemoBookingEvents(bookingId: bookingId)
            }
            return
        }
        do {
            let events: [BookingEventRecord] = try await withAuthorizedRequest { token in
                try await self.apiClient.get("bookings/\(bookingId)/events", token: token)
            }
            bookingEvents[bookingId] = events.sorted { $0.occurredAt > $1.occurredAt }
        } catch {
            // Keep the timeline view resilient and non-blocking.
        }
    }

    func loadBookingMessages(_ bookingId: Int) async {
        if shouldUseDemoData {
            if bookingMessages[bookingId] == nil {
                bookingMessages[bookingId] = makeDemoBookingMessages(bookingId: bookingId)
            }
            return
        }
        do {
            let page: PagedResponse<ChatMessageRecord> = try await withAuthorizedRequest { token in
                try await self.apiClient.get(
                    "bookings/\(bookingId)/messages",
                    queryItems: [URLQueryItem(name: "size", value: "100")],
                    token: token
                )
            }
            bookingMessages[bookingId] = page.content.sorted { $0.sentAt < $1.sentAt }
        } catch {
            // Keep the chat UI resilient and non-blocking.
        }
    }

    func sendBookingMessage(_ bookingId: Int, content: String) async throws {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw APIError.server("Message cannot be empty.")
        }

        if shouldUseDemoData {
            let message = ChatMessageRecord(
                id: bookingId * 1_000 + (bookingMessages[bookingId]?.count ?? 0) + 1,
                bookingId: bookingId,
                senderId: activeSession?.userId ?? customerProfile?.id ?? 9001,
                senderName: userName.ifBlank("You"),
                content: trimmed,
                sentAt: Date(),
                clientMessageId: UUID().uuidString
            )
            bookingMessages[bookingId, default: []].append(message)
            return
        }

        let created: ChatMessageRecord = try await withAuthorizedRequest { token in
            try await self.apiClient.post(
                "bookings/\(bookingId)/messages",
                body: CreateChatMessageRequestBody(
                    content: trimmed,
                    clientMessageId: UUID().uuidString
                ),
                token: token
            )
        }
        bookingMessages[bookingId, default: []].append(created)
    }

    func acceptBooking(_ bookingId: Int) async throws {
        try await updateBookingStatusAction(bookingId: bookingId, pathSuffix: "accept")
    }

    func declineBooking(_ bookingId: Int, reason: String) async throws {
        let safeReason = reason.trimmingCharacters(in: .whitespacesAndNewlines).ifBlank("Declined by provider.")
        try await updateBookingStatusAction(
            bookingId: bookingId,
            pathSuffix: "decline",
            payload: BookingReasonRequestBody(reason: safeReason)
        )
    }

    func startBooking(_ bookingId: Int) async throws {
        try await updateBookingStatusAction(bookingId: bookingId, pathSuffix: "start")
    }

    func completeBooking(_ bookingId: Int) async throws {
        try await updateBookingStatusAction(bookingId: bookingId, pathSuffix: "complete")
    }

    func loadNotifications() async {
        if shouldUseDemoData {
            if notifications.isEmpty {
                notifications = makeDemoNotifications()
            }
            return
        }
        do {
            let page: PagedResponse<NotificationRecord> = try await withAuthorizedRequest { token in
                try await self.apiClient.get(
                    "notifications",
                    queryItems: [URLQueryItem(name: "size", value: "30")],
                    token: token
                )
            }
            notifications = page.content
        } catch {
            // Non-blocking on home header.
        }
    }

    func markNotificationRead(_ id: Int) async {
        if shouldUseDemoData {
            if let index = notifications.firstIndex(where: { $0.id == id }) {
                let current = notifications[index]
                notifications[index] = NotificationRecord(
                    id: current.id,
                    type: current.type,
                    title: current.title,
                    message: current.message,
                    read: true,
                    link: current.link,
                    createdAt: current.createdAt
                )
            }
            return
        }
        do {
            let updated: NotificationRecord = try await withAuthorizedRequest { token in
                try await self.apiClient.patch(
                    "notifications/\(id)/read",
                    body: EmptyRequestBody(),
                    token: token
                )
            }
            if let index = notifications.firstIndex(where: { $0.id == id }) {
                notifications[index] = updated
            }
        } catch {
            // Keep UI responsive even if read call fails.
        }
    }

    func markAllNotificationsRead() async {
        if shouldUseDemoData {
            notifications = notifications.map { item in
                NotificationRecord(
                    id: item.id,
                    type: item.type,
                    title: item.title,
                    message: item.message,
                    read: true,
                    link: item.link,
                    createdAt: item.createdAt
                )
            }
            return
        }
        do {
            let _: Int = try await withAuthorizedRequest { token in
                try await self.apiClient.patch(
                    "notifications/read-all",
                    body: EmptyRequestBody(),
                    token: token
                )
            }
            notifications = notifications.map { item in
                NotificationRecord(
                    id: item.id,
                    type: item.type,
                    title: item.title,
                    message: item.message,
                    read: true,
                    link: item.link,
                    createdAt: item.createdAt
                )
            }
        } catch {
            // Ignore and keep local state unchanged.
        }
    }

    func handleNotificationTap(_ notification: NotificationRecord) {
        if let link = notification.link?.lowercased() {
            if let bookingID = extractTrailingID(from: link, prefix: "/bookings/") {
                openBookingDetail(bookingId: bookingID)
                return
            }
            if let disputeID = extractTrailingID(from: link, prefix: "/disputes/") {
                openDisputeCenter(bookingId: disputeID)
                return
            }
            if let disputeBookingID = extractTrailingID(from: link, prefix: "/profile/disputes/booking/") {
                openDisputeCenter(bookingId: disputeBookingID)
                return
            }
            if link.contains("/bookings") {
                openTab(.bookings)
                return
            }
            if link.contains("/profile") || link.contains("/settings") {
                openTab(.profile)
                return
            }
            if link.contains("/providers") || link.contains("/services") {
                openTab(.browse)
                return
            }
        }
        switch notification.type.uppercased() {
        case "BOOKING", "PAYMENT":
            openTab(.bookings)
        case "DISPUTE":
            openTab(.profile)
        default:
            openTab(.home)
        }
    }

    func consumeFocusedBookingID() -> Int? {
        defer { focusedBookingID = nil }
        return focusedBookingID
    }

    func consumeFocusedDisputeBookingID() -> Int? {
        defer { focusedDisputeBookingID = nil }
        return focusedDisputeBookingID
    }

    func submitReview(bookingId: Int, rating: Int, comment: String) async throws {
        if shouldUseDemoData {
            guard let booking = bookings.first(where: { $0.id == bookingId }) else {
                throw APIError.server("Demo booking not found.")
            }
            let review = ProviderReviewRecord(
                id: ((providerReviews[booking.providerId] ?? []).map(\.id).max() ?? 4000) + 1,
                bookingId: bookingId,
                customerId: customerProfile?.id ?? 9001,
                customerName: customerProfile?.fullName ?? userName,
                providerId: booking.providerId,
                rating: rating,
                qualityRating: rating,
                punctualityRating: rating,
                professionalismRating: rating,
                comment: comment.trimmingCharacters(in: .whitespacesAndNewlines),
                providerResponse: nil,
                createdAt: ServeHubDate.dateTime.string(from: Date())
            )
            providerReviews[booking.providerId, default: []].insert(review, at: 0)
            return
        }
        let _: ProviderReviewRecord = try await withAuthorizedRequest { token in
            try await self.apiClient.post(
                "bookings/\(bookingId)/review",
                body: CreateReviewRequestBody(
                    rating: rating,
                    qualityRating: rating,
                    punctualityRating: rating,
                    professionalismRating: rating,
                    comment: comment.trimmingCharacters(in: .whitespacesAndNewlines)
                ),
                token: token
            )
        }
        bookings = try await fetchBookings()
    }

    private func fetchProviders() async throws -> ([Provider], [Int: [ServiceOfferingRecord]]) {
        if shouldUseDemoData {
            if providers.isEmpty || providerOfferings.isEmpty {
                let snapshot = demoSnapshot()
                return (snapshot.providers, snapshot.providerOfferings)
            }
            return (providers, providerOfferings)
        }
        let page: PagedResponse<ServiceOfferingRecord> = try await apiClient.get(
            "catalog/services/offerings",
            queryItems: [URLQueryItem(name: "size", value: "40")]
        )
        return mapProviders(from: page.content)
    }

    private func fetchFeed(category: String?, query: String?) async throws -> [FeedPostRecord] {
        if shouldUseDemoData {
            let availableFeed = feedPosts.isEmpty ? demoSnapshot().feedPosts : feedPosts
            let normalizedCategory = category?.nilIfBlank?.lowercased()
            let normalizedQuery = query?.nilIfBlank?.lowercased()
            return availableFeed.filter { post in
                let categoryMatches = normalizedCategory == nil || post.category.lowercased().contains(normalizedCategory!)
                let queryMatches = normalizedQuery == nil
                    || post.providerName.lowercased().contains(normalizedQuery!)
                    || post.serviceName.lowercased().contains(normalizedQuery!)
                    || (post.caption?.lowercased().contains(normalizedQuery!) ?? false)
                return categoryMatches && queryMatches
            }
        }
        let queryItems = [
            URLQueryItem(name: "category", value: category?.nilIfBlank),
            URLQueryItem(name: "q", value: query?.nilIfBlank),
            URLQueryItem(name: "size", value: "18")
        ].compactMap { item -> URLQueryItem? in
            guard let value = item.value, !value.isEmpty else {
                return nil
            }
            return item
        }

        guard let session = activeSession else {
            return try await apiClient.get("social/feed", queryItems: queryItems)
        }

        do {
            return try await apiClient.get(
                "social/feed",
                queryItems: queryItems,
                token: session.accessToken
            )
        } catch APIError.unauthorized {
            let refreshed = try await refreshSession()
            return try await apiClient.get(
                "social/feed",
                queryItems: queryItems,
                token: refreshed.accessToken
            )
        }
    }

    private func mapProviders(
        from offerings: [ServiceOfferingRecord]
    ) -> ([Provider], [Int: [ServiceOfferingRecord]]) {
        let grouped = Dictionary(grouping: offerings, by: \.providerId)
        let mappedProviders = grouped.values
            .compactMap { offerings -> Provider? in
                guard let featuredOffering = offerings.sorted(by: { lhs, rhs in
                    self.featuredOfferingSort(lhs: lhs, rhs: rhs)
                }).first else {
                    return nil
                }
                return Provider(offering: featuredOffering)
            }
            .sorted { lhs, rhs in
                if lhs.rating == rhs.rating {
                    return lhs.name < rhs.name
                }
                return lhs.rating > rhs.rating
            }
        let offeringsByProvider = grouped.mapValues { offerings in
            offerings.sorted { decimalToDouble($0.price) < decimalToDouble($1.price) }
        }
        return (mappedProviders, offeringsByProvider)
    }

    private func fetchBookings() async throws -> [BookingRecord] {
        if shouldUseDemoData {
            return bookings.isEmpty ? demoSnapshot().bookings : bookings
        }
        let fetched: [BookingRecord] = try await withAuthorizedRequest { token in
            try await self.apiClient.get("bookings", token: token)
        }
        return fetched
    }

    private func fetchCustomerProfile() async throws -> CustomerProfile {
        if shouldUseDemoData {
            return customerProfile ?? demoSnapshot().customerProfile
        }
        let fetched: CustomerProfile = try await withAuthorizedRequest { token in
            try await self.apiClient.get("customers/me", token: token)
        }
        return fetched
    }

    private func fetchAddresses() async throws -> [CustomerAddress] {
        if shouldUseDemoData {
            return addresses.isEmpty ? demoSnapshot().addresses : addresses
        }
        let fetched: [CustomerAddress] = try await withAuthorizedRequest { token in
            try await self.apiClient.get("customers/me/addresses", token: token)
        }
        return fetched
    }

    private func withAuthorizedRequest<Value>(
        _ operation: @escaping (String) async throws -> Value
    ) async throws -> Value {
        guard let session = activeSession else {
            handleSessionExpiry(message: "Your session expired. Please sign in again.")
            throw APIError.unauthorized
        }

        do {
            return try await operation(session.accessToken)
        } catch APIError.unauthorized {
            do {
                let refreshed = try await refreshSession()
                return try await operation(refreshed.accessToken)
            } catch {
                handleSessionExpiry(message: "Your session expired. Please sign in again.")
                throw APIError.unauthorized
            }
        }
    }

    private func refreshSession() async throws -> AppSession {
        guard let session = activeSession else {
            throw APIError.unauthorized
        }
        let payload: AuthPayload = try await apiClient.post(
            "auth/refresh",
            body: RefreshRequestBody(refreshToken: session.refreshToken)
        )
        let refreshed = payload.session
        persistSession(refreshed)
        return refreshed
    }

    private func applyAuthenticatedSession(_ session: AppSession) {
        persistSession(session)
        hasCompletedOnboarding = true
        isAuthenticated = true
        selectedTab = AppState.defaultTab(for: session.role)
        userName = session.fullName
        globalError = nil
        requiresReauthentication = false
        reauthenticationReason = nil
    }

    private func persistSession(_ session: AppSession) {
        activeSession = session
        if let data = try? JSONEncoder().encode(session) {
            defaults.set(data, forKey: sessionKey)
        }
    }

    private func featuredOfferingSort(lhs: ServiceOfferingRecord, rhs: ServiceOfferingRecord) -> Bool {
        let lhsRating = decimalToDouble(lhs.averageRating)
        let rhsRating = decimalToDouble(rhs.averageRating)
        if lhsRating == rhsRating {
            return decimalToDouble(lhs.price) < decimalToDouble(rhs.price)
        }
        return lhsRating > rhsRating
    }

    private func decimalToDouble(_ value: Decimal?) -> Double {
        guard let value else {
            return 0
        }
        return NSDecimalNumber(decimal: value).doubleValue
    }

    private func percentage(of value: Decimal, percent: Int) -> Decimal {
        let base = NSDecimalNumber(decimal: value)
        let ratio = NSDecimalNumber(value: percent).dividing(by: NSDecimalNumber(value: 100))
        return base.multiplying(by: ratio).decimalValue
    }

    private func makeDemoBookingEvents(bookingId: Int) -> [BookingEventRecord] {
        let now = Date()
        return [
            BookingEventRecord(
                id: bookingId * 10 + 1,
                eventType: "BOOKING_CREATED",
                detail: "Booking request submitted from the iOS app.",
                occurredAt: Calendar.current.date(byAdding: .hour, value: -8, to: now) ?? now
            ),
            BookingEventRecord(
                id: bookingId * 10 + 2,
                eventType: "BOOKING_ACCEPTED",
                detail: "Provider accepted the booking request.",
                occurredAt: Calendar.current.date(byAdding: .hour, value: -6, to: now) ?? now
            ),
            BookingEventRecord(
                id: bookingId * 10 + 3,
                eventType: "REMINDER_SENT",
                detail: "Booking reminder sent to customer and provider.",
                occurredAt: Calendar.current.date(byAdding: .hour, value: -2, to: now) ?? now
            )
        ]
    }

    private func makeDemoBookingMessages(bookingId: Int) -> [ChatMessageRecord] {
        let now = Date()
        let booking = bookings.first(where: { $0.id == bookingId })
        let providerName = booking?.providerName ?? "Provider"
        let customerName = booking?.customerName ?? "Customer"
        let customerID = booking?.customerId ?? 9001

        switch currentUserRole {
        case .customer:
            return [
                ChatMessageRecord(
                    id: bookingId * 100 + 1,
                    bookingId: bookingId,
                    senderId: 8000 + bookingId,
                    senderName: providerName,
                    content: "Hi! I have your booking details and will arrive on time.",
                    sentAt: Calendar.current.date(byAdding: .hour, value: -3, to: now) ?? now,
                    clientMessageId: nil
                ),
                ChatMessageRecord(
                    id: bookingId * 100 + 2,
                    bookingId: bookingId,
                    senderId: customerID,
                    senderName: customerName,
                    content: "Great, thanks. Please ring the bell when you arrive.",
                    sentAt: Calendar.current.date(byAdding: .hour, value: -2, to: now) ?? now,
                    clientMessageId: nil
                )
            ]
        case .provider:
            return [
                ChatMessageRecord(
                    id: bookingId * 100 + 1,
                    bookingId: bookingId,
                    senderId: customerID,
                    senderName: customerName,
                    content: "Perfect, the guard has been told to expect you.",
                    sentAt: Calendar.current.date(byAdding: .hour, value: -3, to: now) ?? now,
                    clientMessageId: nil
                ),
                ChatMessageRecord(
                    id: bookingId * 100 + 2,
                    bookingId: bookingId,
                    senderId: activeSession?.userId ?? customerProfile?.id ?? (8000 + bookingId),
                    senderName: userName.ifBlank(providerName),
                    content: "Thanks, I am packing up now and will share an ETA shortly.",
                    sentAt: Calendar.current.date(byAdding: .hour, value: -2, to: now) ?? now,
                    clientMessageId: nil
                )
            ]
        case .admin, .support:
            return [
                ChatMessageRecord(
                    id: bookingId * 100 + 1,
                    bookingId: bookingId,
                    senderId: customerID,
                    senderName: customerName,
                    content: "Please keep me posted if the schedule changes.",
                    sentAt: Calendar.current.date(byAdding: .hour, value: -4, to: now) ?? now,
                    clientMessageId: nil
                ),
                ChatMessageRecord(
                    id: bookingId * 100 + 2,
                    bookingId: bookingId,
                    senderId: 8000 + bookingId,
                    senderName: providerName,
                    content: "No changes on my side. I will be there within the agreed slot.",
                    sentAt: Calendar.current.date(byAdding: .hour, value: -2, to: now) ?? now,
                    clientMessageId: nil
                )
            ]
        }
    }

    private func makeDemoNotifications() -> [NotificationRecord] {
        let now = Date()
        switch currentUserRole {
        case .customer:
            return [
                NotificationRecord(
                    id: 9901,
                    type: "BOOKING",
                    title: "Booking Confirmed",
                    message: "Your booking with Langa's Elite Cleaning has been confirmed.",
                    read: false,
                    link: "/bookings/6001",
                    createdAt: DemoSnapshot.isoString(for: now)
                ),
                NotificationRecord(
                    id: 9902,
                    type: "PAYMENT",
                    title: "Payment Authorized",
                    message: "Payment for booking #6001 is now authorized.",
                    read: false,
                    link: "/bookings/6001",
                    createdAt: DemoSnapshot.isoString(for: Calendar.current.date(byAdding: .hour, value: -2, to: now) ?? now)
                ),
                NotificationRecord(
                    id: 9903,
                    type: "DISPUTE",
                    title: "Dispute Update",
                    message: "Your dispute on booking #6003 is now in review.",
                    read: true,
                    link: "/profile/disputes",
                    createdAt: DemoSnapshot.isoString(for: Calendar.current.date(byAdding: .day, value: -1, to: now) ?? now)
                )
            ]
        case .provider:
            return [
                NotificationRecord(
                    id: 9911,
                    type: "BOOKING",
                    title: "New Booking Request",
                    message: "Booking #6002 needs a provider response in the queue.",
                    read: false,
                    link: "/bookings/6002",
                    createdAt: DemoSnapshot.isoString(for: now)
                ),
                NotificationRecord(
                    id: 9912,
                    type: "BOOKING",
                    title: "Today's Arrival Window",
                    message: "Booking #6001 is scheduled to start in five hours.",
                    read: false,
                    link: "/bookings/6001",
                    createdAt: DemoSnapshot.isoString(for: Calendar.current.date(byAdding: .hour, value: -1, to: now) ?? now)
                ),
                NotificationRecord(
                    id: 9913,
                    type: "PAYOUT",
                    title: "Payout Ready",
                    message: "Captured funds for booking #6003 are ready for reconciliation.",
                    read: true,
                    link: "/bookings/6003",
                    createdAt: DemoSnapshot.isoString(for: Calendar.current.date(byAdding: .day, value: -1, to: now) ?? now)
                )
            ]
        case .admin, .support:
            return [
                NotificationRecord(
                    id: 9921,
                    type: "DISPUTE",
                    title: "Escalation Waiting",
                    message: "Booking #6003 has an open dispute that needs triage.",
                    read: false,
                    link: "/profile/disputes",
                    createdAt: DemoSnapshot.isoString(for: now)
                ),
                NotificationRecord(
                    id: 9922,
                    type: "PAYMENT",
                    title: "Payment Review",
                    message: "Booking #6001 still has an authorized payment pending capture.",
                    read: false,
                    link: "/bookings/6001",
                    createdAt: DemoSnapshot.isoString(for: Calendar.current.date(byAdding: .hour, value: -2, to: now) ?? now)
                ),
                NotificationRecord(
                    id: 9923,
                    type: "BOOKING",
                    title: "Queue Snapshot",
                    message: "One requested booking and one in-progress job are active in the demo queue.",
                    read: true,
                    link: "/bookings/6002",
                    createdAt: DemoSnapshot.isoString(for: Calendar.current.date(byAdding: .day, value: -1, to: now) ?? now)
                )
            ]
        }
    }

    private func handleSessionExpiry(message: String) {
        activeSession = nil
        defaults.removeObject(forKey: sessionKey)
        isAuthenticated = false
        hasCompletedOnboarding = true
        requiresReauthentication = true
        reauthenticationReason = message
        globalError = message
        userName = ""
        providers = []
        bookings = []
        customerProfile = nil
        addresses = []
        feedPosts = []
        providerOfferings = [:]
        providerReviews = [:]
        providerAvailability = [:]
        bookingPayments = [:]
        bookingDisputes = [:]
        bookingEvents = [:]
        bookingMessages = [:]
        notifications = []
    }

    private static func defaultTab(for role: UserRole) -> Tab {
        switch role {
        case .customer:
            return .home
        case .provider, .admin, .support:
            return .bookings
        }
    }

    private func extractTrailingID(from value: String, prefix: String) -> Int? {
        guard value.hasPrefix(prefix) else {
            return nil
        }
        let remainder = value.dropFirst(prefix.count)
        let numberToken = remainder.split(separator: "/").first ?? ""
        return Int(numberToken)
    }

    private func updateBookingStatusAction(
        bookingId: Int,
        pathSuffix: String
    ) async throws {
        if shouldUseDemoData {
            guard let index = bookings.firstIndex(where: { $0.id == bookingId }) else {
                throw APIError.server("Booking not found.")
            }
            let current = bookings[index]
            let nextStatus: BookingStatusValue = switch pathSuffix {
            case "accept": .accepted
            case "decline": .declined
            case "start": .inProgress
            case "complete": .completed
            default: current.status
            }
            bookings[index] = BookingRecord(
                id: current.id,
                status: nextStatus,
                customerId: current.customerId,
                customerName: current.customerName,
                providerId: current.providerId,
                providerName: current.providerName,
                serviceOfferingId: current.serviceOfferingId,
                serviceName: current.serviceName,
                estimatedDurationMinutes: current.estimatedDurationMinutes,
                scheduledFor: current.scheduledFor,
                address: current.address,
                notes: current.notes,
                quotedPrice: current.quotedPrice,
                cancelledReason: current.cancelledReason,
                createdAt: current.createdAt
            )
            return
        }

        let updated: BookingRecord = try await withAuthorizedRequest { token in
            try await self.apiClient.post(
                "bookings/\(bookingId)/\(pathSuffix)",
                body: EmptyRequestBody(),
                token: token
            )
        }
        if let index = bookings.firstIndex(where: { $0.id == bookingId }) {
            bookings[index] = updated
        } else {
            bookings.insert(updated, at: 0)
        }
    }

    private func updateBookingStatusAction<Body: Encodable>(
        bookingId: Int,
        pathSuffix: String,
        payload: Body
    ) async throws {
        if shouldUseDemoData {
            guard let index = bookings.firstIndex(where: { $0.id == bookingId }) else {
                throw APIError.server("Booking not found.")
            }
            let current = bookings[index]
            let nextStatus: BookingStatusValue = switch pathSuffix {
            case "accept": .accepted
            case "decline": .declined
            case "start": .inProgress
            case "complete": .completed
            default: current.status
            }
            bookings[index] = BookingRecord(
                id: current.id,
                status: nextStatus,
                customerId: current.customerId,
                customerName: current.customerName,
                providerId: current.providerId,
                providerName: current.providerName,
                serviceOfferingId: current.serviceOfferingId,
                serviceName: current.serviceName,
                estimatedDurationMinutes: current.estimatedDurationMinutes,
                scheduledFor: current.scheduledFor,
                address: current.address,
                notes: current.notes,
                quotedPrice: current.quotedPrice,
                cancelledReason: current.cancelledReason,
                createdAt: current.createdAt
            )
            return
        }

        let updated: BookingRecord = try await withAuthorizedRequest { token in
            return try await self.apiClient.post(
                "bookings/\(bookingId)/\(pathSuffix)",
                body: payload,
                token: token
            )
        }
        if let index = bookings.firstIndex(where: { $0.id == bookingId }) {
            bookings[index] = updated
        } else {
            bookings.insert(updated, at: 0)
        }
    }

    private func resolvedOfferingID(for booking: BookingRecord) -> Int {
        if (providerOfferings[booking.providerId] ?? []).contains(where: { $0.id == booking.serviceOfferingId }) {
            return booking.serviceOfferingId
        }
        if let first = providerOfferings[booking.providerId]?.first {
            return first.id
        }
        return booking.serviceOfferingId
    }

    private func nextBookableDate(from original: Date) -> Date {
        let now = Date()
        var candidate = original
        while candidate <= now {
            candidate = Calendar.current.date(byAdding: .day, value: 7, to: candidate) ?? now.addingTimeInterval(3600)
        }
        return candidate
    }

    private func seedDemoExperience() {
        let snapshot = demoSnapshot()
        hasCompletedOnboarding = true
        isAuthenticated = true
        hasLoadedInitialData = true
        globalError = nil
        selectedTab = AppState.defaultTab(for: demoRole)
        userName = snapshot.customerProfile.fullName
        customerProfile = snapshot.customerProfile
        addresses = snapshot.addresses
        providers = snapshot.providers
        bookings = snapshot.bookings
        feedPosts = snapshot.feedPosts
        providerOfferings = snapshot.providerOfferings
        providerReviews = snapshot.providerReviews
        providerAvailability = snapshot.providerAvailability
        bookingPayments = snapshot.bookingPayments
        bookingDisputes = snapshot.bookingDisputes
        bookingEvents = [:]
        bookingMessages = [:]
        notifications = makeDemoNotifications()
        focusedBookingID = nil
        focusedDisputeBookingID = nil
        requiresReauthentication = false
        reauthenticationReason = nil

        if savedProviderIDs.isEmpty {
            savedProviderIDs = [1, 6]
            defaults.set(Array(savedProviderIDs).sorted(), forKey: savedProvidersKey)
        }
    }

    private func loadDemoProviderDetail(providerId: Int, durationMinutes: Int) {
        let snapshot = demoSnapshot(durationMinutesOverride: durationMinutes)
        providerOfferings[providerId] = snapshot.providerOfferings[providerId] ?? []
        providerReviews[providerId] = snapshot.providerReviews[providerId] ?? []
        providerAvailability[providerId] = snapshot.providerAvailability[providerId] ?? []
        globalError = nil
    }

    private func toggleDemoFeedLike(offeringId: Int) {
        guard let index = feedPosts.firstIndex(where: { $0.id == offeringId }) else {
            return
        }

        let current = feedPosts[index]
        let nextLikedState = !current.likedByViewer
        feedPosts[index] = FeedPostRecord(
            id: current.id,
            providerId: current.providerId,
            providerName: current.providerName,
            providerAvatarUrl: current.providerAvatarUrl,
            category: current.category,
            serviceName: current.serviceName,
            caption: current.caption,
            city: current.city,
            verified: current.verified,
            rating: current.rating,
            reviewCount: current.reviewCount,
            likes: max(0, current.likes + (nextLikedState ? 1 : -1)),
            comments: current.comments,
            reposts: current.reposts,
            likedByViewer: nextLikedState,
            repostedByViewer: current.repostedByViewer,
            commentPreview: current.commentPreview
        )
    }

    private func demoSnapshot(durationMinutesOverride: Int? = nil) -> DemoSnapshot {
        DemoSnapshot.make(
            savedProviderIDs: savedProviderIDs,
            durationMinutesOverride: durationMinutesOverride,
            role: demoRole
        )
    }

    nonisolated private static func defaultDemoMode() -> Bool {
        if let configured = Bundle.main.object(forInfoDictionaryKey: "ServeHubDemoMode") as? Bool {
            return configured
        }
        return true
    }

    private static func defaultDemoRole(defaults: UserDefaults) -> UserRole {
        guard let stored = defaults.string(forKey: "servehub.demoRole"),
              let role = UserRole(rawValue: stored) else {
            return .customer
        }
        return role
    }

    private static func demoIdentity(for role: UserRole) -> DemoIdentity {
        DemoIdentity.make(role: role)
    }
}

private extension String {
    var nilIfBlank: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

private struct DemoSnapshot {
    let customerProfile: CustomerProfile
    let addresses: [CustomerAddress]
    let providers: [Provider]
    let bookings: [BookingRecord]
    let feedPosts: [FeedPostRecord]
    let providerOfferings: [Int: [ServiceOfferingRecord]]
    let providerReviews: [Int: [ProviderReviewRecord]]
    let providerAvailability: [Int: [BookableDayRecord]]
    let bookingPayments: [Int: PaymentRecord]
    let bookingDisputes: [Int: DisputeRecord]

    static func make(
        savedProviderIDs: Set<Int>,
        durationMinutesOverride: Int? = nil,
        role: UserRole
    ) -> DemoSnapshot {
        let identity = DemoIdentity.make(role: role)
        let bookingCustomerIdentity = DemoIdentity.make(role: .customer)
        let profile = identity.profile
        let addresses = identity.addresses

        let demoProviders = SHData.providers.enumerated().map { index, provider in
            Provider(
                id: provider.id,
                name: provider.name,
                type: provider.type,
                rating: provider.rating,
                reviews: provider.reviews,
                price: provider.price,
                imageURL: provider.imageURL,
                city: index.isMultiple(of: 2) ? "Johannesburg" : "Sandton",
                bio: provider.bio.ifBlank("Reliable \(provider.type.lowercased()) services with same-day availability across Gauteng."),
                serviceRadiusKm: provider.serviceRadiusKm ?? 18,
                serviceOfferingId: 1000 + provider.id * 10 + 1,
                estimatedDurationMinutes: provider.estimatedDurationMinutes ?? 60,
                latitude: provider.latitude ?? (-26.18 - Double(index) * 0.008),
                longitude: provider.longitude ?? (28.02 + Double(index) * 0.007)
            )
        }

        let offeringsByProvider = Dictionary(uniqueKeysWithValues: demoProviders.map { provider in
            let basePrice = Self.priceDecimal(from: provider.price)
            let primaryDuration = durationMinutesOverride ?? provider.estimatedDurationMinutes ?? 60
            let primary = ServiceOfferingRecord(
                id: 1000 + provider.id * 10 + 1,
                providerId: provider.id,
                providerName: provider.name,
                providerCity: provider.city,
                providerBio: provider.bio,
                verificationStatus: "VERIFIED",
                averageRating: NSDecimalNumber(value: provider.rating).decimalValue,
                reviewCount: provider.reviews,
                serviceRadiusKm: provider.serviceRadiusKm,
                latitude: provider.latitude,
                longitude: provider.longitude,
                category: provider.type,
                serviceName: provider.type == "Beauty" ? "Mobile Beauty Session" : "\(provider.type) Home Visit",
                pricingType: "FIXED",
                price: basePrice,
                estimatedDurationMinutes: primaryDuration
            )
            let premium = ServiceOfferingRecord(
                id: 1000 + provider.id * 10 + 2,
                providerId: provider.id,
                providerName: provider.name,
                providerCity: provider.city,
                providerBio: provider.bio,
                verificationStatus: "VERIFIED",
                averageRating: NSDecimalNumber(value: provider.rating).decimalValue,
                reviewCount: provider.reviews,
                serviceRadiusKm: provider.serviceRadiusKm,
                latitude: provider.latitude,
                longitude: provider.longitude,
                category: provider.type,
                serviceName: provider.type == "Beauty" ? "Premium Glow Package" : "Premium \(provider.type) Package",
                pricingType: "FIXED",
                price: basePrice + 180,
                estimatedDurationMinutes: max(primaryDuration + 30, 90)
            )
            return (provider.id, [primary, premium])
        })

        let reviewsByProvider = Dictionary(uniqueKeysWithValues: demoProviders.map { provider in
            let now = Date()
            let reviews = [
                ProviderReviewRecord(
                    id: 3000 + provider.id * 10 + 1,
                    bookingId: 4000 + provider.id * 10 + 1,
                    customerId: 9001,
                    customerName: "Thandi Nkosi",
                    providerId: provider.id,
                    rating: max(4, Int(provider.rating.rounded())),
                    qualityRating: 5,
                    punctualityRating: 4,
                    professionalismRating: 5,
                    comment: "Smooth experience, clear communication, and the finish looked great.",
                    providerResponse: provider.id.isMultiple(of: 2) ? "Thank you for booking with us." : nil,
                    createdAt: Self.isoString(for: Calendar.current.date(byAdding: .day, value: -(provider.id + 1), to: now) ?? now)
                ),
                ProviderReviewRecord(
                    id: 3000 + provider.id * 10 + 2,
                    bookingId: 4000 + provider.id * 10 + 2,
                    customerId: 9010 + provider.id,
                    customerName: "ServeHub Customer \(provider.id)",
                    providerId: provider.id,
                    rating: 5,
                    qualityRating: 5,
                    punctualityRating: 5,
                    professionalismRating: 5,
                    comment: "Arrived on time and handled everything professionally.",
                    providerResponse: nil,
                    createdAt: Self.isoString(for: Calendar.current.date(byAdding: .day, value: -(provider.id + 4), to: now) ?? now)
                )
            ]
            return (provider.id, reviews)
        })

        let availabilityByProvider = Dictionary(uniqueKeysWithValues: demoProviders.map { provider in
            let primaryDuration = durationMinutesOverride ?? provider.estimatedDurationMinutes ?? 60
            return (provider.id, Self.makeAvailability(providerId: provider.id, durationMinutes: primaryDuration))
        })

        let now = Date()
        let feedPosts = demoProviders.compactMap { provider -> FeedPostRecord? in
            guard let featuredOffering = offeringsByProvider[provider.id]?.first else {
                return nil
            }
            return FeedPostRecord(
                id: featuredOffering.id,
                providerId: provider.id,
                providerName: provider.name,
                providerAvatarUrl: provider.imageURL,
                category: provider.type,
                serviceName: featuredOffering.serviceName,
                caption: "Book \(provider.name) for fast, polished \(provider.type.lowercased()) support in \(provider.city).",
                city: provider.city,
                verified: true,
                rating: NSDecimalNumber(value: provider.rating).decimalValue,
                reviewCount: provider.reviews,
                likes: 160 + provider.id * 37,
                comments: 12 + provider.id * 4,
                reposts: 4 + provider.id * 2,
                likedByViewer: savedProviderIDs.contains(provider.id),
                repostedByViewer: false,
                commentPreview: [
                    FeedCommentRecord(
                        id: 5000 + provider.id,
                        offeringId: featuredOffering.id,
                        authorId: 9200 + provider.id,
                        authorName: "Demo Fan \(provider.id)",
                        content: "This is exactly the kind of provider I’d book again.",
                        createdAt: Calendar.current.date(byAdding: .hour, value: -(provider.id * 3), to: now) ?? now
                    )
                ]
            )
        }

        let bookings = Self.makeBookings(
            profile: bookingCustomerIdentity.profile,
            providers: demoProviders,
            offeringsByProvider: offeringsByProvider,
            defaultAddress: bookingCustomerIdentity.addresses.first?.value ?? "Johannesburg"
        )
        let bookingPayments = Self.makePayments(bookings: bookings)
        let bookingDisputes = Self.makeDisputes(bookings: bookings, customer: bookingCustomerIdentity.profile)

        return DemoSnapshot(
            customerProfile: profile,
            addresses: addresses,
            providers: demoProviders,
            bookings: bookings,
            feedPosts: feedPosts,
            providerOfferings: offeringsByProvider,
            providerReviews: reviewsByProvider,
            providerAvailability: availabilityByProvider,
            bookingPayments: bookingPayments,
            bookingDisputes: bookingDisputes
        )
    }

    private static func makeBookings(
        profile: CustomerProfile,
        providers: [Provider],
        offeringsByProvider: [Int: [ServiceOfferingRecord]],
        defaultAddress: String
    ) -> [BookingRecord] {
        let now = Date()
        let upcomingProvider = providers[0]
        let requestedProvider = providers[2]
        let pastProvider = providers[5]
        let upcomingOffering = offeringsByProvider[upcomingProvider.id]?.first
        let requestedOffering = offeringsByProvider[requestedProvider.id]?.first
        let pastOffering = offeringsByProvider[pastProvider.id]?.first

        return [
            BookingRecord(
                id: 6001,
                status: .accepted,
                customerId: profile.id,
                customerName: profile.fullName,
                providerId: upcomingProvider.id,
                providerName: upcomingProvider.name,
                serviceOfferingId: upcomingOffering?.id ?? 1011,
                serviceName: upcomingOffering?.serviceName ?? "\(upcomingProvider.type) Home Visit",
                estimatedDurationMinutes: upcomingOffering?.estimatedDurationMinutes ?? 60,
                scheduledFor: Calendar.current.date(byAdding: .hour, value: 5, to: now) ?? now,
                address: defaultAddress,
                notes: "Please ring the intercom on arrival.",
                quotedPrice: upcomingOffering?.price ?? 490,
                cancelledReason: nil,
                createdAt: isoString(for: Calendar.current.date(byAdding: .day, value: -1, to: now) ?? now)
            ),
            BookingRecord(
                id: 6002,
                status: .requested,
                customerId: profile.id,
                customerName: profile.fullName,
                providerId: requestedProvider.id,
                providerName: requestedProvider.name,
                serviceOfferingId: requestedOffering?.id ?? 1031,
                serviceName: requestedOffering?.serviceName ?? "\(requestedProvider.type) Home Visit",
                estimatedDurationMinutes: requestedOffering?.estimatedDurationMinutes ?? 90,
                scheduledFor: Calendar.current.date(byAdding: .day, value: 1, to: now) ?? now,
                address: "33 Rivonia Road, Sandton, Johannesburg",
                notes: "Please call when you’re downstairs.",
                quotedPrice: requestedOffering?.price ?? 750,
                cancelledReason: nil,
                createdAt: isoString(for: now)
            ),
            BookingRecord(
                id: 6003,
                status: .completed,
                customerId: profile.id,
                customerName: profile.fullName,
                providerId: pastProvider.id,
                providerName: pastProvider.name,
                serviceOfferingId: pastOffering?.id ?? 1061,
                serviceName: pastOffering?.serviceName ?? "\(pastProvider.type) Home Visit",
                estimatedDurationMinutes: pastOffering?.estimatedDurationMinutes ?? 60,
                scheduledFor: Calendar.current.date(byAdding: .day, value: -4, to: now) ?? now,
                address: defaultAddress,
                notes: nil,
                quotedPrice: pastOffering?.price ?? 400,
                cancelledReason: nil,
                createdAt: isoString(for: Calendar.current.date(byAdding: .day, value: -5, to: now) ?? now)
            )
        ]
    }

    private static func makeAvailability(providerId: Int, durationMinutes: Int) -> [BookableDayRecord] {
        let calendar = Calendar(identifier: .gregorian)
        let timezone = TimeZone(identifier: "Africa/Johannesburg") ?? .current
        let now = Date()

        return (1...5).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: now) else {
                return nil
            }

            let slots = [9, 11, 14].compactMap { hour -> BookableSlotRecord? in
                var components = calendar.dateComponents(in: timezone, from: date)
                components.hour = hour
                components.minute = 0
                components.second = 0
                guard let start = calendar.date(from: components),
                      let end = calendar.date(byAdding: .minute, value: durationMinutes, to: start) else {
                    return nil
                }
                return BookableSlotRecord(
                    startsAt: start,
                    endsAt: end,
                    label: DateFormatter.localizedString(from: start, dateStyle: .none, timeStyle: .short)
                )
            }

            return BookableDayRecord(
                rawDate: Self.dayFormatter.string(from: date),
                dayOfWeek: calendar.component(.weekday, from: date) - 1,
                dayName: Self.weekdayFormatter.string(from: date),
                enabled: true,
                startTime: "09:00",
                endTime: "17:00",
                slots: slots
            )
        }
    }

    private static func makePayments(bookings: [BookingRecord]) -> [Int: PaymentRecord] {
        Dictionary(uniqueKeysWithValues: bookings.map { booking in
            let status: PaymentStatusRecord = switch booking.status {
            case .accepted:
                .authorized
            case .requested:
                .initiated
            case .completed, .reviewable:
                .captured
            case .declined, .expired, .cancelled:
                .failed
            case .inProgress:
                .captured
            }
            let commission = percentage(of: booking.quotedPrice, percent: 12)
            let providerNet = booking.quotedPrice - commission
            return (
                booking.id,
                PaymentRecord(
                    id: 80_000 + booking.id,
                    bookingId: booking.id,
                    status: status,
                    grossAmount: booking.quotedPrice,
                    commissionAmount: commission,
                    providerNetAmount: providerNet,
                    reference: "demo_pay_\(booking.id)",
                    updatedAt: booking.scheduledFor.addingTimeInterval(-7200)
                )
            )
        })
    }

    private static func makeDisputes(bookings: [BookingRecord], customer: CustomerProfile) -> [Int: DisputeRecord] {
        guard let completedBooking = bookings.first(where: { $0.status == .completed || $0.status == .reviewable }) else {
            return [:]
        }
        let openedAt = Calendar.current.date(byAdding: .hour, value: -20, to: Date()) ?? Date()
        let updatedAt = Calendar.current.date(byAdding: .hour, value: -3, to: Date()) ?? Date()
        return [
            completedBooking.id: DisputeRecord(
                id: 70_000 + completedBooking.id,
                bookingId: completedBooking.id,
                openedById: customer.id,
                openedByName: customer.fullName,
                reason: "The job was completed, but one area still needs attention.",
                status: .inReview,
                resolutionType: nil,
                resolutionNotes: nil,
                resolvedByName: nil,
                createdAt: isoString(for: openedAt),
                updatedAt: isoString(for: updatedAt)
            )
        ]
    }

    private static func percentage(of value: Decimal, percent: Int) -> Decimal {
        let base = NSDecimalNumber(decimal: value)
        let ratio = NSDecimalNumber(value: percent).dividing(by: NSDecimalNumber(value: 100))
        return base.multiplying(by: ratio).decimalValue
    }

    private static func priceDecimal(from string: String) -> Decimal {
        let digits = string.replacingOccurrences(of: "R", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        return Decimal(string: digits) ?? 500
    }

    fileprivate static func isoString(for date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter.string(from: date)
    }

    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "Africa/Johannesburg")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static let weekdayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_ZA")
        formatter.timeZone = TimeZone(identifier: "Africa/Johannesburg")
        formatter.dateFormat = "EEEE"
        return formatter
    }()
}

private struct DemoIdentity {
    let profile: CustomerProfile
    let addresses: [CustomerAddress]

    static func make(role: UserRole) -> DemoIdentity {
        switch role {
        case .customer:
            return DemoIdentity(
                profile: CustomerProfile(
                    id: 9001,
                    fullName: "Thandi Nkosi",
                    email: "thandi@demo.servehub",
                    phoneNumber: "+27 81 234 5678",
                    avatarUrl: nil
                ),
                addresses: [
                    CustomerAddress(
                        id: 2101,
                        label: "Home",
                        value: "14 Oxford Road, Rosebank, Johannesburg",
                        note: "Ask security for visitor parking.",
                        defaultAddress: true
                    ),
                    CustomerAddress(
                        id: 2102,
                        label: "Office",
                        value: "33 Rivonia Road, Sandton, Johannesburg",
                        note: nil,
                        defaultAddress: false
                    )
                ]
            )
        case .provider:
            return DemoIdentity(
                profile: CustomerProfile(
                    id: 9101,
                    fullName: "Kabelo Dlamini",
                    email: "kabelo@demo.servehub",
                    phoneNumber: "+27 82 456 1122",
                    avatarUrl: nil
                ),
                addresses: [
                    CustomerAddress(
                        id: 2201,
                        label: "Service Base",
                        value: "18 Corlett Drive, Illovo, Johannesburg",
                        note: "Daily dispatch point for mobile jobs.",
                        defaultAddress: true
                    ),
                    CustomerAddress(
                        id: 2202,
                        label: "Supplies",
                        value: "85 Katherine Street, Sandton, Johannesburg",
                        note: "Pickup point for equipment top-ups.",
                        defaultAddress: false
                    )
                ]
            )
        case .admin:
            return DemoIdentity(
                profile: CustomerProfile(
                    id: 9201,
                    fullName: "Naledi Mokoena",
                    email: "naledi@demo.servehub",
                    phoneNumber: "+27 83 567 7788",
                    avatarUrl: nil
                ),
                addresses: [
                    CustomerAddress(
                        id: 2301,
                        label: "HQ",
                        value: "90 Grayston Drive, Sandton, Johannesburg",
                        note: "Operations floor",
                        defaultAddress: true
                    ),
                    CustomerAddress(
                        id: 2302,
                        label: "Escalations Desk",
                        value: "7 Sturdee Avenue, Rosebank, Johannesburg",
                        note: nil,
                        defaultAddress: false
                    )
                ]
            )
        case .support:
            return DemoIdentity(
                profile: CustomerProfile(
                    id: 9301,
                    fullName: "Aisha Patel",
                    email: "aisha@demo.servehub",
                    phoneNumber: "+27 84 678 8899",
                    avatarUrl: nil
                ),
                addresses: [
                    CustomerAddress(
                        id: 2401,
                        label: "Support Hub",
                        value: "12 Bompas Road, Dunkeld, Johannesburg",
                        note: "Customer communications desk.",
                        defaultAddress: true
                    ),
                    CustomerAddress(
                        id: 2402,
                        label: "After-hours Desk",
                        value: "44 West Street, Sandton, Johannesburg",
                        note: "Escalations after 18:00.",
                        defaultAddress: false
                    )
                ]
            )
        }
    }
}
