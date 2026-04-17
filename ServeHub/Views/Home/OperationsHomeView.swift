import SwiftUI

struct OperationsHomeView: View {
    @EnvironmentObject private var appState: AppState

    private var roleTitle: String {
        switch appState.currentUserRole {
        case .provider:
            return "Provider Console"
        case .admin:
            return "Admin Console"
        case .support:
            return "Support Console"
        case .customer:
            return "Home"
        }
    }

    private var requestedCount: Int {
        appState.bookings.filter { $0.status == .requested }.count
    }

    private var inProgressCount: Int {
        appState.bookings.filter { $0.status == .inProgress }.count
    }

    private var disputeCount: Int {
        appState.bookingDisputes.count
    }

    private var requestedBooking: BookingRecord? {
        appState.bookings.first { $0.status == .requested }
    }

    private var activeJobBooking: BookingRecord? {
        appState.bookings.first { $0.status == .inProgress }
            ?? appState.bookings.first { $0.status == .accepted }
    }

    private var disputeBooking: BookingRecord? {
        appState.bookings.first { appState.bookingDisputes[$0.id] != nil }
    }

    private var authorizedPaymentBooking: BookingRecord? {
        appState.bookings.first { appState.bookingPayments[$0.id]?.status == .authorized }
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "0A0E0B"), Color(hex: "0D1A10"), Color(hex: "0A0E0B")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 16) {
                    headerCard
                    if appState.canSwitchDemoRole {
                        demoModeCard
                    }
                    metricsRow
                    if appState.isUsingDemoExperience {
                        showcaseFlowsCard
                    }
                    quickActionsCard
                    Spacer().frame(height: 80)
                }
                .padding(16)
            }
        }
        .task {
            await appState.reloadBookings()
            await appState.loadDisputes()
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(roleTitle)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.white)
                    Text(
                        appState.isUsingDemoExperience
                            ? "Seeded queue, payment, dispute, and notification data for fast walkthroughs."
                            : "Role-aware operations home with live booking and dispute context."
                    )
                    .font(.system(size: 13))
                    .foregroundColor(.white.opacity(0.65))
                    .lineSpacing(3)
                }

                Spacer(minLength: 12)

                Text(appState.currentAccountModeLabel)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(appState.isUsingDemoExperience ? .shGreenBright : .white.opacity(0.8))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        (appState.isUsingDemoExperience ? Color.shGreenBright : Color.white).opacity(0.12)
                    )
                    .clipShape(Capsule())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
    }

    private var demoModeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Walkthrough Roles")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white.opacity(0.9))
                Spacer()
                Button("Reset") {
                    appState.resetDemoExperience()
                }
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.shGreenBright)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(UserRole.allCases, id: \.self) { role in
                        Button {
                            appState.switchDemoRole(to: role)
                        } label: {
                            Text(role.displayName)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(appState.demoRole == role ? .white : .white.opacity(0.72))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(
                                    appState.demoRole == role
                                        ? LinearGradient(colors: [.shGreen, .shGreenBright], startPoint: .leading, endPoint: .trailing)
                                        : LinearGradient(colors: [Color.white.opacity(0.08)], startPoint: .leading, endPoint: .trailing)
                                )
                                .clipShape(Capsule())
                                .overlay(
                                    Capsule()
                                        .stroke(
                                            appState.demoRole == role ? Color.clear : Color.white.opacity(0.10),
                                            lineWidth: 1
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Text(appState.currentUserRole.demoDescription)
                .font(.system(size: 12))
                .foregroundColor(.white.opacity(0.58))
                .lineSpacing(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
    }

    private var metricsRow: some View {
        HStack(spacing: 10) {
            metricCard("Requested", value: requestedCount, color: .shAmber)
            metricCard("In Progress", value: inProgressCount, color: .shBlue)
            metricCard("Disputes", value: disputeCount, color: .shRed)
        }
    }

    private func metricCard(_ label: String, value: Int, color: Color) -> some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(color)
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.white.opacity(0.5))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
    }

    private var quickActionsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Quick Actions")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.white.opacity(0.85))
            Button {
                appState.selectedTab = .bookings
            } label: {
                actionRow("Open Booking Queue", icon: "bag.fill")
            }
            .buttonStyle(.plain)

            Button {
                appState.selectedTab = .profile
            } label: {
                actionRow("Open Profile & Controls", icon: "slider.horizontal.3")
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
    }

    private var showcaseFlowsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Demo Flows")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white.opacity(0.9))
                    Text("Open the strongest seeded walkthroughs for this role.")
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.55))
                }

                Spacer()

                Button("Reset") {
                    appState.resetDemoExperience()
                }
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.shGreenBright)
            }

            switch appState.currentUserRole {
            case .provider:
                if let requestedBooking {
                    showcaseFlowRow(
                        title: "Respond To A New Request",
                        subtitle: "Booking #\(requestedBooking.id) from \(requestedBooking.customerName) is ready for acceptance.",
                        icon: "tray.and.arrow.down.fill",
                        badge: requestedBooking.status.displayLabel,
                        color: .shAmber
                    ) {
                        appState.openBookingDetail(bookingId: requestedBooking.id)
                    }
                }

                if let activeJobBooking {
                    showcaseFlowRow(
                        title: "Open Today's Active Job",
                        subtitle: "Track status, chat, and timeline for \(activeJobBooking.serviceName).",
                        icon: "hammer.fill",
                        badge: activeJobBooking.status.displayLabel,
                        color: .shBlue
                    ) {
                        appState.openBookingDetail(bookingId: activeJobBooking.id)
                    }
                }

                if let disputeBooking {
                    showcaseFlowRow(
                        title: "Check Escalation Context",
                        subtitle: "Review the dispute trail attached to booking #\(disputeBooking.id).",
                        icon: "exclamationmark.bubble.fill",
                        badge: appState.bookingDisputes[disputeBooking.id]?.status.label ?? "Open",
                        color: .shRed
                    ) {
                        appState.openDisputeCenter(bookingId: disputeBooking.id)
                    }
                }

            case .admin, .support:
                if let disputeBooking {
                    showcaseFlowRow(
                        title: "Triage An Open Dispute",
                        subtitle: "Jump directly into the seeded case for booking #\(disputeBooking.id).",
                        icon: "shield.lefthalf.filled",
                        badge: appState.bookingDisputes[disputeBooking.id]?.status.label ?? "In Review",
                        color: .shRed
                    ) {
                        appState.openDisputeCenter(bookingId: disputeBooking.id)
                    }
                }

                if let authorizedPaymentBooking {
                    showcaseFlowRow(
                        title: "Review Authorized Payment",
                        subtitle: "Open booking #\(authorizedPaymentBooking.id) to capture or refund the payment.",
                        icon: "creditcard.fill",
                        badge: appState.bookingPayments[authorizedPaymentBooking.id]?.status.label ?? "Authorized",
                        color: .shGreenBright
                    ) {
                        appState.openBookingDetail(bookingId: authorizedPaymentBooking.id)
                    }
                }

                if let requestedBooking {
                    showcaseFlowRow(
                        title: "Inspect Queue Activity",
                        subtitle: "Use booking #\(requestedBooking.id) as the seeded queue example.",
                        icon: "list.bullet.clipboard.fill",
                        badge: requestedBooking.status.displayLabel,
                        color: .shAmber
                    ) {
                        appState.openBookingDetail(bookingId: requestedBooking.id)
                    }
                }

            case .customer:
                EmptyView()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
    }

    private func showcaseFlowRow(
        title: String,
        subtitle: String,
        icon: String,
        badge: String,
        color: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 12) {
                Circle()
                    .fill(color.opacity(0.16))
                    .frame(width: 34, height: 34)
                    .overlay(
                        Image(systemName: icon)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(color)
                    )

                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text(title)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.white)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 8)
                        Text(badge.uppercased())
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(color)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(color.opacity(0.12))
                            .clipShape(Capsule())
                    }

                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.58))
                        .lineSpacing(2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white.opacity(0.35))
                    .padding(.top, 2)
            }
            .padding(.vertical, 6)
        }
        .buttonStyle(.plain)
    }

    private func actionRow(_ label: String, icon: String) -> some View {
        HStack {
            Image(systemName: icon)
                .font(.system(size: 13))
                .foregroundColor(.shGreenBright)
            Text(label)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 11))
                .foregroundColor(.white.opacity(0.45))
        }
        .padding(.vertical, 6)
    }
}

#Preview {
    OperationsHomeView()
        .environmentObject(AppState())
}
