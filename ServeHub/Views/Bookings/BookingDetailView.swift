import SwiftUI

struct BookingDetailView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss

    let booking: BookingRecord

    @State private var composeMessage = ""
    @State private var isSending = false
    @State private var errorMessage: String?
    @State private var isUpdatingPayment = false
    @StateObject private var liveUpdates = BookingLiveUpdateManager()

    private var payment: PaymentRecord? {
        appState.bookingPayments[booking.id]
    }

    private var dispute: DisputeRecord? {
        appState.bookingDisputes[booking.id]
    }

    private var events: [BookingEventRecord] {
        appState.bookingEvents[booking.id] ?? []
    }

    private var messages: [ChatMessageRecord] {
        appState.bookingMessages[booking.id] ?? []
    }

    private var canManagePayment: Bool {
        appState.currentUserRole == .admin || appState.currentUserRole == .support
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

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 14) {
                        summaryCard
                        paymentCard
                        disputeCard
                        timelineCard
                        chatCard
                        Spacer().frame(height: 30)
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Booking #\(booking.id)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { dismiss() }
                        .foregroundColor(.white.opacity(0.9))
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
            .task {
                await appState.loadPaymentForBooking(booking.id)
                await appState.loadDisputes()
                await appState.loadBookingEvents(booking.id)
                await appState.loadBookingMessages(booking.id)
            }
            .onAppear {
                liveUpdates.start(channel: "detail-\(booking.id)") {
                    await appState.loadPaymentForBooking(booking.id)
                    await appState.loadBookingEvents(booking.id)
                    await appState.loadBookingMessages(booking.id)
                }
            }
            .onDisappear {
                liveUpdates.stopAll()
            }
        }
    }

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(booking.serviceName)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(.white)
                Spacer()
                Text(booking.status.displayLabel)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.shGreenBright)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.shGreenBright.opacity(0.14))
                    .clipShape(Capsule())
            }
            row("Provider", booking.providerName)
            row("When", ServeHubDate.dateTime.string(from: booking.scheduledFor))
            row("Address", booking.address)
            row("Total", ServeHubFormatting.currencyString(from: booking.quotedPrice))
        }
        .modifier(CardStyle())
    }

    private var paymentCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Payment")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.white.opacity(0.8))
            if let payment {
                row("Status", payment.status.label)
                row("Reference", payment.reference)
                row("Updated", ServeHubDate.dateTime.string(from: payment.updatedAt))
            } else {
                Text("No payment record available yet.")
                    .font(.system(size: 13))
                    .foregroundColor(.white.opacity(0.6))
            }

            if canManagePayment, let payment {
                HStack(spacing: 8) {
                    if payment.status == .authorized {
                        actionButton(
                            title: "Capture",
                            color: .shGreenBright,
                            loading: isUpdatingPayment
                        ) {
                            runPaymentAction {
                                try await appState.capturePaymentForBooking(booking.id)
                            }
                        }
                    }

                    if payment.status == .captured || payment.status == .authorized {
                        actionButton(
                            title: "Refund",
                            color: .shRed,
                            loading: isUpdatingPayment
                        ) {
                            runPaymentAction {
                                try await appState.refundPaymentForBooking(booking.id)
                            }
                        }
                    }
                }
            }
        }
        .modifier(CardStyle())
    }

    private var disputeCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Dispute")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.white.opacity(0.8))
            if let dispute {
                row("Status", dispute.status.label)
                row("Reason", dispute.reason)
                row("Updated", formatDate(dispute.updatedAt))
            } else {
                Text("No dispute filed for this booking.")
                    .font(.system(size: 13))
                    .foregroundColor(.white.opacity(0.6))
            }
        }
        .modifier(CardStyle())
    }

    private var timelineCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Timeline")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.white.opacity(0.8))
            if events.isEmpty {
                Text("No timeline events yet.")
                    .font(.system(size: 13))
                    .foregroundColor(.white.opacity(0.6))
            } else {
                ForEach(events.prefix(4)) { event in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(event.eventType.replacingOccurrences(of: "_", with: " "))
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                        Text(event.detail)
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.7))
                        Text(ServeHubDate.dateTime.string(from: event.occurredAt))
                            .font(.system(size: 10))
                            .foregroundColor(.white.opacity(0.45))
                    }
                    .padding(10)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
        }
        .modifier(CardStyle())
    }

    private var chatCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Chat")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.white.opacity(0.8))
            if messages.isEmpty {
                Text("No messages yet.")
                    .font(.system(size: 13))
                    .foregroundColor(.white.opacity(0.6))
            } else {
                ForEach(messages.suffix(4)) { message in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(message.senderName)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.shGreenBright)
                        Text(message.content)
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.85))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.shRed)
            }

            HStack(spacing: 8) {
                TextField("Send a message...", text: $composeMessage)
                    .font(.system(size: 13))
                    .foregroundColor(.white)
                    .tint(.shGreenBright)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(Color.white.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                Button {
                    sendMessage()
                } label: {
                    if isSending {
                        ProgressView()
                            .tint(.white)
                            .frame(width: 38, height: 38)
                    } else {
                        Image(systemName: "paperplane.fill")
                            .font(.system(size: 14))
                            .foregroundColor(.white)
                            .frame(width: 38, height: 38)
                    }
                }
                .background(canSend ? Color.shGreen : Color.shGreen.opacity(0.35))
                .clipShape(Circle())
                .disabled(!canSend || isSending)
            }
        }
        .modifier(CardStyle())
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white.opacity(0.5))
            Spacer()
            Text(value)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white.opacity(0.9))
                .multilineTextAlignment(.trailing)
        }
    }

    private var canSend: Bool {
        !composeMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func sendMessage() {
        errorMessage = nil
        isSending = true
        let draft = composeMessage
        Task { @MainActor in
            do {
                try await appState.sendBookingMessage(booking.id, content: draft)
                composeMessage = ""
                await appState.loadBookingMessages(booking.id)
            } catch {
                errorMessage = error.localizedDescription
            }
            isSending = false
        }
    }

    private func actionButton(title: String, color: Color, loading: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if loading {
                    ProgressView()
                        .tint(.white)
                }
                Text(title)
                    .font(.system(size: 12, weight: .bold))
            }
            .foregroundColor(color)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(color.opacity(0.14))
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(loading)
    }

    private func runPaymentAction(_ action: @escaping () async throws -> Void) {
        errorMessage = nil
        isUpdatingPayment = true
        Task { @MainActor in
            do {
                try await action()
                await appState.loadPaymentForBooking(booking.id)
            } catch {
                errorMessage = error.localizedDescription
            }
            isUpdatingPayment = false
        }
    }

    private func formatDate(_ value: String) -> String {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let parsed = f.date(from: value) ?? ISO8601DateFormatter().date(from: value)
        guard let parsed else { return value }
        return ServeHubDate.dateTime.string(from: parsed)
    }
}

private struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(Color.white.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color.white.opacity(0.10), lineWidth: 1)
            )
    }
}

#Preview {
    BookingDetailView(
        booking: BookingRecord(
            id: 1,
            status: .accepted,
            customerId: 1,
            customerName: "Customer",
            providerId: 2,
            providerName: "Provider",
            serviceOfferingId: 11,
            serviceName: "Deep Clean",
            estimatedDurationMinutes: 90,
            scheduledFor: Date(),
            address: "Johannesburg",
            notes: nil,
            quotedPrice: 500,
            cancelledReason: nil,
            createdAt: nil
        )
    )
    .environmentObject(AppState())
}
