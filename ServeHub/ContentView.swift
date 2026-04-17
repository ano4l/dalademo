import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        ZStack(alignment: .bottom) {
            // Current tab content
            Group {
                switch appState.selectedTab {
                case .home:     roleAwareHome
                case .browse:   BrowseView()
                case .bookings: BookingsView()
                case .liked:    LikedView()
                case .profile:  ProfileView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Bottom navigation bar
            BottomNavBar()
        }
        .ignoresSafeArea(.keyboard)
        .task {
            await appState.bootstrapSessionIfNeeded()
        }
    }

    @ViewBuilder
    private var roleAwareHome: some View {
        switch appState.currentUserRole {
        case .customer:
            HomeView()
        case .provider, .admin, .support:
            OperationsHomeView()
        }
    }
}

// MARK: - Bottom Navigation Bar
struct BottomNavBar: View {
    @EnvironmentObject var appState: AppState

    private var isDarkPage: Bool {
        [.profile, .bookings, .browse].contains(appState.selectedTab)
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppState.Tab.allCases, id: \.self) { tab in
                tabButton(tab)
            }
        }
        .frame(height: 66)
        .background(
            Group {
                if isDarkPage {
                    RoundedRectangle(cornerRadius: 26)
                        .fill(.ultraThinMaterial)
                        .environment(\.colorScheme, .dark)
                } else {
                    RoundedRectangle(cornerRadius: 26)
                        .fill(.ultraThinMaterial)
                }
            }
        )
        .overlay(
            RoundedRectangle(cornerRadius: 26)
                .stroke(
                    isDarkPage ? Color.white.opacity(0.14) : Color.white.opacity(0.80),
                    lineWidth: 1
                )
        )
        .shadow(color: .black.opacity(isDarkPage ? 0.50 : 0.13), radius: 20, y: 8)
        .padding(.horizontal, 18)
        .padding(.bottom, 8)
    }

    @ViewBuilder
    private func tabButton(_ tab: AppState.Tab) -> some View {
        let isActive = appState.selectedTab == tab
        let activeColor: Color = isDarkPage ? .shGreenBright : .shGreen
        let inactiveColor: Color = isDarkPage ? .white.opacity(0.30) : .gray.opacity(0.40)

        Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                appState.selectedTab = tab
            }
        } label: {
            VStack(spacing: 3) {
                ZStack {
                    tabIcon(tab)
                        .font(.system(size: 21))
                        .foregroundColor(isActive ? activeColor : inactiveColor)

                    // Badge on Liked tab
                    if tab == .liked && appState.savedProviderIDs.count > 0 {
                        Text("\(appState.savedProviderIDs.count)")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.white)
                            .frame(minWidth: 16, minHeight: 16)
                            .background(Color.shGreen)
                            .clipShape(Capsule())
                            .offset(x: 10, y: -8)
                    }
                }

                Text(tabLabel(tab))
                    .font(.system(size: 10, weight: isActive ? .bold : .regular))
                    .foregroundColor(isActive ? activeColor : inactiveColor)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    private func tabIcon(_ tab: AppState.Tab) -> Image {
        switch tab {
        case .home:     return Image(systemName: "house")
        case .browse:   return Image(systemName: "square.grid.2x2")
        case .bookings: return Image(systemName: "bag")
        case .liked:    return Image(systemName: "heart")
        case .profile:  return Image(systemName: "person")
        }
    }

    private func tabLabel(_ tab: AppState.Tab) -> String {
        switch tab {
        case .home:     return "Home"
        case .browse:   return "Browse"
        case .bookings: return "Bookings"
        case .liked:    return "Liked"
        case .profile:  return "Profile"
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
}
