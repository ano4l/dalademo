import Foundation

protocol BookingLiveUpdateSource {
    func start(channel: String, refresh: @escaping () async -> Void)
    func stop(channel: String)
    func stopAll()
}

final class PollingBookingLiveUpdateSource: BookingLiveUpdateSource {
    private let intervalNanoseconds: UInt64
    private var tasks: [String: Task<Void, Never>] = [:]

    init(intervalNanoseconds: UInt64 = 4_000_000_000) {
        self.intervalNanoseconds = intervalNanoseconds
    }

    func start(channel: String, refresh: @escaping () async -> Void) {
        stop(channel: channel)
        tasks[channel] = Task {
            while !Task.isCancelled {
                await refresh()
                try? await Task.sleep(nanoseconds: intervalNanoseconds)
            }
        }
    }

    func stop(channel: String) {
        tasks[channel]?.cancel()
        tasks[channel] = nil
    }

    func stopAll() {
        for (_, task) in tasks {
            task.cancel()
        }
        tasks.removeAll()
    }

    deinit {
        stopAll()
    }
}

final class BookingLiveUpdateManager: ObservableObject {
    private let source: BookingLiveUpdateSource

    init(source: BookingLiveUpdateSource = PollingBookingLiveUpdateSource()) {
        self.source = source
    }

    func start(
        channel: String,
        refresh: @escaping () async -> Void
    ) {
        source.start(channel: channel, refresh: refresh)
    }

    func stop(channel: String) {
        source.stop(channel: channel)
    }

    func stopAll() {
        source.stopAll()
    }

    deinit {
        source.stopAll()
    }
}
