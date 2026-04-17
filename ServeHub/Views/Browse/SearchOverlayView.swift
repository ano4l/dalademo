import SwiftUI

struct SearchOverlayView: View {
    @EnvironmentObject private var appState: AppState

    @Binding var isPresented: Bool
    @State private var query = ""
    @State private var results: [Provider] = []
    @State private var isLoadingResults = false
    @State private var searchError: String?
    @State private var selectedProvider: Provider?
    @FocusState private var isFocused: Bool

    private let trending = [
        "Deep cleaning services",
        "Emergency plumber near me",
        "Lash extensions Sandton",
        "Garden maintenance Joburg",
        "Aircon installation",
        "Electrical COC certificate",
    ]

    private let recentSearches = [
        "GlowUp Beauty",
        "Plumbing Rosebank",
        "HVAC repair",
    ]

    private var popularProviders: [Provider] {
        let source = appState.providers.isEmpty ? SHData.providers : appState.providers
        return Array(source.prefix(6))
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.92).ignoresSafeArea()

            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    Button { isPresented = false } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 20, weight: .medium))
                            .foregroundColor(.white)
                    }

                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 16))
                            .foregroundColor(.white.opacity(0.4))

                        TextField("Search services, providers...", text: $query)
                            .font(.system(size: 15))
                            .foregroundColor(.white)
                            .tint(.shGreenBright)
                            .focused($isFocused)

                        if !query.isEmpty {
                            Button { query = "" } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 16))
                                    .foregroundColor(.white.opacity(0.4))
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 44)
                    .background(Color.white.opacity(0.10))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.white.opacity(0.14), lineWidth: 1)
                    )
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 20)

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {
                        if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            if !recentSearches.isEmpty {
                                searchSection(title: "Recent") {
                                    ForEach(recentSearches, id: \.self) { item in
                                        searchRow(icon: "clock", text: item)
                                    }
                                }
                            }

                            searchSection(title: "Trending") {
                                ForEach(trending, id: \.self) { item in
                                    searchRow(icon: "arrow.up.right", text: item)
                                }
                            }

                            if !popularProviders.isEmpty {
                                searchSection(title: "Popular on ServeHub") {
                                    ForEach(popularProviders) { provider in
                                        providerRow(provider)
                                    }
                                }
                            }
                        } else if isLoadingResults {
                            loadingState
                        } else if let searchError {
                            errorState(searchError)
                        } else if results.isEmpty {
                            emptyState
                        } else {
                            searchSection(title: "Results") {
                                ForEach(results) { provider in
                                    providerRow(provider)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
        }
        .onAppear { isFocused = true }
        .task {
            if appState.providers.isEmpty {
                await appState.reloadProviders()
            }
        }
        .task(id: query) {
            await refreshSearchResults()
        }
        .fullScreenCover(item: $selectedProvider) { provider in
            NavigationStack {
                BusinessProfileView(provider: provider)
                    .environmentObject(appState)
            }
        }
    }

    private var loadingState: some View {
        VStack(spacing: 12) {
            Spacer().frame(height: 60)
            ProgressView()
                .tint(.white)
            Text(appState.isUsingDemoExperience ? "Searching demo providers..." : "Searching live providers...")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white.opacity(0.65))
        }
        .frame(maxWidth: .infinity)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Spacer().frame(height: 60)
            Image(systemName: "magnifyingglass")
                .font(.system(size: 40))
                .foregroundColor(.white.opacity(0.2))
            Text("No results for \"\(query)\"")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white.opacity(0.5))
            Text(
                appState.isUsingDemoExperience
                    ? "Try a different service, provider name, or seeded category."
                    : "Try a different service, provider name, or category."
            )
                .font(.system(size: 13))
                .foregroundColor(.white.opacity(0.3))
        }
        .frame(maxWidth: .infinity)
    }

    private func errorState(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Search is temporarily unavailable")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)
            Text(message)
                .font(.system(size: 13))
                .foregroundColor(.white.opacity(0.55))
                .lineSpacing(3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private func searchSection<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.white.opacity(0.3))
                .tracking(1.5)
            content()
        }
    }

    private func searchRow(icon: String, text: String) -> some View {
        Button {
            query = text
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 14))
                    .foregroundColor(.white.opacity(0.3))
                Text(text)
                    .font(.system(size: 15))
                    .foregroundColor(.white.opacity(0.75))
                Spacer()
            }
            .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
    }

    private func providerRow(_ provider: Provider) -> some View {
        Button {
            selectedProvider = provider
        } label: {
            HStack(spacing: 12) {
                AsyncImageView(url: provider.imageURL)
                    .frame(width: 50, height: 50)
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 3) {
                    Text(provider.name)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                    HStack(spacing: 6) {
                        Text(provider.type)
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.5))
                        StarRatingView(rating: provider.rating, size: 12)
                    }
                }

                Spacer()

                Text(provider.price)
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundColor(.shGreenBright)
            }
            .padding(.vertical, 6)
        }
        .buttonStyle(.plain)
    }

    @MainActor
    private func refreshSearchResults() async {
        let normalizedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedQuery.isEmpty else {
            results = []
            searchError = nil
            isLoadingResults = false
            return
        }

        isLoadingResults = true
        searchError = nil
        do {
            let fetchedResults = try await appState.searchProviders(query: normalizedQuery)
            guard query.trimmingCharacters(in: .whitespacesAndNewlines) == normalizedQuery else {
                return
            }
            results = fetchedResults
        } catch {
            results = []
            searchError = error.localizedDescription
        }
        isLoadingResults = false
    }
}

#Preview {
    SearchOverlayView(isPresented: .constant(true))
        .environmentObject(AppState())
}
