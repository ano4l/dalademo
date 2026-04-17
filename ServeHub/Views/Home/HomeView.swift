import SwiftUI

struct HomeView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedCategory = "all"
    @State private var heroSlideIndex = 0
    @State private var selectedTab = 0 // 0 = For you, 1 = Top rated
    @State private var showCategories = false
    @State private var showSearch = false
    @State private var showNotifications = false
    @State private var selectedProvider: Provider?

    private let timer = Timer.publish(every: 4, on: .main, in: .common).autoconnect()

    private var filteredProviders: [Provider] {
        let source = appState.providers.isEmpty ? SHData.providers : appState.providers
        guard selectedCategory != "all" else {
            return source
        }
        return source.filter { provider in
            provider.type.lowercased().contains(selectedCategory.lowercased())
        }
    }

    private var activeBooking: BookingRecord? {
        appState.upcomingBookings.first
    }

    private var disputeShowcaseBooking: BookingRecord? {
        appState.bookings.first { appState.bookingDisputes[$0.id] != nil }
    }

    private var topRatedProvider: Provider? {
        let source = appState.providers.isEmpty ? SHData.providers : appState.providers
        return source.sorted { lhs, rhs in
            if lhs.rating == rhs.rating {
                return lhs.reviews > rhs.reviews
            }
            return lhs.rating > rhs.rating
        }.first
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 0) {
                // Header
                headerSection
                    .padding(.top, 8)
                    .padding(.horizontal, 16)

                // Search bar
                searchBar
                    .padding(.top, 16)
                    .padding(.horizontal, 16)

                // Categories (horizontal scroll)
                categoriesScroll
                    .padding(.top, 20)

                // Hero banner carousel
                heroBanner
                    .padding(.top, 20)
                    .padding(.horizontal, 16)

                // Active booking tracker
                activeBookingCard
                    .padding(.top, 16)
                    .padding(.horizontal, 16)

                if appState.isUsingDemoExperience {
                    demoShowcaseSection
                        .padding(.top, 20)
                }

                // For You / Top Rated header
                forYouHeader
                    .padding(.top, 24)
                    .padding(.horizontal, 16)

                // Provider grid (2 columns)
                providerGrid
                    .padding(.top, 12)
                    .padding(.horizontal, 16)

                // Near You section
                nearYouSection
                    .padding(.top, 28)
                    .padding(.horizontal, 16)

                // Bottom spacing for nav bar
                Spacer().frame(height: 120)
            }
        }
        .background(Color.shBg)
        .onReceive(timer) { _ in
            withAnimation(.easeInOut(duration: 0.4)) {
                heroSlideIndex = (heroSlideIndex + 1) % SHData.heroSlides.count
            }
        }
        .sheet(isPresented: $showCategories) {
            CategoryView(onCardClick: { id in
                showCategories = false
                if id > 0 {
                    selectedProvider = filteredProviders.first { $0.id == id }
                        ?? appState.providers.first { $0.id == id }
                        ?? SHData.providers.first { $0.id == id }
                }
            })
        }
        .fullScreenCover(isPresented: $showSearch) {
            SearchOverlayView(isPresented: $showSearch)
                .environmentObject(appState)
        }
        .fullScreenCover(item: $selectedProvider) { provider in
            NavigationStack {
                BusinessProfileView(provider: provider)
                    .environmentObject(appState)
            }
        }
        .overlay(alignment: .topTrailing) {
            if showNotifications {
                NotificationDropdown(isPresented: $showNotifications)
                    .padding(.top, 70)
                    .padding(.horizontal, 16)
                    .transition(.opacity.combined(with: .scale(scale: 0.95, anchor: .topTrailing)))
                    .zIndex(100)
            }
        }
        .task {
            if appState.providers.isEmpty {
                await appState.reloadProviders()
            }
            if appState.bookings.isEmpty {
                await appState.reloadBookings()
            }
            await appState.loadNotifications()
        }
    }

    // MARK: - Header
    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(Color.shLive)
                        .frame(width: 8, height: 8)
                    Text("Express service")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.shText3)
                }
                Text(activeBooking?.address ?? appState.defaultAddressValue.ifBlank("Johannesburg, Gauteng"))
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.shText)
            }

            Spacer()

            // Notification bell
            Button(action: {
                withAnimation(.spring(response: 0.3)) {
                    showNotifications.toggle()
                }
                if showNotifications {
                    Task { @MainActor in
                        await appState.loadNotifications()
                    }
                }
            }) {
                ZStack {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 40, height: 40)
                        .overlay(Circle().stroke(Color.shBorder, lineWidth: 1))

                    Image(systemName: "bell")
                        .font(.system(size: 20))
                        .foregroundColor(.shText)

                    if appState.unreadNotificationCount > 0 {
                        Text("\(min(appState.unreadNotificationCount, 9))")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.white)
                            .frame(minWidth: 14, minHeight: 14)
                            .background(Color.shGreen)
                            .clipShape(Circle())
                            .offset(x: 8, y: -8)
                    }
                }
            }
        }
    }

    // MARK: - Search Bar
    private var searchBar: some View {
        Button {
            showSearch = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 18))
                    .foregroundColor(.shText3)

                Text(appState.isUsingDemoExperience ? "Search the demo catalog" : "Search")
                    .font(.system(size: 15))
                    .foregroundColor(.shText3)

                Spacer()

                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 18))
                    .foregroundColor(.shText3)
            }
            .padding(.horizontal, 14)
            .frame(height: 46)
            .background(Color.shSearchBg)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Categories (horizontal scroll with real images)
    private var categoriesScroll: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(SHData.scrollCategories) { cat in
                    let isSelected = selectedCategory == cat.id
                    Button {
                        selectedCategory = cat.id
                        if cat.id != "all" { showCategories = true }
                    } label: {
                        VStack(spacing: 6) {
                            // Circular image
                            AsyncImageView(url: cat.imageURL)
                                .frame(width: 60, height: 60)
                                .clipShape(Circle())
                                .overlay(
                                    Circle().stroke(
                                        isSelected ? Color.shGreen : Color.shBorder,
                                        lineWidth: isSelected ? 2 : 1
                                    )
                                )

                            Text(cat.label)
                                .font(.system(size: 11, weight: isSelected ? .bold : .medium))
                                .foregroundColor(isSelected ? .shText : .shText2)
                        }
                        .frame(width: 72)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
    }

    // MARK: - Hero Banner Carousel
    private var heroBanner: some View {
        VStack(spacing: 10) {
            TabView(selection: $heroSlideIndex) {
                ForEach(SHData.heroSlides) { slide in
                    heroSlideCard(slide)
                        .tag(slide.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 170)
            .clipShape(RoundedRectangle(cornerRadius: 16))

            // Pagination dots
            HStack(spacing: 6) {
                ForEach(0..<SHData.heroSlides.count, id: \.self) { i in
                    Capsule()
                        .fill(i == heroSlideIndex ? Color.shGreen : Color(hex: "D9D9D9"))
                        .frame(width: i == heroSlideIndex ? 20 : 6, height: 6)
                        .animation(.easeInOut(duration: 0.3), value: heroSlideIndex)
                }
            }
        }
    }

    private func heroSlideCard(_ slide: HeroSlide) -> some View {
        ZStack {
            // Background image
            AsyncImageView(url: slide.imageURL)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Gradient overlay
            LinearGradient(
                colors: [.black.opacity(0.6), .clear, .black.opacity(0.3)],
                startPoint: .leading,
                endPoint: .trailing
            )

            // Content
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(slide.headline[0])
                            .font(.system(size: 24, weight: .heavy))
                            .foregroundColor(.white)
                        Text(slide.headline[1])
                            .font(.system(size: 32, weight: .black))
                            .foregroundColor(slide.pillColor)
                    }

                    Text(slide.sub)
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.8))

                    Spacer().frame(height: 8)

                    Button {
                        appState.openTab(.browse)
                    } label: {
                        Text("Book Now")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 10)
                            .background(Color.shText)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }

                Spacer()
            }
            .padding(20)
        }
    }

    private var demoShowcaseSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Demo Spotlight")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.shText)
                    Text("Jump straight into the strongest booking, dispute, and discovery flows.")
                        .font(.system(size: 12))
                        .foregroundColor(.shText2)
                        .lineSpacing(2)
                }

                Spacer()

                Button("Open Search") {
                    showSearch = true
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.shGreen)
            }
            .padding(.horizontal, 16)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    if let activeBooking {
                        demoActionCard(
                            title: "Track Live Booking",
                            subtitle: "\(activeBooking.providerName) - \(activeBooking.serviceName)",
                            detail: "Open the booking hub with timeline, payment, and chat already seeded.",
                            icon: "calendar.badge.clock",
                            accent: .shGreen,
                            buttonTitle: "Open Booking"
                        ) {
                            appState.openBookingDetail(bookingId: activeBooking.id)
                        }
                    }

                    if let disputeShowcaseBooking {
                        demoActionCard(
                            title: "Review Dispute Case",
                            subtitle: "Booking #\(disputeShowcaseBooking.id) is already in review",
                            detail: "Jump into the dispute center with a focused seeded escalation.",
                            icon: "shield.lefthalf.filled",
                            accent: .shAmber,
                            buttonTitle: "Open Dispute"
                        ) {
                            appState.openDisputeCenter(bookingId: disputeShowcaseBooking.id)
                        }
                    }

                    if let topRatedProvider {
                        demoActionCard(
                            title: "Browse Standout Provider",
                            subtitle: "\(topRatedProvider.name) - \(String(format: "%.1f", topRatedProvider.rating)) stars",
                            detail: "Open a polished provider profile with offerings, reviews, and bookable slots.",
                            icon: "star.fill",
                            accent: .shBlue,
                            buttonTitle: "View Profile"
                        ) {
                            selectedProvider = topRatedProvider
                        }
                    }

                    demoActionCard(
                        title: "Search The Catalog",
                        subtitle: appState.isUsingDemoExperience ? "Demo provider search is enabled" : "Search providers and services fast",
                        detail: "Use the full-screen search overlay with trending queries and provider results.",
                        icon: "magnifyingglass",
                        accent: .shPurple,
                        buttonTitle: "Start Search"
                    ) {
                        showSearch = true
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    private func demoActionCard(
        title: String,
        subtitle: String,
        detail: String,
        icon: String,
        accent: Color,
        buttonTitle: String,
        action: @escaping () -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Circle()
                    .fill(accent.opacity(0.14))
                    .frame(width: 38, height: 38)
                    .overlay(
                        Image(systemName: icon)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(accent)
                    )

                Spacer()

                Text("SHOWCASE")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(accent.opacity(0.10))
                    .clipShape(Capsule())
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.shText)
                Text(subtitle)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.shText2)
                Text(detail)
                    .font(.system(size: 12))
                    .foregroundColor(.shText2)
                    .lineSpacing(2)
            }

            Button(action: action) {
                HStack(spacing: 6) {
                    Text(buttonTitle)
                        .font(.system(size: 12, weight: .bold))
                    Image(systemName: "arrow.right")
                        .font(.system(size: 11, weight: .bold))
                }
                .foregroundColor(accent)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(accent.opacity(0.10))
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .frame(width: 250, alignment: .leading)
        .padding(16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.shBorder.opacity(0.8), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.05), radius: 10, y: 3)
    }

    // MARK: - Active Booking Card
    private var activeBookingCard: some View {
        VStack(spacing: 14) {
            HStack {
                Circle()
                    .fill(Color.white.opacity(0.2))
                    .frame(width: 40, height: 40)
                    .overlay(
                        Text(providerInitials(for: activeBooking?.providerName ?? "ServeHub"))
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                    )

                HStack(spacing: 4) {
                    Text(activeBooking?.providerName ?? "No active booking")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.7))
                }

                Spacer()

                HStack(spacing: 4) {
                    Circle()
                        .fill(activeBooking == nil ? Color.shAmber : Color.shLive)
                        .frame(width: 6, height: 6)
                    Text(activeBooking == nil ? "READY" : activeBooking?.status.displayLabel.uppercased() ?? "LIVE")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(activeBooking == nil ? .shAmber : .shLive)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background((activeBooking == nil ? Color.shAmber : Color.shLive).opacity(0.2))
                .overlay(
                    Capsule().stroke((activeBooking == nil ? Color.shAmber : Color.shLive).opacity(0.4), lineWidth: 1)
                )
                .clipShape(Capsule())
            }

            HStack {
                Image(systemName: "clock")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.7))
                Text(activeBooking.map {
                    "\($0.serviceName) · \(ServeHubDate.shortDate.string(from: $0.scheduledFor))"
                } ?? "Browse verified providers and request your first booking.")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white.opacity(0.8))

                if let activeBooking {
                    Text(ServeHubFormatting.currencyString(from: activeBooking.quotedPrice))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white.opacity(0.8))
                        .padding(.leading, 8)
                }

                Spacer()

                Button(action: {
                    if let activeBooking {
                        appState.openBookingDetail(bookingId: activeBooking.id)
                    } else {
                        appState.openTab(.browse)
                    }
                }) {
                    HStack(spacing: 4) {
                        Text(activeBooking == nil ? "Explore services" : "View booking")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.white.opacity(0.9))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10))
                            .foregroundColor(.white.opacity(0.7))
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: activeBooking == nil
                    ? [Color(hex: "5C4B17"), Color(hex: "8A6D1F")]
                    : [Color(hex: "1B5E20"), Color(hex: "2E7D32")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - For You / Top Rated Header
    private var forYouHeader: some View {
        HStack {
            filterChip("For you", isActive: selectedTab == 0) { selectedTab = 0 }
            filterChip("Top rated", isActive: selectedTab == 1) { selectedTab = 1 }

            Spacer()

            Button(action: { appState.selectedTab = .browse }) {
                HStack(spacing: 2) {
                    Text("View all")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.shText2)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12))
                        .foregroundColor(.shText2)
                }
            }
        }
    }

    private func filterChip(_ label: String, isActive: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(isActive ? .white : .shText2)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(isActive ? Color.shText : Color.clear)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(isActive ? Color.shText : Color.shBorder, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Provider Grid (2 columns)
    private var providerGrid: some View {
        if filteredProviders.isEmpty {
            return AnyView(
                VStack(alignment: .leading, spacing: 8) {
                    Text(appState.isLoadingProviders ? "Loading providers..." : "No providers found")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.shText)
                    Text(appState.globalError ?? "Try another category or refresh once the backend is reachable.")
                        .font(.system(size: 13))
                        .foregroundColor(.shText2)
                        .lineSpacing(3)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 14))
            )
        }

        let columns = [
            GridItem(.flexible(), spacing: 14),
            GridItem(.flexible(), spacing: 14),
        ]

        return AnyView(
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(filteredProviders) { provider in
                    Button {
                        selectedProvider = provider
                    } label: {
                        ProviderCard(provider: provider)
                    }
                    .buttonStyle(.plain)
                }
            }
        )
    }

    // MARK: - Near You (real MapKit)
    private var nearYouSection: some View {
        MapSectionView()
    }
}

private extension HomeView {
    func providerInitials(for name: String) -> String {
        let parts = name.split(separator: " ").prefix(2)
        let initials = parts.compactMap { $0.first }.map(String.init).joined()
        return initials.isEmpty ? "SH" : initials
    }
}

// MARK: - Provider Card
struct ProviderCard: View {
    let provider: Provider
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Image
            ZStack(alignment: .topTrailing) {
                AsyncImageView(url: provider.imageURL)
                    .frame(maxWidth: .infinity)
                    .frame(height: 120)
                    .clipped()

                // Heart button
                Button {
                    appState.toggleSaved(provider.id)
                } label: {
                    Image(systemName: appState.savedProviderIDs.contains(provider.id) ? "heart.fill" : "heart")
                        .font(.system(size: 14))
                        .foregroundColor(
                            appState.savedProviderIDs.contains(provider.id)
                            ? .shGreen : .shText3
                        )
                        .frame(width: 32, height: 32)
                        .background(Color.white)
                        .clipShape(Circle())
                        .shadow(color: .black.opacity(0.08), radius: 6, y: 2)
                }
                .padding(8)
            }

            // Info
            VStack(alignment: .leading, spacing: 4) {
                Text(provider.name)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.shText)
                    .lineLimit(1)

                StarRatingView(rating: provider.rating)

                Text(provider.price)
                    .font(.system(size: 16, weight: .heavy))
                    .foregroundColor(.shText)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.shBorder.opacity(0.5), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.04), radius: 10, y: 2)
    }
}


#Preview {
    HomeView()
        .environmentObject(AppState())
}
