import SwiftUI

// MARK: - Profile View (Dark glass morphism)
struct ProfileView: View {
    @EnvironmentObject var appState: AppState
    @State private var showEditSheet = false
    @State private var showAddAddress = false
    @State private var showDisputes = false
    @State private var disputeFocusBookingId: Int?
    @State private var darkMode = false
    @State private var pushNotifications = true
    @State private var bookingReminders = true
    @State private var promotions = false
    @State private var whatsapp = true
    @State private var biometric = true
    @State private var twoFactor = false

    private var profile: CustomerProfile? {
        appState.customerProfile
    }

    private var memberSinceLabel: String {
        appState.currentAccountModeDetail
    }

    var body: some View {
        ZStack {
            // Dark background
            LinearGradient(
                colors: [Color(hex: "0A0E0B"), Color(hex: "0D1A10"), Color(hex: "0A0E0B")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            FloatingOrbs()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 20) {
                    // Hero section
                    heroSection
                        .padding(.top, 16)

                    // Stats row
                    statsRow

                    if appState.canSwitchDemoRole {
                        sectionLabel("DEMO WORKSPACE")
                        demoWorkspaceCard
                    }

                    // Account section
                    sectionLabel("ACCOUNT")
                    sectionCard {
                        profileRow(icon: "person", iconColor: .shGreen, label: "Personal Information")
                        divider
                        Button { showAddAddress = true } label: {
                            profileRow(
                                icon: "mappin",
                                iconColor: .shBlue,
                                label: "Saved Addresses",
                                trailing: "\(appState.addresses.count)"
                            )
                        }
                        .buttonStyle(.plain)
                        divider
                        profileRow(icon: "creditcard", iconColor: .shPurple, label: "Payment Methods")
                        divider
                        profileRow(icon: "gift", iconColor: .shAmber, label: "Promo & Rewards")
                        divider
                        profileRow(icon: "link", iconColor: .shTeal, label: "Referral Code")
                    }

                    // Home Preferences
                    sectionLabel("HOME PREFERENCES")
                    sectionCard {
                        profileRow(icon: "pawprint", iconColor: .shAmber, label: "Pets", trailing: "2 dogs")
                        divider
                        profileRow(icon: "lock.shield", iconColor: .shGreen, label: "Gate / Access Code", trailing: "••••52")
                        divider
                        profileRow(icon: "clock", iconColor: .shBlue, label: "Preferred Service Times", trailing: "Morning")
                        divider
                        profileRow(icon: "doc.text", iconColor: .shPurple, label: "Special Instructions")
                    }

                    // Notifications
                    sectionLabel("NOTIFICATIONS")
                    sectionCard {
                        toggleRow(icon: "bell", iconColor: .shGreen, label: "Push Notifications", isOn: $pushNotifications)
                        divider
                        toggleRow(icon: "alarm", iconColor: .shBlue, label: "Booking Reminders", isOn: $bookingReminders)
                        divider
                        toggleRow(icon: "megaphone", iconColor: .shAmber, label: "Promotions", isOn: $promotions)
                        divider
                        toggleRow(icon: "message", iconColor: Color(hex: "25D366"), label: "WhatsApp Updates", isOn: $whatsapp)
                    }

                    // Appearance
                    sectionLabel("APPEARANCE")
                    sectionCard {
                        toggleRow(icon: "moon", iconColor: .shPurple, label: "Dark Mode", isOn: $darkMode)
                        divider
                        profileRow(icon: "globe", iconColor: .shBlue, label: "Language", trailing: "English")
                        divider
                        profileRow(icon: "accessibility", iconColor: .shGreen, label: "Accessibility")
                    }

                    // Safety & Privacy
                    sectionLabel("SAFETY & PRIVACY")
                    sectionCard {
                        profileRow(icon: "checkmark.shield", iconColor: .shGreen, label: "ID Verification", trailing: "Verified", trailingColor: .shGreenBright)
                        divider
                        toggleRow(icon: "faceid", iconColor: .shBlue, label: "Biometric Login", isOn: $biometric)
                        divider
                        toggleRow(icon: "lock", iconColor: .shAmber, label: "Two-Factor Auth", isOn: $twoFactor)
                        divider
                        profileRow(icon: "eye.slash", iconColor: .shPurple, label: "Privacy Settings")
                        divider
                        profileRow(icon: "phone.badge.waveform", iconColor: .shRed, label: "Emergency Contact")
                    }

                    // Support & About
                    sectionLabel("SUPPORT & ABOUT")
                    sectionCard {
                        profileRow(icon: "questionmark.circle", iconColor: .shBlue, label: "Help Centre")
                        divider
                        profileRow(icon: "bubble.left", iconColor: .shGreen, label: "Live Chat")
                        divider
                        profileRow(icon: "exclamationmark.triangle", iconColor: .shAmber, label: "Report a Problem")
                        divider
                        Button {
                            showDisputes = true
                        } label: {
                            profileRow(
                                icon: "shield.lefthalf.filled",
                                iconColor: .shAmber,
                                label: "Disputes",
                                trailing: "\(appState.bookingDisputes.count)"
                            )
                        }
                        .buttonStyle(.plain)
                        divider
                        profileRow(icon: "star", iconColor: .shStar, label: "Rate the App")
                        divider
                        profileRow(icon: "doc.plaintext", iconColor: .shText3, label: "Terms of Service")
                        divider
                        profileRow(icon: "lock.shield", iconColor: .shText3, label: "Privacy Policy")
                        divider
                        profileRow(icon: "info.circle", iconColor: .shText3, label: "Version", trailing: "1.0.0")
                    }

                    // Sign Out
                    Button(action: {
                        appState.signOut()
                    }) {
                        Text("Sign Out")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.red)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.red.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(Color.red.opacity(0.20), lineWidth: 1)
                            )
                    }

                    Spacer().frame(height: 120)
                }
                .padding(.horizontal, 16)
            }
        }
        .sheet(isPresented: $showEditSheet) {
            EditProfileView()
                .environmentObject(appState)
        }
        .sheet(isPresented: $showAddAddress) {
            AddAddressModal()
                .environmentObject(appState)
        }
        .sheet(isPresented: $showDisputes) {
            DisputesView(initialBookingId: disputeFocusBookingId)
                .environmentObject(appState)
        }
        .task {
            if appState.customerProfile == nil {
                await appState.reloadCustomerProfile()
            }
            await appState.loadDisputes()
            handleFocusedDisputeNavigation()
        }
        .onChange(of: appState.focusedDisputeBookingID) { _, _ in
            handleFocusedDisputeNavigation()
        }
    }

    // MARK: - Hero Section
    private var heroSection: some View {
        VStack(spacing: 12) {
            // Avatar with camera overlay
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [.shGreenBright, .shGreen],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 86, height: 86)

                Text(appState.customerInitials)
                    .opacity(profile?.avatarUrl == nil ? 1 : 0)
                    .font(.system(size: 32, weight: .bold))
                    .foregroundColor(.white)

                // Camera button
                Circle()
                    .fill(Color.white.opacity(0.15))
                    .frame(width: 28, height: 28)
                    .overlay(
                        Image(systemName: "camera")
                            .font(.system(size: 12))
                            .foregroundColor(.white)
                    )
                    .offset(x: 28, y: 28)
            }

            Text(profile?.fullName ?? appState.userName.ifBlank("ServeHub User"))
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(.white)

            HStack(spacing: 4) {
                Image(systemName: appState.isUsingDemoExperience ? "sparkles" : "award.fill")
                    .font(.system(size: 12))
                    .foregroundColor(appState.isUsingDemoExperience ? .shGreenBright : .shAmber)
                Text(appState.isUsingDemoExperience ? "\(appState.currentUserRole.displayName) Demo" : "Gold Member")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(appState.isUsingDemoExperience ? .shGreenBright : .shAmber)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background((appState.isUsingDemoExperience ? Color.shGreenBright : Color.shAmber).opacity(0.15))
            .clipShape(Capsule())

            // Rating
            HStack(spacing: 4) {
                HStack(spacing: 2) {
                    ForEach(1...5, id: \.self) { i in
                        Image(systemName: i <= 4 ? "star.fill" : "star.leadinghalf.filled")
                            .font(.system(size: 14))
                            .foregroundColor(.shStar)
                    }
                }
                Text("\(String(format: "%.1f", averagePastRating)) (\(appState.pastBookings.count) bookings)")
                    .font(.system(size: 13))
                    .foregroundColor(.white.opacity(0.5))
            }

            // Member since + Edit
            HStack {
                Text(memberSinceLabel)
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.4))

                Button(action: { showEditSheet = true }) {
                    HStack(spacing: 4) {
                        Image(systemName: "pencil")
                            .font(.system(size: 11))
                        Text("Edit")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundColor(.shGreenBright)
                }
            }
        }
        .padding(.vertical, 20)
        .frame(maxWidth: .infinity)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(
            RoundedRectangle(cornerRadius: 22)
                .stroke(Color.white.opacity(0.10), lineWidth: 1)
        )
    }

    // MARK: - Stats Row
    private var statsRow: some View {
        HStack(spacing: 12) {
            statItem(value: "\(appState.bookings.count)", label: "Bookings", color: .shGreenBright)
            statItem(value: "\(appState.upcomingBookings.count)", label: "Upcoming", color: .shAmber)
            statItem(value: "\(appState.addresses.count)", label: "Addresses", color: Color(hex: "A87CE8"))
        }
    }

    private var demoWorkspaceCard: some View {
        let columns = [
            GridItem(.flexible(), spacing: 10),
            GridItem(.flexible(), spacing: 10)
        ]

        return VStack(alignment: .leading, spacing: 14) {
            Text("Switch personas, reset seeded data, and jump into the strongest walkthrough paths.")
                .font(.system(size: 13))
                .foregroundColor(.white.opacity(0.65))
                .lineSpacing(3)

            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(UserRole.allCases, id: \.self) { role in
                    Button {
                        appState.switchDemoRole(to: role)
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(role.displayName)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.white)
                                Spacer()
                                if appState.demoRole == role {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 14))
                                        .foregroundColor(.shGreenBright)
                                }
                            }

                            Text(role.demoDescription)
                                .font(.system(size: 11))
                                .foregroundColor(.white.opacity(0.58))
                                .lineSpacing(2)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(maxWidth: .infinity, minHeight: 92, alignment: .topLeading)
                        .padding(12)
                        .background(
                            appState.demoRole == role
                                ? Color.shGreenBright.opacity(0.16)
                                : Color.white.opacity(0.06)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(
                                    appState.demoRole == role ? Color.shGreenBright.opacity(0.65) : Color.white.opacity(0.08),
                                    lineWidth: 1
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 10) {
                demoQuickAction(title: "Open Home", icon: "house.fill") {
                    appState.selectedTab = .home
                }
                demoQuickAction(
                    title: appState.currentUserRole == .customer ? "Open Browse" : "Open Queue",
                    icon: appState.currentUserRole == .customer ? "square.grid.2x2.fill" : "bag.fill"
                ) {
                    appState.selectedTab = appState.currentUserRole == .customer ? .browse : .bookings
                }
            }

            HStack(spacing: 10) {
                demoQuickAction(title: "Open Disputes", icon: "shield.lefthalf.filled") {
                    disputeFocusBookingId = appState.bookingDisputes.keys.sorted().first
                    showDisputes = true
                }

                Button {
                    appState.resetDemoExperience()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 12, weight: .bold))
                        Text("Reset Seed Data")
                            .font(.system(size: 12, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.white.opacity(0.08), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    private func statItem(value: String, label: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(color)
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.white.opacity(0.4))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    // MARK: - Helpers
    private func sectionLabel(_ text: String) -> some View {
        HStack {
            Text(text)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.white.opacity(0.3))
                .tracking(1.5)
            Spacer()
        }
    }

    private func sectionCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0) {
            content()
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 16)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    private var divider: some View {
        Divider()
            .background(Color.white.opacity(0.06))
            .padding(.leading, 44)
    }

    private func profileRow(icon: String, iconColor: Color, label: String, trailing: String? = nil, trailingColor: Color = .white.opacity(0.4)) -> some View {
        HStack(spacing: 12) {
            // Icon with glow
            Image(systemName: icon)
                .font(.system(size: 15))
                .foregroundColor(iconColor)
                .frame(width: 28, height: 28)
                .background(iconColor.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 8))

            Text(label)
                .font(.system(size: 15))
                .foregroundColor(.white.opacity(0.85))

            Spacer()

            if let trailing = trailing {
                Text(trailing)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(trailingColor)
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white.opacity(0.2))
        }
        .padding(.vertical, 12)
    }

    private func toggleRow(icon: String, iconColor: Color, label: String, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15))
                .foregroundColor(iconColor)
                .frame(width: 28, height: 28)
                .background(iconColor.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 8))

            Text(label)
                .font(.system(size: 15))
                .foregroundColor(.white.opacity(0.85))

            Spacer()

            Toggle("", isOn: isOn)
                .tint(.shGreen)
                .labelsHidden()
        }
        .padding(.vertical, 8)
    }

    private func demoQuickAction(title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .bold))
                Text(title)
                    .font(.system(size: 12, weight: .bold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Color.white.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func handleFocusedDisputeNavigation() {
        guard let focused = appState.consumeFocusedDisputeBookingID() else {
            return
        }
        disputeFocusBookingId = focused
        showDisputes = true
    }
}

private extension ProfileView {
    var averagePastRating: Double {
        let completedBookings = max(appState.pastBookings.count, 1)
        let total = Double(appState.pastBookings.filter { $0.status == .completed || $0.status == .reviewable }.count * 5)
        return total == 0 ? 0 : total / Double(completedBookings)
    }
}

#Preview {
    ProfileView()
        .environmentObject(AppState())
}
