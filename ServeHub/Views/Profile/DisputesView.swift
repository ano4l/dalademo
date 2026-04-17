import SwiftUI

struct DisputesView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss

    let initialBookingId: Int?

    @State private var activeFilter: DisputeStatusFilter = .all
    @State private var isRefreshing = false
    @State private var selectedDispute: DisputeRecord?

    private var disputes: [DisputeRecord] {
        appState.bookingDisputes.values.sorted { lhs, rhs in
            parseDate(rhs.updatedAt) < parseDate(lhs.updatedAt)
        }
    }

    private var visibleDisputes: [DisputeRecord] {
        switch activeFilter {
        case .all:
            return disputes
        case .open:
            return disputes.filter { $0.status == .open || $0.status == .inReview }
        case .resolved:
            return disputes.filter { $0.status == .resolved || $0.status == .closed }
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [Color(hex: "0A0E0B"), Color(hex: "0D1A10"), Color(hex: "0A0E0B")],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                FloatingOrbs()

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 14) {
                        filterTabs
                            .padding(.top, 12)

                        if visibleDisputes.isEmpty {
                            emptyState
                        } else {
                            ForEach(visibleDisputes) { dispute in
                                Button {
                                    selectedDispute = dispute
                                } label: {
                                    disputeCard(dispute)
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        Spacer().frame(height: 70)
                    }
                    .padding(.horizontal, 16)
                }
            }
            .navigationTitle("Disputes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { dismiss() }
                        .foregroundColor(.white.opacity(0.9))
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        refreshDisputes()
                    } label: {
                        if isRefreshing {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Image(systemName: "arrow.clockwise")
                                .foregroundColor(.white.opacity(0.85))
                        }
                    }
                    .disabled(isRefreshing)
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
            .sheet(item: $selectedDispute) { dispute in
                disputeDetailSheet(dispute)
            }
            .task {
                if appState.bookingDisputes.isEmpty {
                    await appState.loadDisputes()
                }
                applyInitialBookingSelectionIfNeeded()
            }
        }
    }

    private var filterTabs: some View {
        HStack(spacing: 8) {
            ForEach(DisputeStatusFilter.allCases, id: \.self) { filter in
                Button {
                    activeFilter = filter
                } label: {
                    Text(filter.label)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(activeFilter == filter ? .shText : .white.opacity(0.65))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(activeFilter == filter ? Color.white.opacity(0.92) : Color.white.opacity(0.08))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("No disputes found")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.white)
            Text("Filed disputes for your bookings will appear here with live status updates.")
                .font(.system(size: 14))
                .foregroundColor(.white.opacity(0.58))
                .lineSpacing(3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(Color.white.opacity(0.07))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.white.opacity(0.10), lineWidth: 1)
        )
    }

    private func disputeCard(_ dispute: DisputeRecord) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Booking #\(dispute.bookingId)")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white)
                Spacer()
                Text(dispute.status.label)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(statusColor(dispute.status))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(statusColor(dispute.status).opacity(0.15))
                    .clipShape(Capsule())
            }

            Text(dispute.reason)
                .font(.system(size: 14))
                .foregroundColor(.white.opacity(0.84))
                .lineSpacing(4)

            if let resolutionNotes = dispute.resolutionNotes, !resolutionNotes.isEmpty {
                Text("Resolution: \(resolutionNotes)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.shGreenBright)
                    .lineSpacing(3)
            }

            HStack {
                Text("Opened by \(dispute.openedByName)")
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.45))
                Spacer()
                Text(formatDate(dispute.updatedAt))
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.40))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.white.opacity(0.07))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.white.opacity(0.10), lineWidth: 1)
        )
    }

    private func refreshDisputes() {
        isRefreshing = true
        Task { @MainActor in
            await appState.loadDisputes()
            applyInitialBookingSelectionIfNeeded()
            isRefreshing = false
        }
    }

    @ViewBuilder
    private func disputeDetailSheet(_ dispute: DisputeRecord) -> some View {
        ZStack {
            Color(hex: "0A0E0B").ignoresSafeArea()

            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Dispute #\(dispute.id)")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                    Spacer()
                    Text(dispute.status.label)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(statusColor(dispute.status))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(statusColor(dispute.status).opacity(0.15))
                        .clipShape(Capsule())
                }

                detailRow(label: "Booking", value: "#\(dispute.bookingId)")
                detailRow(label: "Opened by", value: dispute.openedByName)
                detailRow(label: "Created", value: formatDate(dispute.createdAt))
                detailRow(label: "Updated", value: formatDate(dispute.updatedAt))
                if let resolver = dispute.resolvedByName, !resolver.isEmpty {
                    detailRow(label: "Resolved by", value: resolver)
                }
                if let resolutionType = dispute.resolutionType, !resolutionType.isEmpty {
                    detailRow(label: "Resolution", value: resolutionType.replacingOccurrences(of: "_", with: " "))
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Reason")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white.opacity(0.6))
                    Text(dispute.reason)
                        .font(.system(size: 14))
                        .foregroundColor(.white.opacity(0.85))
                        .lineSpacing(3)
                }
                .padding(14)
                .background(Color.white.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 14))

                if let notes = dispute.resolutionNotes, !notes.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Resolution Notes")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white.opacity(0.6))
                        Text(notes)
                            .font(.system(size: 14))
                            .foregroundColor(.shGreenBright)
                            .lineSpacing(3)
                    }
                    .padding(14)
                    .background(Color.shGreenBright.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }

                Spacer()
            }
            .padding(20)
        }
        .presentationDetents([.medium, .large])
    }

    private func detailRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white.opacity(0.55))
            Spacer()
            Text(value)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white.opacity(0.9))
        }
    }

    private func applyInitialBookingSelectionIfNeeded() {
        guard let initialBookingId else {
            return
        }
        activeFilter = .all
        selectedDispute = appState.bookingDisputes[initialBookingId]
    }

    private func statusColor(_ status: DisputeStatusRecord) -> Color {
        switch status {
        case .open:
            return .shAmber
        case .inReview:
            return .shBlue
        case .resolved, .closed:
            return .shGreenBright
        }
    }

    private func parseDate(_ value: String) -> Date {
        if let date = ISO8601DateFormatter.withFractionalSeconds.date(from: value)
            ?? ISO8601DateFormatter.internet.date(from: value) {
            return date
        }
        return .distantPast
    }

    private func formatDate(_ value: String) -> String {
        let date = parseDate(value)
        guard date != .distantPast else {
            return value
        }
        return ServeHubDate.dateTime.string(from: date)
    }
}

private enum DisputeStatusFilter: CaseIterable {
    case all
    case open
    case resolved

    var label: String {
        switch self {
        case .all: return "All"
        case .open: return "Open"
        case .resolved: return "Resolved"
        }
    }
}

private extension ISO8601DateFormatter {
    static let withFractionalSeconds: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter
    }()

    static let internet: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter
    }()
}

#Preview {
    DisputesView(initialBookingId: nil)
        .environmentObject(AppState())
}
