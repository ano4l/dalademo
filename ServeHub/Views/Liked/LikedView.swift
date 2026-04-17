import SwiftUI

struct LikedView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedProvider: Provider?

    private var likedProviders: [Provider] {
        let source = appState.providers.isEmpty ? SHData.providers : appState.providers
        return source.filter { appState.savedProviderIDs.contains($0.id) }
    }

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Liked")
                            .font(.system(size: 30, weight: .black))
                            .foregroundColor(.shText)
                            .tracking(-0.5)
                        Text(
                            likedProviders.isEmpty
                                ? "No favourites yet"
                                : "\(likedProviders.count) saved business\(likedProviders.count != 1 ? "es" : "")"
                        )
                        .font(.system(size: 13))
                        .foregroundColor(.shText2)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 4)

                    if likedProviders.isEmpty {
                        VStack(spacing: 16) {
                            Spacer().frame(height: 60)

                            Circle()
                                .fill(Color.shLight)
                                .frame(width: 80, height: 80)
                                .overlay(
                                    Image(systemName: "heart")
                                        .font(.system(size: 34))
                                        .foregroundColor(Color(hex: "D0D0D0"))
                                )

                            Text("Nothing saved yet")
                                .font(.system(size: 20, weight: .heavy))
                                .foregroundColor(.shText)

                            Text("Tap the heart icon on any business card to save them here.")
                                .font(.system(size: 14))
                                .foregroundColor(.shText2)
                                .multilineTextAlignment(.center)
                                .lineSpacing(4)
                                .padding(.horizontal, 32)
                        }
                        .frame(maxWidth: .infinity)
                    } else {
                        ZStack(alignment: .top) {
                            ForEach(Array(likedProviders.enumerated().reversed()), id: \.element.id) { index, provider in
                                let dir: CGFloat = index % 2 == 0 ? 1 : -1
                                let rotation = dir * 4
                                let topOffset = CGFloat(index) * 122
                                let profile = SHProfiles.profile(for: provider)

                                Button {
                                    selectedProvider = provider
                                } label: {
                                    ZStack(alignment: .bottomLeading) {
                                        AsyncImageView(url: profile.bgImageURL)
                                            .frame(height: 230)

                                        LinearGradient(
                                            colors: [.black.opacity(0.80), .black.opacity(0.25), .black.opacity(0.05)],
                                            startPoint: .bottom,
                                            endPoint: .top
                                        )

                                        LinearGradient(
                                            colors: [Color.white.opacity(0.06), .clear],
                                            startPoint: dir > 0 ? .topLeading : .topTrailing,
                                            endPoint: .center
                                        )

                                        VStack(alignment: .leading, spacing: 5) {
                                            Text(provider.type)
                                                .font(.system(size: 10, weight: .semibold))
                                                .foregroundColor(.white.opacity(0.90))
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 3)
                                                .background(.ultraThinMaterial)
                                                .clipShape(Capsule())

                                            Text(provider.name)
                                                .font(.system(size: 26, weight: .black))
                                                .foregroundColor(.white)
                                                .tracking(-0.5)
                                                .shadow(color: .black.opacity(0.4), radius: 10, y: 2)

                                            HStack(spacing: 6) {
                                                Image(systemName: "star.fill")
                                                    .font(.system(size: 12))
                                                    .foregroundColor(.shStar)
                                                Text(String(format: "%.1f", provider.rating))
                                                    .font(.system(size: 13, weight: .bold))
                                                    .foregroundColor(.white)
                                                Text("(\(provider.reviews))")
                                                    .font(.system(size: 12))
                                                    .foregroundColor(.white.opacity(0.45))
                                                Text("-")
                                                    .foregroundColor(.white.opacity(0.35))
                                                Text(provider.price)
                                                    .font(.system(size: 13, weight: .heavy))
                                                    .foregroundColor(.shGreen)
                                                Text("/ session")
                                                    .font(.system(size: 12))
                                                    .foregroundColor(.white.opacity(0.45))
                                            }
                                        }
                                        .padding(.horizontal, 22)
                                        .padding(.bottom, 18)

                                        VStack {
                                            HStack {
                                                Spacer()
                                                Button {
                                                    appState.toggleSaved(provider.id)
                                                } label: {
                                                    Image(systemName: "heart.fill")
                                                        .font(.system(size: 16))
                                                        .foregroundColor(.white)
                                                        .frame(width: 38, height: 38)
                                                        .background(.ultraThinMaterial)
                                                        .clipShape(Circle())
                                                        .overlay(Circle().stroke(Color.white.opacity(0.32), lineWidth: 1))
                                                        .shadow(color: .black.opacity(0.20), radius: 4, y: 2)
                                                }
                                                .padding(16)
                                            }
                                            Spacer()
                                        }
                                    }
                                    .frame(height: 230)
                                    .clipShape(RoundedRectangle(cornerRadius: 26))
                                    .shadow(color: .black.opacity(0.28), radius: 20, y: 12)
                                }
                                .buttonStyle(.plain)
                                .rotationEffect(.degrees(rotation))
                                .offset(y: topOffset)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 28)
                        .padding(.bottom, CGFloat(max(0, likedProviders.count - 1)) * 122 + 230)
                    }

                    Spacer().frame(height: 120)
                }
            }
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
        }
    }
}

#Preview {
    LikedView()
        .environmentObject(AppState())
}
