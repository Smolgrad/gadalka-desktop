import Foundation

// MARK: - First-Party Anonymous Self-Learning Telemetry (0 PII, 0 third-party SDKs)

final class GadalkaTelemetry {
    static let shared = GadalkaTelemetry()

    private let appId = "gadalka_desktop_macos"
    private let platform = "desktop_macos"
    private let sessionId = UUID().uuidString.lowercased()
    private let batchURL = URL(string: "https://api.app.gadalka.tv/v1/analytics/batch")!
    private let singleURL = URL(string: "https://api.app.gadalka.tv/v1/analytics/event")!

    private let lock = NSLock()
    private var queue: [[String: Any]] = []
    private var flushWorkItem: DispatchWorkItem?
    private var activeScreen: String = "today"
    private var activeScreenEnteredAt: Date = Date()

    private let session: URLSession = {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = 6
        cfg.timeoutIntervalForResource = 10
        return URLSession(configuration: cfg)
    }()

    private init() {}

    func track(
        eventType: String,
        target: String,
        screen: String? = nil,
        durationSec: Int? = nil,
        scrollDepthPct: Int? = nil,
        valueNum: Double? = nil,
        metaTag: String? = nil,
        flushImmediately: Bool = false
    ) {
        let cleanType = sanitizeToken(eventType, fallback: "tab_click", maxLen: 40)
        let cleanTarget = sanitizeToken(target, fallback: "unknown", maxLen: 64)
        let lang = detectLanguageCode()
        let country = detectCountryCode()

        var payload: [String: Any] = [
            "appId": appId,
            "eventType": cleanType,
            "target": cleanTarget,
            "country": country,
            "lang": lang,
            "platform": platform,
            "sessionId": sessionId,
        ]
        if let screen = screen, !screen.isEmpty {
            payload["screen"] = sanitizeToken(screen, fallback: "today", maxLen: 48)
        }
        if let durationSec = durationSec, durationSec > 0 {
            payload["durationSec"] = min(7200, durationSec)
        }
        if let scrollDepthPct = scrollDepthPct {
            payload["scrollDepthPct"] = max(0, min(100, scrollDepthPct))
        }
        if let valueNum = valueNum, valueNum.isFinite {
            payload["valueNum"] = (valueNum * 100).rounded() / 100
        }
        if let metaTag = metaTag, !metaTag.isEmpty {
            payload["metaTag"] = sanitizeToken(metaTag, fallback: "meta", maxLen: 64)
        }

        var shouldFlush = flushImmediately
        lock.lock()
        queue.append(payload)
        if queue.count >= 10 {
            shouldFlush = true
        }
        lock.unlock()

        if shouldFlush {
            flush(blockingWaitSec: 0)
        } else {
            scheduleFlush()
        }
    }

    func enterScreen(_ screen: String, metaTag: String? = nil) {
        let cleanNext = sanitizeToken(screen, fallback: "today", maxLen: 48)
        let now = Date()
        var prevScreen: String?
        var elapsedSec = 0

        lock.lock()
        elapsedSec = Int(now.timeIntervalSince(activeScreenEnteredAt).rounded())
        if elapsedSec > 0 && activeScreen != cleanNext {
            prevScreen = activeScreen
        }
        activeScreen = cleanNext
        activeScreenEnteredAt = now
        lock.unlock()

        if let prev = prevScreen {
            track(
                eventType: "screen_dwell",
                target: prev,
                screen: prev,
                durationSec: elapsedSec,
                metaTag: metaTag
            )
        }
    }

    func flushOnTerminate() {
        let now = Date()
        var prevScreen = ""
        var elapsedSec = 0
        lock.lock()
        prevScreen = activeScreen
        elapsedSec = Int(now.timeIntervalSince(activeScreenEnteredAt).rounded())
        activeScreenEnteredAt = now
        lock.unlock()

        if elapsedSec > 0 && !prevScreen.isEmpty {
            track(
                eventType: "screen_dwell",
                target: prevScreen,
                screen: prevScreen,
                durationSec: elapsedSec,
                metaTag: "app_terminate",
                flushImmediately: false
            )
        }
        flush(blockingWaitSec: 1.2)
    }

    func flush(blockingWaitSec: TimeInterval = 0) {
        lock.lock()
        flushWorkItem?.cancel()
        flushWorkItem = nil
        if queue.isEmpty {
            lock.unlock()
            return
        }
        let batch = Array(queue.prefix(50))
        queue.removeFirst(min(50, queue.count))
        lock.unlock()

        let isSingle = batch.count == 1
        let targetURL = isSingle ? singleURL : batchURL
        let bodyObj: [String: Any]
        if isSingle {
            bodyObj = batch[0]
        } else {
            bodyObj = ["events": batch]
        }
        guard let jsonData = try? JSONSerialization.data(withJSONObject: bodyObj, options: []) else {
            return
        }

        var req = URLRequest(url: targetURL)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("GadalkaDesktop-macOS/2.15.1", forHTTPHeaderField: "User-Agent")
        req.httpBody = jsonData

        let sem = blockingWaitSec > 0 ? DispatchSemaphore(value: 0) : nil
        let task = session.dataTask(with: req) { _, _, _ in
            sem?.signal()
        }
        task.resume()
        if let sem = sem {
            _ = sem.wait(timeout: .now() + blockingWaitSec)
        }
    }

    private func scheduleFlush() {
        lock.lock()
        if flushWorkItem != nil {
            lock.unlock()
            return
        }
        let item = DispatchWorkItem { [weak self] in
            self?.flush(blockingWaitSec: 0)
        }
        flushWorkItem = item
        lock.unlock()
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 4.0, execute: item)
    }

    private func detectLanguageCode() -> String {
        let preferred = Locale.preferredLanguages.first?.prefix(2).lowercased() ?? "ru"
        let allowed = CharacterSet.lowercaseLetters
        if preferred.count == 2 && preferred.unicodeScalars.allSatisfy({ allowed.contains($0) }) {
            return preferred
        }
        return "ru"
    }

    private func detectCountryCode() -> String {
        let region: String
        if #available(macOS 13, *) {
            region = Locale.current.region?.identifier.lowercased() ?? "ru"
        } else {
            region = Locale.current.regionCode?.lowercased() ?? "ru"
        }
        let allowed = CharacterSet.lowercaseLetters
        if region.count == 2 && region.unicodeScalars.allSatisfy({ allowed.contains($0) }) {
            return region
        }
        return "ru"
    }

    private func sanitizeToken(_ raw: String, fallback: String, maxLen: Int) -> String {
        let lowered = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !lowered.isEmpty, !lowered.contains("@"), !lowered.contains("?") else {
            return fallback
        }
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789_.:/-")
        let filtered = String(lowered.unicodeScalars.map { allowed.contains($0) ? Character($0) : "_" })
        let clipped = String(filtered.prefix(maxLen))
        return clipped.isEmpty ? fallback : clipped
    }
}
