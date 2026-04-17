import SwiftUI

struct ProviderProfile {
    let description: String
    let quoteRange: String
    let responseTime: String
    let hours: String
    let experience: String
    let completedJobs: Int
    let reviews: [ReviewItem]
    let bgImageURL: String
}

enum SHProfiles {
    static func profile(for provider: Provider) -> ProviderProfile {
        ProviderProfile(
            description: provider.bio.ifBlank("Trusted professional services available across \(provider.city)."),
            quoteRange: provider.price,
            responseTime: "~1 hr",
            hours: "Daily availability varies",
            experience: "Verified provider",
            completedJobs: max(provider.reviews * 3, 12),
            reviews: [],
            bgImageURL: provider.imageURL
        )
    }
}

struct BusinessProfileView: View {
    let provider: Provider

    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var activeTab: ProfileTab = .info
    @State private var selectedOfferingId: Int?
    @State private var selectedDayKey: String?
    @State private var selectedSlotID: String?
    @State private var bookingAddress = ""
    @State private var bookingNotes = ""
    @State private var bookedMessage: String?
    @State private var bookingError: String?
    @State private var isBooking = false

    enum ProfileTab: String, CaseIterable {
        case info = "Info"
        case reviews = "Reviews"
        case book = "Book"
    }

    private var profile: ProviderProfile {
        SHProfiles.profile(for: provider)
    }

    private var offerings: [ServiceOfferingRecord] {
        appState.providerOfferings[provider.id] ?? []
    }

    private var selectedOffering: ServiceOfferingRecord? {
        if let selectedOfferingId {
            return offerings.first(where: { $0.id == selectedOfferingId })
        }
        return offerings.first
    }

    private var availableDays: [BookableDayRecord] {
        (appState.providerAvailability[provider.id] ?? [])
            .filter { $0.enabled && !$0.slots.isEmpty }
    }

    private var selectedDay: BookableDayRecord? {
        if let selectedDayKey {
            return availableDays.first(where: { $0.id == selectedDayKey })
        }
        return availableDays.first
    }

    private var currentSlots: [BookableSlotRecord] {
        selectedDay?.slots ?? []
    }

    private var selectedSlot: BookableSlotRecord? {
        if let selectedSlotID {
            return currentSlots.first(where: { $0.id == selectedSlotID })
        }
        return currentSlots.first
    }

    private var liveReviews: [ReviewItem] {
        let remote = appState.providerReviews[provider.id]?.map(ReviewItem.init(review:)) ?? []
        return remote.isEmpty ? profile.reviews : remote
    }

    var body: some View {
        ZStack {
            AsyncImageView(url: profile.bgImageURL)
                .ignoresSafeArea()
                .overlay(Color.black.opacity(0.58))
                .overlay(
                    RadialGradient(
                        colors: [.clear, .black.opacity(0.50)],
                        center: UnitPoint(x: 0.65, y: 0.25),
                        startRadius: 0,
                        endRadius: 500
                    )
                )

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 0) {
                    topBar
                        .padding(.top, 8)

                    identitySection
                        .padding(.top, 8)

                    statsRow
                        .padding(.top, 20)
                        .padding(.horizontal, 20)

                    tabBar
                        .padding(.top, 20)
                        .padding(.horizontal, 20)

                    tabContent
                        .padding(.top, 20)
                        .padding(.horizontal, 20)

                    Spacer().frame(height: 120)
                }
            }
        }
        .navigationBarHidden(true)
        .task {
            if bookingAddress.isEmpty {
                bookingAddress = appState.defaultAddressValue
            }
            await appState.loadProviderDetail(providerId: provider.id)
            selectedOfferingId = selectedOffering?.id ?? offerings.first?.id
            selectedDayKey = selectedDay?.id ?? availableDays.first?.id
            selectedSlotID = selectedSlot?.id ?? currentSlots.first?.id
        }
        .onChange(of: selectedDayKey) { _, _ in
            selectedSlotID = currentSlots.first?.id
        }
        .onChange(of: selectedOfferingId) { _, newValue in
            guard let newValue, let offering = offerings.first(where: { $0.id == newValue }) else {
                return
            }
            Task { @MainActor in
                await appState.loadProviderDetail(
                    providerId: provider.id,
                    durationMinutes: offering.estimatedDurationMinutes
                )
                selectedDayKey = availableDays.first?.id
                selectedSlotID = currentSlots.first?.id
            }
        }
    }

    private var topBar: some View {
        HStack {
            glassButton(icon: "chevron.left") { dismiss() }

            Spacer()

            HStack(spacing: 8) {
                glassButton(icon: appState.savedProviderIDs.contains(provider.id) ? "heart.fill" : "heart") {
                    appState.toggleSaved(provider.id)
                }
                glassButton(icon: "square.and.arrow.up") {}
            }
        }
        .padding(.horizontal, 20)
    }

    private func glassButton(icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundColor(.white)
                .frame(width: 42, height: 42)
                .background(.ultraThinMaterial)
                .clipShape(Circle())
                .overlay(Circle().stroke(Color.white.opacity(0.20), lineWidth: 1))
        }
    }

    private var identitySection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(provider.type)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.white.opacity(0.85))
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(.ultraThinMaterial)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.22), lineWidth: 1))

            Text(provider.name)
                .font(.system(size: 36, weight: .black))
                .foregroundColor(.white)
                .tracking(-1)
                .shadow(color: .black.opacity(0.5), radius: 10, y: 4)

            HStack(spacing: 4) {
                HStack(spacing: 1) {
                    ForEach(1 ... 5, id: \.self) { index in
                        Image(systemName: "star.fill")
                            .font(.system(size: 13))
                            .foregroundColor(index <= Int(provider.rating.rounded()) ? .shStar : .white.opacity(0.25))
                    }
                }
                Text(String(format: "%.1f", provider.rating))
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                Text("(\(provider.reviews) reviews)")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.55))
            }

            Text(provider.city)
                .font(.system(size: 13))
                .foregroundColor(.white.opacity(0.6))
        }
        .padding(.horizontal, 20)
    }

    private var statsRow: some View {
        HStack(spacing: 8) {
            statPill(icon: "link", value: selectedOffering?.formattedPrice ?? provider.price, label: "From")
            statPill(icon: "clock", value: selectedOffering?.formattedDuration ?? "Flexible", label: "Duration")
            statPill(icon: "mappin.circle", value: provider.serviceRadiusKm.map { "\($0) km" } ?? "Near you", label: "Radius")
        }
    }

    private func statPill(icon: String, value: String, label: String) -> some View {
        VStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundColor(.white.opacity(0.45))
            Text(value)
                .font(.system(size: 12, weight: .heavy))
                .foregroundColor(.white)
            Text(label)
                .font(.system(size: 9, weight: .medium))
                .foregroundColor(.white.opacity(0.42))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.white.opacity(0.20), lineWidth: 1))
    }

    private var tabBar: some View {
        HStack(spacing: 6) {
            ForEach(ProfileTab.allCases, id: \.self) { tab in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        activeTab = tab
                    }
                } label: {
                    Text(tab.rawValue)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(activeTab == tab ? .shText : .white.opacity(0.62))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(activeTab == tab ? Color.white.opacity(0.92) : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(Color.black.opacity(0.32))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    @ViewBuilder
    private var tabContent: some View {
        switch activeTab {
        case .info:
            infoContent
        case .reviews:
            reviewsContent
        case .book:
            bookContent
        }
    }

    private var infoContent: some View {
        VStack(spacing: 16) {
            glassCard {
                VStack(alignment: .leading, spacing: 10) {
                    sectionLabel("About")
                    Text(provider.bio.ifBlank("This provider is ready to accept bookings through the live ServeHub backend."))
                        .font(.system(size: 14))
                        .foregroundColor(.white.opacity(0.85))
                        .lineSpacing(6)
                }
            }

            glassCard {
                VStack(spacing: 0) {
                    sectionLabel("Details")
                    detailRow(label: "City", value: provider.city)
                    glassDivider
                    detailRow(label: "Service radius", value: provider.serviceRadiusKm.map { "\($0) km" } ?? "Flexible")
                    glassDivider
                    detailRow(label: "Verification", value: "Active", highlight: true)
                    if let selectedOffering {
                        glassDivider
                        detailRow(label: "Selected service", value: selectedOffering.serviceName)
                    }
                }
            }

            if !offerings.isEmpty {
                glassCard {
                    VStack(alignment: .leading, spacing: 12) {
                        sectionLabel("Services")
                        ForEach(offerings) { offering in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(offering.serviceName)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.white)
                                Text("\(offering.category) · \(offering.formattedDuration)")
                                    .font(.system(size: 12))
                                    .foregroundColor(.white.opacity(0.55))
                                Text(offering.formattedPrice)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(.shGreenBright)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(Color.white.opacity(0.06))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                    }
                }
            }
        }
    }

    private var reviewsContent: some View {
        VStack(spacing: 16) {
            glassCard {
                HStack(spacing: 20) {
                    VStack(spacing: 4) {
                        Text(String(format: "%.1f", provider.rating))
                            .font(.system(size: 52, weight: .black))
                            .foregroundColor(.white)
                            .tracking(-2)
                        HStack(spacing: 1) {
                            ForEach(1 ... 5, id: \.self) { _ in
                                Image(systemName: "star.fill")
                                    .font(.system(size: 11))
                                    .foregroundColor(.shStar)
                            }
                        }
                        Text("\(provider.reviews) reviews")
                            .font(.system(size: 10))
                            .foregroundColor(.white.opacity(0.42))
                    }

                    Spacer()
                }
                .padding(4)
            }

            if liveReviews.isEmpty {
                glassCard {
                    Text("Reviews will appear here as customers complete services and leave feedback.")
                        .font(.system(size: 13))
                        .foregroundColor(.white.opacity(0.7))
                        .lineSpacing(4)
                }
            } else {
                ForEach(liveReviews) { review in
                    glassCard {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 12) {
                                Circle()
                                    .fill(review.color)
                                    .frame(width: 40, height: 40)
                                    .overlay(
                                        Text(review.initials)
                                            .font(.system(size: 11, weight: .heavy))
                                            .foregroundColor(.white)
                                    )

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(review.name)
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundColor(.white)
                                    HStack(spacing: 4) {
                                        HStack(spacing: 1) {
                                            ForEach(1 ... 5, id: \.self) { index in
                                                Image(systemName: "star.fill")
                                                    .font(.system(size: 10))
                                                    .foregroundColor(index <= review.rating ? .shStar : .white.opacity(0.18))
                                            }
                                        }
                                        Text(review.date)
                                            .font(.system(size: 10))
                                            .foregroundColor(.white.opacity(0.38))
                                    }
                                }
                            }

                            Text(review.text)
                                .font(.system(size: 13))
                                .foregroundColor(.white.opacity(0.80))
                                .lineSpacing(4)
                        }
                    }
                }
            }
        }
    }

    private var bookContent: some View {
        VStack(spacing: 16) {
            if let bookedMessage {
                glassCard {
                    VStack(spacing: 16) {
                        Circle()
                            .fill(Color.shGreen)
                            .frame(width: 80, height: 80)
                            .overlay(
                                Image(systemName: "checkmark")
                                    .font(.system(size: 36, weight: .bold))
                                    .foregroundColor(.white)
                            )

                        Text("Booking Requested")
                            .font(.system(size: 24, weight: .black))
                            .foregroundColor(.white)

                        Text(bookedMessage)
                            .font(.system(size: 14))
                            .foregroundColor(.white.opacity(0.65))
                            .multilineTextAlignment(.center)
                            .lineSpacing(4)
                    }
                    .padding(.vertical, 32)
                }
            } else {
                glassCard {
                    VStack(alignment: .leading, spacing: 12) {
                        sectionLabel("Choose Service")
                        if offerings.isEmpty {
                            Text("Loading services from the backend...")
                                .font(.system(size: 13))
                                .foregroundColor(.white.opacity(0.7))
                        } else {
                            ForEach(offerings) { offering in
                                Button {
                                    selectedOfferingId = offering.id
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(offering.serviceName)
                                                .font(.system(size: 14, weight: .bold))
                                                .foregroundColor(.white)
                                            Text(offering.formattedPrice)
                                                .font(.system(size: 12))
                                                .foregroundColor(.shGreenBright)
                                        }
                                        Spacer()
                                        Image(systemName: selectedOfferingId == offering.id ? "checkmark.circle.fill" : "circle")
                                            .foregroundColor(selectedOfferingId == offering.id ? .shGreenBright : .white.opacity(0.3))
                                    }
                                    .padding(12)
                                    .background(Color.white.opacity(0.06))
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                glassCard {
                    VStack(alignment: .leading, spacing: 12) {
                        sectionLabel("Choose Day")
                        if availableDays.isEmpty {
                            Text("No bookable slots are currently available for this provider.")
                                .font(.system(size: 13))
                                .foregroundColor(.white.opacity(0.7))
                                .lineSpacing(4)
                        } else {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(availableDays) { day in
                                        Button {
                                            selectedDayKey = day.id
                                        } label: {
                                            VStack(spacing: 4) {
                                                Text(day.dayName.prefix(3))
                                                    .font(.system(size: 11, weight: .medium))
                                                Text(day.date.map { ServeHubDate.shortDate.string(from: $0) } ?? day.rawDate)
                                                    .font(.system(size: 12, weight: .bold))
                                            }
                                            .foregroundColor(selectedDayKey == day.id ? .shText : .white)
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 10)
                                            .background(selectedDayKey == day.id ? Color.white.opacity(0.92) : Color.white.opacity(0.10))
                                            .clipShape(RoundedRectangle(cornerRadius: 14))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }
                }

                if !currentSlots.isEmpty {
                    glassCard {
                        VStack(alignment: .leading, spacing: 12) {
                            sectionLabel("Choose Time")
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(currentSlots) { slot in
                                        Button {
                                            selectedSlotID = slot.id
                                        } label: {
                                            Text(slot.label)
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundColor(selectedSlotID == slot.id ? .shText : .white)
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 8)
                                                .background(selectedSlotID == slot.id ? Color.white.opacity(0.92) : Color.white.opacity(0.10))
                                                .clipShape(Capsule())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }
                }

                glassCard {
                    VStack(alignment: .leading, spacing: 14) {
                        sectionLabel("Booking Details")
                        glassTextField(label: "Service Address", placeholder: "Street, suburb, city", text: $bookingAddress)
                        glassTextField(label: "Special Notes (optional)", placeholder: "Anything the provider should know...", text: $bookingNotes)
                    }
                }

                if let bookingError {
                    glassCard {
                        Text(bookingError)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.shRed)
                    }
                }

                Button {
                    submitBooking()
                } label: {
                    HStack(spacing: 8) {
                        if isBooking {
                            ProgressView()
                                .tint(.white)
                        }
                        Text(isBooking ? "Requesting..." : "Confirm Booking")
                            .font(.system(size: 16, weight: .heavy))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 58)
                    .background(canSubmitBooking ? Color.shGreen : Color.shGreen.opacity(0.35))
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .shadow(color: .shGreen.opacity(canSubmitBooking ? 0.44 : 0.12), radius: 16, y: 10)
                }
                .disabled(!canSubmitBooking || isBooking)
            }
        }
    }

    private var canSubmitBooking: Bool {
        selectedOffering != nil && selectedSlot != nil && !bookingAddress.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func submitBooking() {
        guard let selectedOffering, let selectedSlot else {
            return
        }

        bookingError = nil
        isBooking = true

        Task { @MainActor in
            do {
                let booking = try await appState.createBooking(
                    providerId: provider.id,
                    serviceOfferingId: selectedOffering.id,
                    scheduledFor: selectedSlot.startsAt,
                    address: bookingAddress,
                    notes: bookingNotes
                )
                bookedMessage = "\(provider.name) has received your request for \(booking.serviceName) on \(ServeHubDate.dateTime.string(from: booking.scheduledFor))."
                appState.selectedTab = .bookings
            } catch {
                bookingError = error.localizedDescription
            }
            isBooking = false
        }
    }

    private func glassCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading) {
            content()
        }
        .padding(20)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.white.opacity(0.20), lineWidth: 1))
        .shadow(color: .black.opacity(0.22), radius: 16, y: 8)
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 10, weight: .bold))
            .foregroundColor(.white.opacity(0.45))
            .tracking(1)
    }

    private func detailRow(label: String, value: String, highlight: Bool = false) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 13))
                .foregroundColor(.white.opacity(0.55))
            Spacer()
            Text(value)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(highlight ? .shGreen : .white)
        }
        .padding(.vertical, 8)
    }

    private var glassDivider: some View {
        Divider().background(Color.white.opacity(0.08))
    }

    private func glassTextField(label: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.white.opacity(0.48))
            TextField(placeholder, text: text)
                .font(.system(size: 14))
                .foregroundColor(.white)
                .tint(.shGreen)
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(Color.white.opacity(0.10))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.18), lineWidth: 1))
        }
    }
}

private extension ServiceOfferingRecord {
    var formattedPrice: String {
        ServeHubFormatting.currencyString(from: price)
    }

    var formattedDuration: String {
        "\(estimatedDurationMinutes) min"
    }
}

#Preview {
    BusinessProfileView(provider: SHData.providers[0])
        .environmentObject(AppState())
}
