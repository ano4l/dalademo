import SwiftUI

struct FeedEntry: Identifiable {
    let id: Int
    let providerId: Int
    let offeringId: Int
    let posterURL: String
    let caption: String
    let hashtags: [String]
    let likes: Int
    let comments: Int
    let shares: Int
    let bookmarks: Int
    let song: String
    let providerName: String
    let providerType: String
    let rating: Double
    let reviewCount: Int
    let price: String
    let city: String
    let likedByViewer: Bool
}

private let placeholderFeedData: [FeedEntry] = [
    .init(id: 1, providerId: 1, offeringId: 1, posterURL: SHImages.cleaning, caption: "Watch us transform this Joburg home in under 2 hours.", hashtags: ["#DeepClean", "#JoburgCleaning"], likes: 12_400, comments: 342, shares: 891, bookmarks: 2_100, song: "Clean Sweep - ServeHub Originals", providerName: "Deep Clean Pro", providerType: "Cleaning", rating: 4.9, reviewCount: 281, price: "R49", city: "Johannesburg", likedByViewer: false),
    .init(id: 2, providerId: 2, offeringId: 2, posterURL: SHImages.plumbing, caption: "Burst pipe at 2am? We fix it fast.", hashtags: ["#PlumbingPro", "#EmergencyFix"], likes: 8_900, comments: 213, shares: 456, bookmarks: 1_800, song: "Flow State - AquaFix Beats", providerName: "AquaFix Plumbing", providerType: "Plumbing", rating: 4.8, reviewCount: 143, price: "R65", city: "Johannesburg", likedByViewer: false),
    .init(id: 3, providerId: 3, offeringId: 3, posterURL: SHImages.electrical, caption: "DB board upgrade done right.", hashtags: ["#Electrical", "#SafeWiring"], likes: 5_600, comments: 98, shares: 234, bookmarks: 890, song: "Electric Vibes - BrightSpark", providerName: "BrightSpark Elec.", providerType: "Electrical", rating: 5.0, reviewCount: 97, price: "R75", city: "Johannesburg", likedByViewer: false),
    .init(id: 4, providerId: 4, offeringId: 4, posterURL: SHImages.hvac, caption: "Beat the heat with professional HVAC support.", hashtags: ["#HVAC", "#CoolAir"], likes: 3_200, comments: 67, shares: 123, bookmarks: 540, song: "Cool Breeze - CoolAir Sounds", providerName: "CoolAir HVAC", providerType: "HVAC", rating: 4.7, reviewCount: 188, price: "R90", city: "Johannesburg", likedByViewer: false),
    .init(id: 5, providerId: 5, offeringId: 5, posterURL: SHImages.landscaping, caption: "Garden glow-up season is in full swing.", hashtags: ["#Garden", "#Landscaping"], likes: 7_800, comments: 156, shares: 345, bookmarks: 1_200, song: "Green Thumb - Nature Beats", providerName: "GreenThumb Garden", providerType: "Landscaping", rating: 4.9, reviewCount: 64, price: "R55", city: "Johannesburg", likedByViewer: false),
    .init(id: 6, providerId: 6, offeringId: 6, posterURL: SHImages.beauty, caption: "Lash extensions that last.", hashtags: ["#Beauty", "#GlowUp"], likes: 18_200, comments: 892, shares: 1_230, bookmarks: 4_500, song: "Glow Mode - GlowUp Beauty", providerName: "GlowUp Beauty", providerType: "Beauty", rating: 4.8, reviewCount: 312, price: "R40", city: "Johannesburg", likedByViewer: false),
]

struct BrowseView: View {
    @EnvironmentObject private var appState: AppState

    @State private var currentIndex = 0
    @State private var isMuted = true
    @State private var showSearch = false
    @State private var selectedFeedTab = 0
    @State private var selectedProvider: Provider?

    private var liveFeedEntries: [FeedEntry] {
        appState.feedPosts.map { post in
            let provider = appState.providers.first(where: { $0.id == post.providerId })
            let offerings = appState.providerOfferings[post.providerId] ?? []
            let featuredOffering = offerings.first(where: { $0.id == post.id }) ?? offerings.first
            let posterURL = post.providerAvatarUrl?.ifBlank(
                SHImages.providerImage(for: post.category, providerName: post.providerName)
            ) ?? SHImages.providerImage(for: post.category, providerName: post.providerName)

            return FeedEntry(
                id: post.id,
                providerId: post.providerId,
                offeringId: post.id,
                posterURL: posterURL,
                caption: post.caption?.ifBlank("\(post.serviceName) available in \(post.city).")
                    ?? "\(post.serviceName) available in \(post.city).",
                hashtags: hashtags(for: post),
                likes: post.likes,
                comments: post.comments,
                shares: post.reposts,
                bookmarks: max(post.comments / 2, 0),
                song: "\(post.serviceName) - ServeHub",
                providerName: post.providerName,
                providerType: post.category,
                rating: decimalToDouble(post.rating),
                reviewCount: post.reviewCount,
                price: featuredOffering.map { ServeHubFormatting.currencyString(from: $0.price) } ?? provider?.price ?? "Quote on request",
                city: provider?.city.ifBlank(post.city) ?? post.city,
                likedByViewer: post.likedByViewer
            )
        }
    }

    private var visibleFeed: [FeedEntry] {
        let source = liveFeedEntries.isEmpty ? placeholderFeedData : liveFeedEntries
        if selectedFeedTab == 1 {
            return source.sorted { lhs, rhs in
                if lhs.likes == rhs.likes {
                    return lhs.rating > rhs.rating
                }
                return lhs.likes > rhs.likes
            }
        }
        return source
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if visibleFeed.isEmpty {
                emptyFeedState
            } else {
                TabView(selection: $currentIndex) {
                    ForEach(Array(visibleFeed.enumerated()), id: \.element.id) { index, entry in
                        VideoSlide(
                            entry: entry,
                            isMuted: $isMuted,
                            onBook: { selectedProvider = provider(for: entry) },
                            onLike: {
                                Task {
                                    await appState.toggleFeedLike(offeringId: entry.offeringId)
                                }
                            }
                        )
                        .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .ignoresSafeArea()
            }

            VStack {
                topBar
                Spacer()
            }

            if appState.isLoadingFeed && liveFeedEntries.isEmpty {
                ProgressView("Loading live feed...")
                    .tint(.white)
                    .foregroundColor(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .background(Color.black.opacity(0.55))
                    .clipShape(Capsule())
            }

            VStack {
                Spacer()
                Color.clear.frame(height: 90)
            }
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
        .task {
            if appState.providers.isEmpty {
                await appState.reloadProviders()
            }
            if appState.feedPosts.isEmpty {
                await appState.reloadFeed()
            }
        }
        .onChange(of: selectedFeedTab) { _, _ in
            currentIndex = 0
        }
    }

    private var topBar: some View {
        HStack {
            Button(action: { showSearch = true }) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(.white)
            }

            Spacer()

            HStack(spacing: 16) {
                feedTabButton("For You", index: 0)
                feedTabButton("Explore", index: 1)
            }

            Spacer()

            Button(action: { isMuted.toggle() }) {
                Image(systemName: isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                    .font(.system(size: 16))
                    .foregroundColor(.white)
                    .frame(width: 36, height: 36)
                    .background(.ultraThinMaterial)
                    .clipShape(Circle())
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var emptyFeedState: some View {
        VStack(spacing: 14) {
            Image(systemName: "play.rectangle.on.rectangle")
                .font(.system(size: 42))
                .foregroundColor(.white.opacity(0.55))
            Text("No live feed posts yet")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.white)
            Text(appState.globalError ?? "Provider activity will appear here once the backend has published feed content.")
                .font(.system(size: 13))
                .foregroundColor(.white.opacity(0.65))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)
        }
    }

    private func feedTabButton(_ title: String, index: Int) -> some View {
        Button {
            selectedFeedTab = index
        } label: {
            VStack(spacing: 4) {
                Text(title)
                    .font(.system(size: 16, weight: selectedFeedTab == index ? .bold : .medium))
                    .foregroundColor(.white.opacity(selectedFeedTab == index ? 1 : 0.6))

                if selectedFeedTab == index {
                    Capsule()
                        .fill(Color.white)
                        .frame(width: 24, height: 3)
                } else {
                    Capsule()
                        .fill(Color.clear)
                        .frame(width: 24, height: 3)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

private extension BrowseView {
    func provider(for entry: FeedEntry) -> Provider {
        if let existing = appState.providers.first(where: { $0.id == entry.providerId }) {
            return existing
        }

        return Provider(
            id: entry.providerId,
            name: entry.providerName,
            type: entry.providerType,
            rating: entry.rating,
            reviews: entry.reviewCount,
            price: entry.price,
            imageURL: entry.posterURL,
            city: entry.city,
            bio: entry.caption,
            serviceOfferingId: entry.offeringId
        )
    }

    func hashtags(for post: FeedPostRecord) -> [String] {
        let categoryTag = "#" + post.category.replacingOccurrences(of: " ", with: "")
        let cityTag = "#" + post.city.replacingOccurrences(of: " ", with: "")
        return [categoryTag, cityTag, "#ServeHub"]
    }

    func decimalToDouble(_ value: Decimal?) -> Double {
        guard let value else {
            return 0
        }
        return NSDecimalNumber(decimal: value).doubleValue
    }
}

struct VideoSlide: View {
    let entry: FeedEntry
    @Binding var isMuted: Bool
    let onBook: () -> Void
    let onLike: () -> Void

    var body: some View {
        ZStack {
            AsyncImageView(url: entry.posterURL)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
                .ignoresSafeArea()

            VStack(spacing: 0) {
                LinearGradient(colors: [.black.opacity(0.5), .clear], startPoint: .top, endPoint: .bottom)
                    .frame(height: 140)
                Spacer()
                LinearGradient(colors: [.clear, .black.opacity(0.8)], startPoint: .top, endPoint: .bottom)
                    .frame(height: 360)
            }
            .ignoresSafeArea()

            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 8) {
                    Spacer()

                    HStack(spacing: 10) {
                        Circle()
                            .fill(Color.shGreen)
                            .frame(width: 36, height: 36)
                            .overlay(
                                Text(String(entry.providerName.prefix(1)))
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.white)
                            )

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 4) {
                                Text(entry.providerName)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.white)

                                if entry.rating >= 4.5 {
                                    Text("Verified")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(Color.shGreen)
                                        .clipShape(Capsule())
                                }
                            }

                            Text("\(entry.providerType) - \(entry.city)")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.white.opacity(0.8))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(.ultraThinMaterial)
                                .clipShape(Capsule())
                        }
                    }

                    HStack(spacing: 12) {
                        HStack(spacing: 3) {
                            Image(systemName: "star.fill")
                                .font(.system(size: 12))
                                .foregroundColor(.shStar)
                            Text(String(format: "%.1f", entry.rating))
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.white)
                        }

                        Text("from \(entry.price)")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.white.opacity(0.8))

                        Button(action: onBook) {
                            Text("Book now")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(Color.shGreen)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                    }

                    Text(entry.caption)
                        .font(.system(size: 13))
                        .foregroundColor(.white.opacity(0.9))
                        .lineLimit(3)

                    Text(entry.hashtags.joined(separator: " "))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white.opacity(0.7))

                    HStack(spacing: 6) {
                        Image(systemName: "music.note")
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.7))
                        Text(entry.song)
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.7))
                            .lineLimit(1)
                    }
                }
                .padding(.leading, 16)
                .padding(.bottom, 100)

                VStack(spacing: 20) {
                    Spacer()

                    actionButton(
                        icon: entry.likedByViewer ? "heart.fill" : "heart",
                        count: formatCount(entry.likes),
                        color: entry.likedByViewer ? .red : .white,
                        action: onLike
                    )

                    actionButton(icon: "message", count: formatCount(entry.comments)) {}
                    actionButton(icon: "arrowshape.turn.up.right", count: formatCount(entry.shares)) {}
                    actionButton(icon: "bookmark", count: formatCount(entry.bookmarks)) {}
                }
                .padding(.trailing, 12)
                .padding(.bottom, 100)
            }
        }
    }

    private func actionButton(icon: String, count: String, color: Color = .white, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 26))
                    .foregroundColor(color)
                Text(count)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.white.opacity(0.9))
            }
        }
        .buttonStyle(.plain)
    }

    private func formatCount(_ n: Int) -> String {
        if n >= 1_000_000 { return String(format: "%.1fM", Double(n) / 1_000_000) }
        if n >= 1_000 { return String(format: "%.1fK", Double(n) / 1_000) }
        return "\(n)"
    }
}

struct SpinningRecord: View {
    @State private var rotation: Double = 0
    let imageURL: String

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.black)
                .frame(width: 46, height: 46)
                .overlay(Circle().stroke(Color.white.opacity(0.15), lineWidth: 1))

            Circle()
                .fill(
                    AngularGradient(
                        colors: [.white.opacity(0.05), .white.opacity(0.15), .white.opacity(0.05)],
                        center: .center
                    )
                )
                .frame(width: 42, height: 42)

            AsyncImageView(url: imageURL)
                .frame(width: 22, height: 22)
                .clipShape(Circle())

            Circle()
                .fill(Color.black)
                .frame(width: 4, height: 4)
        }
        .rotationEffect(.degrees(rotation))
        .onAppear {
            withAnimation(.linear(duration: 3).repeatForever(autoreverses: false)) {
                rotation = 360
            }
        }
    }
}

#Preview {
    BrowseView()
        .environmentObject(AppState())
}
