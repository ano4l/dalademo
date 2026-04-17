import SwiftUI

struct BookingsView: View {
    @EnvironmentObject private var appState: AppState

    @State private var activeFilter = "All"
    @State private var showReviewSheet = false
    @State private var selectedReviewBooking: BookingRecord?
    @State private var reviewRating = 0
    @State private var reviewText = ""
    @State private var reviewError: String?
    @State private var isSubmittingReview = false
    @State private var actionError: String?
    @State private var inFlightActionBookingID: Int?
    @State private var showRescheduleSheet = false
    @State private var selectedRescheduleBooking: BookingRecord?
    @State private var rescheduleDate = Date().addingTimeInterval(7200)
    @State private var rescheduleReason = ""
    @State private var rescheduleError: String?
    @State private var isSubmittingReschedule = false
    @State private var inFlightPaymentBookingID: Int?
    @State private var showDisputeSheet = false
    @State private var selectedDisputeBooking: BookingRecord?
    @State private var disputeReason = ""
    @State private var disputeError: String?
    @State private var isSubmittingDispute = false
    @State private var showDisputesCenter = false
    @State private var disputeFocusBookingId: Int?
    @State private var showTimelineSheet = false
    @State private var selectedTimelineBooking: BookingRecord?
    @State private var isLoadingTimeline = false
    @State private var showChatSheet = false
    @State private var selectedChatBooking: BookingRecord?
    @State private var isLoadingChat = false
    @State private var chatMessageDraft = ""
    @State private var chatError: String?
    @State private var isSendingChatMessage = false
    @State private var inFlightProviderActionBookingID: Int?
    @State private var showBookingDetail = false
    @State private var selectedBookingDetail: BookingRecord?
    @StateObject private var liveUpdates = BookingLiveUpdateManager()

    private let filters = ["All", "Upcoming", "Past"]

    private var visibleUpcoming: [BookingRecord] {
        appState.upcomingBookings
    }

    private var visiblePast: [BookingRecord] {
        appState.pastBookings
    }

    private var requestedCount: Int {
        appState.bookings.filter { $0.status == .requested }.count
    }

    private var inProgressCount: Int {
        appState.bookings.filter { $0.status == .inProgress }.count
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "0A0E0B"), Color(hex: "0D1A10"), Color(hex: "0A0E0B")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            FloatingOrbs()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 20) {
                    heroCard
                        .padding(.top, 16)

                    filterTabs

                    if activeFilter != "Past" {
                        sectionLabel("Upcoming")
                        if let actionError {
                            emptyCard(title: "Action failed", subtitle: actionError)
                        }
                        if visibleUpcoming.isEmpty {
                            emptyCard(
                                title: appState.isLoadingBookings ? "Loading bookings..." : "No upcoming bookings",
                                subtitle: "When you request a booking from a provider, it will appear here."
                            )
                        } else {
                            ForEach(visibleUpcoming) { booking in
                                upcomingBooking(booking)
                            }
                        }
                    }

                    if activeFilter != "Upcoming" {
                        sectionLabel("Past")
                        if visiblePast.isEmpty {
                            emptyCard(title: "No past bookings yet", subtitle: "Completed and cancelled bookings will show up here.")
                        } else {
                            ForEach(visiblePast) { booking in
                                pastBooking(booking)
                            }
                        }
                    }

                    Spacer().frame(height: 120)
                }
                .padding(.horizontal, 16)
            }
        }
        .sheet(isPresented: $showReviewSheet) {
            reviewSheet
        }
        .sheet(isPresented: $showRescheduleSheet) {
            rescheduleSheet
        }
        .sheet(isPresented: $showDisputeSheet) {
            disputeSheet
        }
        .sheet(isPresented: $showDisputesCenter) {
            DisputesView(initialBookingId: disputeFocusBookingId)
                .environmentObject(appState)
        }
        .sheet(isPresented: $showTimelineSheet) {
            timelineSheet
        }
        .sheet(isPresented: $showChatSheet) {
            chatSheet
        }
        .sheet(isPresented: $showBookingDetail) {
            if let selectedBookingDetail {
                BookingDetailView(booking: selectedBookingDetail)
                    .environmentObject(appState)
            }
        }
        .task {
            if appState.bookings.isEmpty {
                await appState.reloadBookings()
            }
            await appState.loadDisputes()
            for booking in appState.upcomingBookings {
                await appState.loadPaymentForBooking(booking.id)
            }
            handleFocusedBookingNavigation()
        }
        .onChange(of: appState.focusedBookingID) { _, _ in
            handleFocusedBookingNavigation()
        }
    }

    private var reviewSheet: some View {
        ZStack {
            Color(hex: "0A0E0B").ignoresSafeArea()

            VStack(spacing: 20) {
                HStack {
                    Text("Leave a Review")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                    Spacer()
                    Button {
                        closeReviewSheet()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.white.opacity(0.5))
                            .frame(width: 32, height: 32)
                            .background(Color.white.opacity(0.1))
                            .clipShape(Circle())
                    }
                }

                if let selectedReviewBooking {
                    Text(selectedReviewBooking.serviceName)
                        .font(.system(size: 14))
                        .foregroundColor(.white.opacity(0.6))
                }

                HStack(spacing: 8) {
                    ForEach(1 ... 5, id: \.self) { index in
                        Button {
                            reviewRating = index
                        } label: {
                            Image(systemName: index <= reviewRating ? "star.fill" : "star")
                                .font(.system(size: 32))
                                .foregroundColor(.shStar)
                        }
                    }
                }
                .padding(.vertical, 8)

                TextField("Share your experience...", text: $reviewText, axis: .vertical)
                    .font(.system(size: 15))
                    .foregroundColor(.white)
                    .tint(.shGreenBright)
                    .lineLimit(4 ... 8)
                    .padding(16)
                    .background(Color.white.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color.white.opacity(0.10), lineWidth: 1)
                    )

                if let reviewError {
                    Text(reviewError)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.shRed)
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.shRed.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }

                Button {
                    submitReview()
                } label: {
                    HStack(spacing: 8) {
                        if isSubmittingReview {
                            ProgressView()
                                .tint(.white)
                        }
                        Text(isSubmittingReview ? "Submitting..." : "Submit Review")
                            .font(.system(size: 17, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(reviewRating > 0 ? Color.shGreen : Color.shGreen.opacity(0.4))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .disabled(reviewRating == 0 || isSubmittingReview || selectedReviewBooking == nil)

                Spacer()
            }
            .padding(20)
        }
        .presentationDetents([.medium])
    }

    private var timelineSheet: some View {
        ZStack {
            Color(hex: "0A0E0B").ignoresSafeArea()

            VStack(spacing: 16) {
                HStack {
                    Text("Booking Timeline")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                    Spacer()
                    Button {
                        closeTimelineSheet()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.white.opacity(0.5))
                            .frame(width: 32, height: 32)
                            .background(Color.white.opacity(0.1))
                            .clipShape(Circle())
                    }
                }

                if let selectedTimelineBooking {
                    Text("Booking #\(selectedTimelineBooking.id) · \(selectedTimelineBooking.serviceName)")
                        .font(.system(size: 13))
                        .foregroundColor(.white.opacity(0.55))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if isLoadingTimeline {
                    ProgressView("Loading events...")
                        .tint(.white)
                        .foregroundColor(.white.opacity(0.7))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 10)
                } else {
                    let events = appState.bookingEvents[selectedTimelineBooking?.id ?? -1] ?? []
                    if events.isEmpty {
                        Text("No event history is available yet for this booking.")
                            .font(.system(size: 14))
                            .foregroundColor(.white.opacity(0.6))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 8)
                    } else {
                        ScrollView(.vertical, showsIndicators: false) {
                            VStack(spacing: 12) {
                                ForEach(events) { event in
                                    timelineEventCard(event)
                                }
                            }
                        }
                    }
                }

                Spacer()
            }
            .padding(20)
        }
        .presentationDetents([.medium, .large])
    }

    private var chatSheet: some View {
        ZStack {
            Color(hex: "0A0E0B").ignoresSafeArea()

            VStack(spacing: 14) {
                HStack {
                    Text("Booking Chat")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                    Spacer()
                    Button {
                        closeChatSheet()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.white.opacity(0.5))
                            .frame(width: 32, height: 32)
                            .background(Color.white.opacity(0.1))
                            .clipShape(Circle())
                    }
                }

                if let selectedChatBooking {
                    Text("Booking #\(selectedChatBooking.id) · \(selectedChatBooking.providerName)")
                        .font(.system(size: 13))
                        .foregroundColor(.white.opacity(0.55))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Group {
                    if isLoadingChat {
                        ProgressView("Loading messages...")
                            .tint(.white)
                            .foregroundColor(.white.opacity(0.7))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 8)
                    } else {
                        let messages = appState.bookingMessages[selectedChatBooking?.id ?? -1] ?? []
                        if messages.isEmpty {
                            Text("No messages yet. Start the conversation with your provider.")
                                .font(.system(size: 14))
                                .foregroundColor(.white.opacity(0.6))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.top, 8)
                        } else {
                            ScrollView(.vertical, showsIndicators: false) {
                                VStack(spacing: 10) {
                                    ForEach(messages) { message in
                                        chatBubble(message)
                                    }
                                }
                            }
                        }
                    }
                }
                .frame(maxHeight: .infinity)

                if let chatError {
                    Text(chatError)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.shRed)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                HStack(spacing: 8) {
                    TextField("Type a message...", text: $chatMessageDraft, axis: .vertical)
                        .font(.system(size: 14))
                        .foregroundColor(.white)
                        .tint(.shGreenBright)
                        .lineLimit(1 ... 4)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color.white.opacity(0.10))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.white.opacity(0.15), lineWidth: 1)
                        )

                    Button {
                        sendChatMessage()
                    } label: {
                        if isSendingChatMessage {
                            ProgressView()
                                .tint(.white)
                                .frame(width: 42, height: 42)
                        } else {
                            Image(systemName: "paperplane.fill")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 42, height: 42)
                        }
                    }
                    .background(canSendChatMessage ? Color.shGreen : Color.shGreen.opacity(0.35))
                    .clipShape(Circle())
                    .disabled(!canSendChatMessage || isSendingChatMessage || selectedChatBooking == nil)
                }
            }
            .padding(20)
        }
        .presentationDetents([.medium, .large])
        .onAppear {
            startChatPolling()
        }
        .onDisappear {
            stopChatPolling()
        }
    }

    private var rescheduleSheet: some View {
        ZStack {
            Color(hex: "0A0E0B").ignoresSafeArea()

            VStack(spacing: 20) {
                HStack {
                    Text("Reschedule Booking")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                    Spacer()
                    Button {
                        closeRescheduleSheet()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.white.opacity(0.5))
                            .frame(width: 32, height: 32)
                            .background(Color.white.opacity(0.1))
                            .clipShape(Circle())
                    }
                }

                if let selectedRescheduleBooking {
                    Text(selectedRescheduleBooking.serviceName)
                        .font(.system(size: 14))
                        .foregroundColor(.white.opacity(0.6))
                }

                DatePicker(
                    "New date and time",
                    selection: $rescheduleDate,
                    in: Date().addingTimeInterval(3600)...,
                    displayedComponents: [.date, .hourAndMinute]
                )
                .datePickerStyle(.graphical)
                .tint(.shGreenBright)
                .colorScheme(.dark)
                .padding(12)
                .background(Color.white.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 14))

                TextField("Reason (optional)", text: $rescheduleReason, axis: .vertical)
                    .font(.system(size: 15))
                    .foregroundColor(.white)
                    .tint(.shGreenBright)
                    .lineLimit(2 ... 5)
                    .padding(16)
                    .background(Color.white.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color.white.opacity(0.10), lineWidth: 1)
                    )

                if let rescheduleError {
                    Text(rescheduleError)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.shRed)
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.shRed.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }

                Button {
                    submitReschedule()
                } label: {
                    HStack(spacing: 8) {
                        if isSubmittingReschedule {
                            ProgressView()
                                .tint(.white)
                        }
                        Text(isSubmittingReschedule ? "Updating..." : "Confirm Reschedule")
                            .font(.system(size: 17, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(isSubmittingReschedule ? Color.shGreen.opacity(0.4) : Color.shGreen)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .disabled(isSubmittingReschedule || selectedRescheduleBooking == nil)

                Spacer()
            }
            .padding(20)
        }
        .presentationDetents([.large])
    }

    private var disputeSheet: some View {
        ZStack {
            Color(hex: "0A0E0B").ignoresSafeArea()

            VStack(spacing: 20) {
                HStack {
                    Text("File Dispute")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                    Spacer()
                    Button {
                        closeDisputeSheet()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.white.opacity(0.5))
                            .frame(width: 32, height: 32)
                            .background(Color.white.opacity(0.1))
                            .clipShape(Circle())
                    }
                }

                if let selectedDisputeBooking {
                    Text("Booking #\(selectedDisputeBooking.id) · \(selectedDisputeBooking.serviceName)")
                        .font(.system(size: 14))
                        .foregroundColor(.white.opacity(0.6))
                }

                TextField("Describe the issue in detail...", text: $disputeReason, axis: .vertical)
                    .font(.system(size: 15))
                    .foregroundColor(.white)
                    .tint(.shGreenBright)
                    .lineLimit(4 ... 10)
                    .padding(16)
                    .background(Color.white.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color.white.opacity(0.10), lineWidth: 1)
                    )

                if let disputeError {
                    Text(disputeError)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.shRed)
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.shRed.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }

                Button {
                    submitDispute()
                } label: {
                    HStack(spacing: 8) {
                        if isSubmittingDispute {
                            ProgressView()
                                .tint(.white)
                        }
                        Text(isSubmittingDispute ? "Submitting..." : "Submit Dispute")
                            .font(.system(size: 17, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(isSubmittingDispute ? Color.shGreen.opacity(0.4) : Color.shGreen)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .disabled(isSubmittingDispute || selectedDisputeBooking == nil)

                Spacer()
            }
            .padding(20)
        }
        .presentationDetents([.medium])
    }

    private var heroCard: some View {
        VStack(spacing: 16) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [.shGreenBright, .shGreen],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 56, height: 56)

                    Text(appState.customerInitials)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(appState.customerProfile?.fullName ?? appState.userName.ifBlank("ServeHub Customer"))
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white)

                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 10))
                            .foregroundColor(appState.isUsingDemoExperience ? .shAmber : .shGreenBright)
                        Text(appState.currentAccountModeLabel)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(appState.isUsingDemoExperience ? .shAmber : .shGreenBright)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(
                        (appState.isUsingDemoExperience ? Color.shAmber : Color.shGreenBright).opacity(0.15)
                    )
                    .clipShape(Capsule())
                }

                Spacer()
            }

            HStack(spacing: 12) {
                statCard(value: "\(appState.upcomingBookings.count)", label: "Upcoming", color: .shGreenBright)
                statCard(value: "\(visiblePast.count)", label: "Past", color: .shAmber)
                statCard(
                    value: tertiaryMetric.value,
                    label: tertiaryMetric.label,
                    color: tertiaryMetric.color
                )
            }
        }
        .padding(18)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(
            RoundedRectangle(cornerRadius: 22)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
    }

    private var totalSpend: Decimal {
        visiblePast.reduce(0) { partial, booking in
            partial + booking.quotedPrice
        }
    }

    private var tertiaryMetric: (value: String, label: String, color: Color) {
        switch appState.currentUserRole {
        case .customer:
            return (ServeHubFormatting.currencyString(from: totalSpend), "Total Spent", .white)
        case .provider:
            return ("\(requestedCount + inProgressCount)", "Active Queue", .white)
        case .admin, .support:
            return ("\(appState.bookingDisputes.count)", "Open Cases", .shRed)
        }
    }

    private func statCard(value: String, label: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(color)
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.white.opacity(0.5))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    private var filterTabs: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(filters, id: \.self) { filter in
                    Button {
                        activeFilter = filter
                    } label: {
                        Text(filter)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(activeFilter == filter ? .white : .white.opacity(0.5))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(
                                activeFilter == filter
                                ? LinearGradient(colors: [.shGreen, .shGreenBright], startPoint: .leading, endPoint: .trailing)
                                : LinearGradient(colors: [Color.white.opacity(0.06)], startPoint: .leading, endPoint: .trailing)
                            )
                            .clipShape(Capsule())
                            .overlay(
                                Capsule().stroke(
                                    activeFilter == filter ? Color.clear : Color.white.opacity(0.10),
                                    lineWidth: 1
                                )
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func sectionLabel(_ text: String) -> some View {
        HStack {
            Text(text)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.white.opacity(0.4))
                .tracking(1)
                .textCase(.uppercase)
            Spacer()
        }
    }

    private func upcomingBooking(_ booking: BookingRecord) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(booking.serviceName)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)

                Spacer()

                Text(booking.status.displayLabel)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(statusColor(for: booking.status))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(statusColor(for: booking.status).opacity(0.15))
                    .clipShape(Capsule())
            }

            Text(booking.providerName)
                .font(.system(size: 13))
                .foregroundColor(.white.opacity(0.6))

            HStack(spacing: 8) {
                chipLabel(icon: "calendar", text: ServeHubDate.shortDate.string(from: booking.scheduledFor))
                chipLabel(icon: "clock", text: ServeHubDate.time.string(from: booking.scheduledFor))
                if let duration = booking.estimatedDurationMinutes {
                    chipLabel(icon: "timer", text: "\(duration) min")
                }
            }

            HStack(spacing: 6) {
                Image(systemName: "mappin")
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.4))
                Text(booking.address)
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.5))
            }

            Divider().background(Color.white.opacity(0.08))

            HStack {
                Text("Booking #\(booking.id)")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white.opacity(0.3))

                Spacer()

                Text(ServeHubFormatting.currencyString(from: booking.quotedPrice))
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.shGreenBright)
            }

            Button {
                openTimeline(for: booking)
            } label: {
                Text("View Timeline")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.white.opacity(0.75))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.10))
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)

            Button {
                openChat(for: booking)
            } label: {
                Text("Open Chat")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.white.opacity(0.75))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.10))
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)

            Button {
                openBookingDetail(booking)
            } label: {
                Text("Open Details")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.white.opacity(0.75))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.10))
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)

            if let payment = appState.bookingPayments[booking.id] {
                HStack(spacing: 8) {
                    Text("Payment")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white.opacity(0.5))
                    Text(payment.status.label)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(paymentStatusColor(payment.status))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(paymentStatusColor(payment.status).opacity(0.15))
                        .clipShape(Capsule())
                }
            }

            if booking.status == .requested || booking.status == .accepted {
                HStack(spacing: 8) {
                    if let dispute = appState.bookingDisputes[booking.id] {
                        Button {
                            openDisputeCenter(for: booking.id)
                        } label: {
                            Text("Dispute: \(dispute.status.label)")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.shAmber)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(Color.shAmber.opacity(0.14))
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    if shouldShowAuthorizePayment(for: booking) {
                        Button {
                            authorizePayment(booking)
                        } label: {
                            HStack(spacing: 8) {
                                if inFlightPaymentBookingID == booking.id {
                                    ProgressView()
                                        .tint(.white)
                                }
                                Text(inFlightPaymentBookingID == booking.id ? "Authorizing..." : "Authorize Payment")
                                    .font(.system(size: 12, weight: .bold))
                            }
                            .foregroundColor(.shGreenBright)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color.shGreenBright.opacity(0.14))
                            .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .disabled(inFlightPaymentBookingID == booking.id || inFlightActionBookingID == booking.id)
                    }

                    Button {
                        openReschedule(booking)
                    } label: {
                        Text("Reschedule")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.shBlue)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color.shBlue.opacity(0.16))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(inFlightActionBookingID == booking.id || inFlightPaymentBookingID == booking.id)

                    Button {
                        cancelBooking(booking)
                    } label: {
                        HStack(spacing: 8) {
                            if inFlightActionBookingID == booking.id {
                                ProgressView()
                                    .tint(.white)
                            }
                            Text(inFlightActionBookingID == booking.id ? "Cancelling..." : "Cancel Booking")
                                .font(.system(size: 12, weight: .bold))
                        }
                        .foregroundColor(.shRed)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Color.shRed.opacity(0.14))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(inFlightActionBookingID == booking.id || inFlightPaymentBookingID == booking.id)

                    if canFileDispute(for: booking) && appState.bookingDisputes[booking.id] == nil {
                        Button {
                            openDispute(booking)
                        } label: {
                            Text("File Dispute")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.shAmber)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(Color.shAmber.opacity(0.14))
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if canManageBookingAsProvider {
                providerActionRow(for: booking)
            }
        }
        .padding(16)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.white.opacity(0.10), lineWidth: 1)
        )
    }

    private func chipLabel(icon: String, text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10))
            Text(text)
                .font(.system(size: 11, weight: .medium))
        }
        .foregroundColor(.white.opacity(0.6))
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.white.opacity(0.06))
        .clipShape(Capsule())
    }

    private func pastBooking(_ booking: BookingRecord) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(booking.serviceName)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                    Text(booking.providerName)
                        .font(.system(size: 13))
                        .foregroundColor(.white.opacity(0.5))
                }

                Spacer()

                Text(ServeHubFormatting.currencyString(from: booking.quotedPrice))
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white.opacity(0.7))
            }

            HStack {
                Text(ServeHubDate.shortDate.string(from: booking.scheduledFor))
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.4))

                Spacer()

                Text(booking.status.displayLabel)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(statusColor(for: booking.status))
            }

            Button {
                openTimeline(for: booking)
            } label: {
                Text("View Timeline")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.white.opacity(0.7))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.10))
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)

            Button {
                openChat(for: booking)
            } label: {
                Text("Open Chat")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.white.opacity(0.7))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.10))
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)

            Button {
                openBookingDetail(booking)
            } label: {
                Text("Open Details")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.white.opacity(0.7))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.10))
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)

            HStack(spacing: 8) {
                Button {
                    rebook(booking)
                } label: {
                    HStack(spacing: 8) {
                        if inFlightActionBookingID == booking.id {
                            ProgressView()
                                .tint(.shGreenBright)
                        }
                        Text(inFlightActionBookingID == booking.id ? "Rebooking..." : "Rebook")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.shGreenBright)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Color.shGreenBright.opacity(0.12))
                    .clipShape(Capsule())
                }
                .disabled(inFlightActionBookingID == booking.id)

                if booking.status == .completed || booking.status == .reviewable {
                    Button(action: {
                        selectedReviewBooking = booking
                        showReviewSheet = true
                    }) {
                        Text("Add Review")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white.opacity(0.6))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(Color.white.opacity(0.06))
                            .clipShape(Capsule())
                    }
                }

                if canFileDispute(for: booking) {
                    if let dispute = appState.bookingDisputes[booking.id] {
                        Button {
                            openDisputeCenter(for: booking.id)
                        } label: {
                            Text("Dispute: \(dispute.status.label)")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.shAmber)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 7)
                                .background(Color.shAmber.opacity(0.12))
                                .clipShape(Capsule())
                        }
                    } else {
                        Button {
                            openDispute(booking)
                        } label: {
                            Text("File Dispute")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.shAmber)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 7)
                                .background(Color.shAmber.opacity(0.12))
                                .clipShape(Capsule())
                        }
                    }
                }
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

    private func emptyCard(title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)
            Text(subtitle)
                .font(.system(size: 13))
                .foregroundColor(.white.opacity(0.55))
                .lineSpacing(3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    private func statusColor(for status: BookingStatusValue) -> Color {
        switch status {
        case .accepted, .inProgress:
            return .shGreenBright
        case .requested:
            return .shAmber
        case .completed, .reviewable:
            return .shBlue
        case .cancelled, .declined, .expired:
            return .shRed
        }
    }

    private func paymentStatusColor(_ status: PaymentStatusRecord) -> Color {
        switch status {
        case .initiated:
            return .shAmber
        case .authorized:
            return .shBlue
        case .captured:
            return .shGreenBright
        case .failed, .refunded:
            return .shRed
        }
    }

    private func timelineEventCard(_ event: BookingEventRecord) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(normalizedEventTitle(event.eventType))
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white)
                Spacer()
                Text(ServeHubDate.dateTime.string(from: event.occurredAt))
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.45))
            }
            Text(event.detail)
                .font(.system(size: 13))
                .foregroundColor(.white.opacity(0.75))
                .lineSpacing(3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.10), lineWidth: 1)
        )
    }

    private func normalizedEventTitle(_ type: String) -> String {
        type.replacingOccurrences(of: "_", with: " ")
            .lowercased()
            .split(separator: " ")
            .map { $0.capitalized }
            .joined(separator: " ")
    }

    private func chatBubble(_ message: ChatMessageRecord) -> some View {
        let isMine = message.senderId == appState.customerProfile?.id || message.senderName == appState.userName
        return HStack {
            if isMine { Spacer(minLength: 30) }
            VStack(alignment: .leading, spacing: 4) {
                Text(message.senderName)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(isMine ? .white.opacity(0.75) : .shGreenBright)
                Text(message.content)
                    .font(.system(size: 13))
                    .foregroundColor(.white)
                Text(ServeHubDate.time.string(from: message.sentAt))
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.5))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
            .background(isMine ? Color.shBlue.opacity(0.35) : Color.white.opacity(0.10))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            if !isMine { Spacer(minLength: 30) }
        }
    }

    private var canSendChatMessage: Bool {
        !chatMessageDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func canFileDispute(for booking: BookingRecord) -> Bool {
        switch booking.status {
        case .accepted, .inProgress, .completed, .reviewable:
            return true
        case .requested, .declined, .expired, .cancelled:
            return false
        }
    }

    private var canManageBookingAsProvider: Bool {
        appState.currentUserRole == .provider || appState.currentUserRole == .admin || appState.currentUserRole == .support
    }

    @ViewBuilder
    private func providerActionRow(for booking: BookingRecord) -> some View {
        HStack(spacing: 8) {
            switch booking.status {
            case .requested:
                providerActionButton(
                    title: "Accept",
                    color: .shGreenBright,
                    isLoading: inFlightProviderActionBookingID == booking.id,
                    action: { runProviderAction(booking.id) { try await appState.acceptBooking(booking.id) } }
                )
                providerActionButton(
                    title: "Decline",
                    color: .shRed,
                    isLoading: false,
                    action: {
                        runProviderAction(booking.id) {
                            try await appState.declineBooking(booking.id, reason: "Declined by provider in iOS app.")
                        }
                    }
                )
            case .accepted:
                providerActionButton(
                    title: "Start",
                    color: .shBlue,
                    isLoading: inFlightProviderActionBookingID == booking.id,
                    action: { runProviderAction(booking.id) { try await appState.startBooking(booking.id) } }
                )
            case .inProgress:
                providerActionButton(
                    title: "Complete",
                    color: .shGreenBright,
                    isLoading: inFlightProviderActionBookingID == booking.id,
                    action: { runProviderAction(booking.id) { try await appState.completeBooking(booking.id) } }
                )
            default:
                EmptyView()
            }
        }
    }

    private func providerActionButton(
        title: String,
        color: Color,
        isLoading: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if isLoading {
                    ProgressView()
                        .tint(.white)
                }
                Text(title)
                    .font(.system(size: 12, weight: .bold))
            }
            .foregroundColor(color)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(color.opacity(0.14))
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(isLoading)
    }

    private func closeReviewSheet() {
        showReviewSheet = false
        selectedReviewBooking = nil
        reviewRating = 0
        reviewText = ""
        reviewError = nil
        isSubmittingReview = false
    }

    private func openReschedule(_ booking: BookingRecord) {
        selectedRescheduleBooking = booking
        rescheduleDate = booking.scheduledFor > Date().addingTimeInterval(3600)
            ? booking.scheduledFor
            : Date().addingTimeInterval(7200)
        rescheduleReason = ""
        rescheduleError = nil
        isSubmittingReschedule = false
        showRescheduleSheet = true
    }

    private func closeRescheduleSheet() {
        showRescheduleSheet = false
        selectedRescheduleBooking = nil
        rescheduleReason = ""
        rescheduleError = nil
        isSubmittingReschedule = false
    }

    private func openDispute(_ booking: BookingRecord) {
        selectedDisputeBooking = booking
        disputeReason = ""
        disputeError = nil
        isSubmittingDispute = false
        showDisputeSheet = true
    }

    private func closeDisputeSheet() {
        showDisputeSheet = false
        selectedDisputeBooking = nil
        disputeReason = ""
        disputeError = nil
        isSubmittingDispute = false
    }

    private func openTimeline(for booking: BookingRecord) {
        selectedTimelineBooking = booking
        showTimelineSheet = true
        isLoadingTimeline = true
        Task { @MainActor in
            await appState.loadBookingEvents(booking.id)
            isLoadingTimeline = false
        }
        liveUpdates.start(channel: "timeline-\(booking.id)") {
            await appState.loadBookingEvents(booking.id)
        }
    }

    private func closeTimelineSheet() {
        if let bookingId = selectedTimelineBooking?.id {
            liveUpdates.stop(channel: "timeline-\(bookingId)")
        }
        showTimelineSheet = false
        selectedTimelineBooking = nil
        isLoadingTimeline = false
    }

    private func openBookingDetail(_ booking: BookingRecord) {
        selectedBookingDetail = booking
        showBookingDetail = true
    }

    private func handleFocusedBookingNavigation() {
        guard let focusedBookingID = appState.consumeFocusedBookingID() else {
            return
        }
        if let match = appState.bookings.first(where: { $0.id == focusedBookingID }) {
            openBookingDetail(match)
        } else {
            actionError = "Could not locate booking #\(focusedBookingID) from this account."
        }
    }

    private func openChat(for booking: BookingRecord) {
        selectedChatBooking = booking
        showChatSheet = true
        chatError = nil
        isLoadingChat = true
        Task { @MainActor in
            await appState.loadBookingMessages(booking.id)
            isLoadingChat = false
        }
    }

    private func closeChatSheet() {
        showChatSheet = false
        if let bookingId = selectedChatBooking?.id {
            liveUpdates.stop(channel: "chat-\(bookingId)")
        }
        selectedChatBooking = nil
        chatMessageDraft = ""
        chatError = nil
        isLoadingChat = false
        isSendingChatMessage = false
        stopChatPolling()
    }

    private func openDisputeCenter(for bookingId: Int) {
        disputeFocusBookingId = bookingId
        showDisputesCenter = true
    }

    private func submitReview() {
        guard let booking = selectedReviewBooking else {
            return
        }
        reviewError = nil
        isSubmittingReview = true

        Task { @MainActor in
            do {
                try await appState.submitReview(bookingId: booking.id, rating: reviewRating, comment: reviewText)
                closeReviewSheet()
            } catch {
                reviewError = error.localizedDescription
            }
            isSubmittingReview = false
        }
    }

    private func cancelBooking(_ booking: BookingRecord) {
        actionError = nil
        inFlightActionBookingID = booking.id
        Task { @MainActor in
            do {
                try await appState.cancelBooking(
                    bookingId: booking.id,
                    reason: "Cancelled by customer in iOS app."
                )
            } catch {
                actionError = error.localizedDescription
            }
            inFlightActionBookingID = nil
        }
    }

    private func rebook(_ booking: BookingRecord) {
        actionError = nil
        inFlightActionBookingID = booking.id
        Task { @MainActor in
            do {
                _ = try await appState.rebook(booking: booking)
                appState.selectedTab = .bookings
            } catch {
                actionError = error.localizedDescription
            }
            inFlightActionBookingID = nil
        }
    }

    private func shouldShowAuthorizePayment(for booking: BookingRecord) -> Bool {
        if let payment = appState.bookingPayments[booking.id] {
            return payment.status == .initiated || payment.status == .failed
        }
        return true
    }

    private func authorizePayment(_ booking: BookingRecord) {
        actionError = nil
        inFlightPaymentBookingID = booking.id
        Task { @MainActor in
            do {
                try await appState.authorizePaymentForBooking(booking.id)
            } catch {
                actionError = error.localizedDescription
            }
            inFlightPaymentBookingID = nil
        }
    }

    private func submitReschedule() {
        guard let booking = selectedRescheduleBooking else {
            return
        }
        rescheduleError = nil
        isSubmittingReschedule = true
        inFlightActionBookingID = booking.id

        Task { @MainActor in
            do {
                try await appState.rescheduleBooking(
                    bookingId: booking.id,
                    newScheduledFor: rescheduleDate,
                    reason: rescheduleReason
                )
                closeRescheduleSheet()
            } catch {
                rescheduleError = error.localizedDescription
            }
            isSubmittingReschedule = false
            inFlightActionBookingID = nil
        }
    }

    private func submitDispute() {
        guard let booking = selectedDisputeBooking else {
            return
        }
        disputeError = nil
        isSubmittingDispute = true

        Task { @MainActor in
            do {
                try await appState.fileDispute(bookingId: booking.id, reason: disputeReason)
                closeDisputeSheet()
            } catch {
                disputeError = error.localizedDescription
            }
            isSubmittingDispute = false
        }
    }

    private func sendChatMessage() {
        guard let booking = selectedChatBooking else {
            return
        }
        chatError = nil
        isSendingChatMessage = true
        let draft = chatMessageDraft
        Task { @MainActor in
            do {
                try await appState.sendBookingMessage(booking.id, content: draft)
                chatMessageDraft = ""
            } catch {
                chatError = error.localizedDescription
            }
            isSendingChatMessage = false
        }
    }

    private func runProviderAction(_ bookingId: Int, action: @escaping () async throws -> Void) {
        actionError = nil
        inFlightProviderActionBookingID = bookingId
        Task { @MainActor in
            do {
                try await action()
            } catch {
                actionError = error.localizedDescription
            }
            inFlightProviderActionBookingID = nil
        }
    }

    private func startChatPolling() {
        guard let bookingId = selectedChatBooking?.id else { return }
        liveUpdates.start(channel: "chat-\(bookingId)") {
            await appState.loadBookingMessages(bookingId)
        }
    }

    private func stopChatPolling() {
        if let bookingId = selectedChatBooking?.id {
            liveUpdates.stop(channel: "chat-\(bookingId)")
        }
    }
}

struct FloatingOrbs: View {
    var body: some View {
        ZStack {
            orbView(color: .shGreenBright.opacity(0.15), size: 300, x: -100, y: -150)
            orbView(color: .shGreen.opacity(0.10), size: 250, x: 180, y: 100)
            orbView(color: Color(hex: "2DD4BF").opacity(0.08), size: 200, x: -50, y: 400)
            orbView(color: .shGreenBright.opacity(0.06), size: 280, x: 150, y: 600)
            orbView(color: Color(hex: "A87CE8").opacity(0.05), size: 220, x: 50, y: 250)
        }
        .ignoresSafeArea()
    }

private func orbView(color: Color, size: CGFloat, x: CGFloat, y: CGFloat) -> some View {
        Circle()
            .fill(color)
            .frame(width: size, height: size)
            .blur(radius: size * 0.4)
            .offset(x: x, y: y)
    }
}

#Preview {
    BookingsView()
        .environmentObject(AppState())
}
