import SwiftUI

struct NotificationDropdown: View {
    @EnvironmentObject private var appState: AppState
    @Binding var isPresented: Bool

    private var displayedNotifications: [NotificationRecord] {
        Array(appState.notifications.prefix(8))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Notifications")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.shText)
                Spacer()
                if appState.unreadNotificationCount > 0 {
                    Button("Mark all read") {
                        Task { @MainActor in
                            await appState.markAllNotificationsRead()
                        }
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.shGreen)
                }
                Button { isPresented = false } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.shText3)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            Divider().background(Color.shBorder)

            if displayedNotifications.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("No notifications yet")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.shText)
                    Text("Booking, payment, and dispute updates will show up here.")
                        .font(.system(size: 12))
                        .foregroundColor(.shText2)
                        .lineSpacing(2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
            } else {
                ForEach(displayedNotifications) { notification in
                    notificationRow(notification)
                    if notification.id != displayedNotifications.last?.id {
                        Divider().background(Color.shBorder).padding(.leading, 64)
                    }
                }
            }

            Divider().background(Color.shBorder)

            Button {
                appState.selectedTab = .bookings
                isPresented = false
            } label: {
                Text("Open bookings")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.shGreen)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.15), radius: 20, y: 8)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.shBorder, lineWidth: 1)
        )
    }

    private func iconForNotificationType(_ type: String) -> String {
        switch type.uppercased() {
        case "BOOKING":
            return "calendar"
        case "PAYMENT":
            return "creditcard"
        case "DISPUTE":
            return "shield.lefthalf.filled"
        case "CHAT", "MESSAGE":
            return "bubble.left"
        default:
            return "bell"
        }
    }

    private func colorForNotificationType(_ type: String) -> Color {
        switch type.uppercased() {
        case "BOOKING":
            return .shBlue
        case "PAYMENT":
            return .shGreen
        case "DISPUTE":
            return .shAmber
        case "CHAT", "MESSAGE":
            return .shPurple
        default:
            return .shText3
        }
    }

    private func formatRelative(_ isoDate: String) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = formatter.date(from: isoDate)
            ?? ISO8601DateFormatter().date(from: isoDate) {
            return RelativeDateTimeFormatter().localizedString(for: date, relativeTo: Date())
        }
        return isoDate
    }

    private func notificationRow(_ notification: NotificationRecord) -> some View {
        Button {
            Task { @MainActor in
                await appState.markNotificationRead(notification.id)
                appState.handleNotificationTap(notification)
                isPresented = false
            }
        } label: {
            HStack(spacing: 12) {
                Circle()
                    .fill(colorForNotificationType(notification.type).opacity(notification.read ? 0.75 : 1))
                    .frame(width: 36, height: 36)
                    .overlay(
                        Image(systemName: iconForNotificationType(notification.type))
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                    )

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(notification.title)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.shText)
                            .lineLimit(1)
                        if !notification.read {
                            Circle()
                                .fill(Color.shGreen)
                                .frame(width: 7, height: 7)
                        }
                    }

                    Text(notification.message)
                        .font(.system(size: 11))
                        .foregroundColor(.shText2)
                        .lineLimit(2)

                    Text(formatRelative(notification.createdAt))
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.shText3)
                }

                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(notification.read ? Color.clear : Color.shGreen.opacity(0.06))
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    NotificationDropdown(isPresented: .constant(true))
        .environmentObject(AppState())
        .padding()
        .background(Color.shBg)
}
