import AppKit
import Carbon.HIToolbox
import Foundation
import UniformTypeIdentifiers
import UserNotifications
import WebKit

private enum AppConfig {
    static let appName = "Gadalka"
    static let version = "2.15.1"
    static let bundleId = "tv.gadalka.desktop"

    static let homeURL = URL(string: "https://app.gadalka.tv/")!
    static let tarotURL = URL(string: "https://app.gadalka.tv/tarot78/")!
    static let kumalakURL = URL(string: "https://app.gadalka.tv/kumalak/index.html")!
    static let dreamsURL = URL(string: "https://app.gadalka.tv/sonnik/")!
    static let chatURL = URL(string: "https://app.gadalka.tv/chat")!
    static let tvModeURL = URL(string: "https://app.gadalka.tv/tv/")!
    static let privacyURL = URL(string: "https://app.gadalka.tv/privacy.html")!
    static let termsURL = URL(string: "https://app.gadalka.tv/terms.html")!
    static let supportURL = URL(string: "https://app.gadalka.tv/developer/")!
    static let updateFeedURL = URL(string: "https://app.gadalka.tv/downloads/latest-mac.json")!

    static let dailyAPIURL = URL(string: "https://api.app.gadalka.tv/v1/daily")!
    static let timingAPIURL = URL(string: "https://api.app.gadalka.tv/v1/daily/timing?market=ru")!

    static let obsidianColor = NSColor(srgbRed: 8.0 / 255.0, green: 7.0 / 255.0, blue: 11.0 / 255.0, alpha: 1.0)
    static let surfaceColor = NSColor(srgbRed: 18.0 / 255.0, green: 16.0 / 255.0, blue: 24.0 / 255.0, alpha: 1.0)
    static let elevatedColor = NSColor(srgbRed: 26.0 / 255.0, green: 22.0 / 255.0, blue: 32.0 / 255.0, alpha: 1.0)
    static let goldColor = NSColor(srgbRed: 212.0 / 255.0, green: 175.0 / 255.0, blue: 55.0 / 255.0, alpha: 1.0)
    static let goldBright = NSColor(srgbRed: 226.0 / 255.0, green: 189.0 / 255.0, blue: 99.0 / 255.0, alpha: 1.0)
    static let textPrimary = NSColor(srgbRed: 244.0 / 255.0, green: 240.0 / 255.0, blue: 232.0 / 255.0, alpha: 1.0)
    static let textMuted = NSColor(srgbRed: 166.0 / 255.0, green: 158.0 / 255.0, blue: 146.0 / 255.0, alpha: 1.0)

    static let allowedInAppHosts: Set<String> = [
        "app.gadalka.tv",
        "api.app.gadalka.tv",
    ]

    static let notificationsEnabledKey = "tv.gadalka.desktop.notificationsEnabled"
}

// MARK: - Live Daily Ritual Model & Store

struct DailyRitualSnapshot {
    let dateIso: String
    let lunarDay: Int
    let moonPhaseName: String
    let moonEmoji: String
    let illuminationPct: Int
    let moonNote: String
    let cardRoman: String
    let cardName: String
    let cardArchetype: String
    let cardAdvice: String
    let runeSymbol: String
    let runeName: String
    let runeMeaning: String
    let powerStart: String
    let powerEnd: String
    let powerLabel: String
    let isLive: Bool

    var powerWindowText: String {
        "\(powerStart)–\(powerEnd)"
    }

    var menuBarTitle: String {
        let shortCard = cardName.count > 14 ? String(cardName.prefix(13)) + "…" : cardName
        return "✦ \(lunarDay) л.д. · \(shortCard)"
    }

    var menuBarTooltip: String {
        "Gadalka.tv · \(lunarDay)-й лунный день (\(moonPhaseName)) · Карта дня: \(cardName) · Час силы: \(powerWindowText) · ⌘⇧G"
    }

    static func romanNumeral(for id: Int) -> String {
        let table = [
            "0", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X",
            "XI", "XII", "XIII", "XIV", "XV", "XVI", "XVII", "XVIII", "XIX", "XX", "XXI",
        ]
        if id >= 0 && id < table.count { return table[id] }
        return "✦"
    }

    static func emojiForLunarDay(_ day: Int) -> String {
        switch day {
        case 1, 29, 30: return "🌑"
        case 2...6: return "🌒"
        case 7...9: return "🌓"
        case 10...13: return "🌔"
        case 14...16: return "🌕"
        case 17...20: return "🌖"
        case 21...23: return "🌗"
        default: return "🌘"
        }
    }

    static func offlineFallback(for date: Date = Date()) -> DailyRitualSnapshot {
        // Astronomical synodic approximation anchored to 2000-01-06 18:14 UTC new moon
        let refEpoch: TimeInterval = 947_182_440.0
        let synodicDays = 29.53058867
        let elapsedDays = (date.timeIntervalSince1970 - refEpoch) / 86_400.0
        let cycle = elapsedDays.truncatingRemainder(dividingBy: synodicDays)
        let positiveCycle = cycle < 0 ? cycle + synodicDays : cycle
        let lunarDay = min(30, max(1, Int(floor(positiveCycle)) + 1))
        let illumination = Int(round((1.0 - cos(2.0 * Double.pi * (positiveCycle / synodicDays))) * 50.0))

        let phaseName: String
        let moonNote: String
        let powerStart: String
        let powerEnd: String
        let powerLabel: String
        switch lunarDay {
        case 1, 29, 30:
            phaseName = "Новолуние"
            moonNote = "Время тишины, замысла и бережного старта."
            powerStart = "10:00"; powerEnd = "12:00"; powerLabel = "Окно ясного намерения"
        case 2...13:
            phaseName = "Растущая Луна"
            moonNote = "Силы прибывают — удачно для смелых шагов и союзов."
            powerStart = "11:00"; powerEnd = "13:30"; powerLabel = "Окно роста и встреч"
        case 14...16:
            phaseName = "Полнолуние"
            moonNote = "Пик интуиции и ясности — слушайте знаки сердца."
            powerStart = "19:30"; powerEnd = "21:30"; powerLabel = "Вечерний час ясности"
        default:
            phaseName = "Убывающая Луна"
            moonNote = "Благоприятно для очищения, отпускания тревог и подведения итогов."
            powerStart = "20:00"; powerEnd = "22:00"; powerLabel = "Окно очищения и покоя"
        }

        let arcana: [(Int, String, String, String)] = [
            (0, "Шут", "Лёгкость шага и чистый лист", "Доверьтесь обновлению: один смелый и простой шаг откроет верную дорогу."),
            (1, "Маг", "Сила воли и ясное слово", "В ваших руках уже есть всё нужное — спокойно соберите внимание на главном."),
            (2, "Жрица", "Тихая интуиция и тайна", "Не торопите события: верный ответ придёт в паузе и спокойном наблюдении."),
            (3, "Императрица", "Тепло, забота и изобилие", "Поберегите себя и окружите дом уютом — из наполненности рождается достаток."),
            (4, "Император", "Опора, порядок и защита", "Чёткие границы и спокойный план сегодня принесут уверенность и уважение."),
            (5, "Иерофант", "Мудрый совет и традиция", "Прислушайтесь к проверенной мудрости — верный ориентир уже рядом."),
            (6, "Влюблённые", "Выбор сердца и гармония", "Откройте диалог без спешки — честность укрепит важную связь."),
            (7, "Колесница", "Уверенный путь и победа", "Соберите волю в единый вектор и смело двигайтесь к намеченной цели."),
            (8, "Сила", "Мягкое мужество и выдержка", "Тёплое терпение сегодня сильнее нажима — бережная уверенность побеждает."),
            (9, "Отшельник", "Внутренний свет и ясность", "Дайте себе полчаса тишины: вдали от суеты решение станет очевидным."),
            (10, "Колесо Фортуны", "Благой поворот судьбы", "Ловите удачное стечение обстоятельств — перемены работают на вас."),
            (11, "Справедливость", "Равновесие и честный итог", "Взвешенное решение и ясность в деталях закрепят прочный результат."),
            (12, "Повешенный", "Новый взгляд и пауза", "Посмотрите на ситуацию под непривычным углом — пауза бережёт силы."),
            (13, "Смерть", "Бережное обновление", "Отпустите отжившее без сожаления — оно освобождает место светлому этапу."),
            (14, "Умеренность", "Исцеляющая мера и золотая середина", "Спокойный ритм и терпение бережно соединят всё нужное воедино."),
            (15, "Дьявол", "Испытание ясностью и свобода выбора", "Замечайте лишние привязанности и сохраняйте внутреннюю опору."),
            (16, "Башня", "Освобождение от лишнего", "То, что рушится в суете, открывает честный и твёрдый фундамент."),
            (17, "Звезда", "Надежда, вдохновение и свет", "Верьте в дальнюю цель — день наполнен тихим обновлением и поддержкой."),
            (18, "Луна", "Глубина снов и предчувствий", "Проверяйте догадки мягко и не спешите с выводами в сумерках эмоций."),
            (19, "Солнце", "Радость, тепло и открытый путь", "Светлый день для добрых вестей, искренних встреч и смелых планов."),
            (20, "Суд", "Пробуждение и важный зов", "Прислушайтесь к внутреннему отклику — приходит время верного шага."),
            (21, "Мир", "Завершение круга и полнота", "Поблагодарите пройденный путь: впереди открывается новый простор."),
        ]

        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd"
        let dateIso = formatter.string(from: date)

        let daySeed = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? lunarDay
        let picked = arcana[(daySeed + lunarDay) % arcana.count]

        let runes: [(String, String, String)] = [
            ("ᚠ", "Феху", "Приток и бережный достаток"),
            ("ᚨ", "Ансуз", "Благая весть и ясный знак"),
            ("ᚷ", "Гебо", "Дар и тёплая взаимность"),
            ("ᛟ", "Одал", "Опора рода и защита дома"),
            ("ᛊ", "Соулу", "Солнечная ясность и сила"),
            ("ᛒ", "Беркана", "Обновление и душевное тепло"),
            ("ᛃ", "Йера", "Достойный плод терпения"),
        ]
        let rune = runes[daySeed % runes.count]

        return DailyRitualSnapshot(
            dateIso: dateIso,
            lunarDay: lunarDay,
            moonPhaseName: phaseName,
            moonEmoji: emojiForLunarDay(lunarDay),
            illuminationPct: illumination,
            moonNote: moonNote,
            cardRoman: romanNumeral(for: picked.0),
            cardName: picked.1,
            cardArchetype: picked.2,
            cardAdvice: picked.3,
            runeSymbol: rune.0,
            runeName: rune.1,
            runeMeaning: rune.2,
            powerStart: powerStart,
            powerEnd: powerEnd,
            powerLabel: powerLabel,
            isLive: false
        )
    }
}

final class DailyRitualStore {
    private(set) var current: DailyRitualSnapshot = DailyRitualSnapshot.offlineFallback()
    var onUpdate: ((DailyRitualSnapshot) -> Void)?

    private let session: URLSession = {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = 10
        cfg.timeoutIntervalForResource = 15
        return URLSession(configuration: cfg)
    }()

    func refresh(completion: ((DailyRitualSnapshot) -> Void)? = nil) {
        let group = DispatchGroup()
        var dailyJSON: [String: Any]?
        var timingJSON: [String: Any]?

        group.enter()
        var dailyReq = URLRequest(url: AppConfig.dailyAPIURL)
        dailyReq.setValue("GadalkaDesktop/\(AppConfig.version)", forHTTPHeaderField: "User-Agent")
        session.dataTask(with: dailyReq) { data, _, _ in
            defer { group.leave() }
            if let data = data, let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                dailyJSON = obj
            }
        }.resume()

        group.enter()
        var timingReq = URLRequest(url: AppConfig.timingAPIURL)
        timingReq.setValue("GadalkaDesktop/\(AppConfig.version)", forHTTPHeaderField: "User-Agent")
        session.dataTask(with: timingReq) { data, _, _ in
            defer { group.leave() }
            if let data = data, let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                timingJSON = obj
            }
        }.resume()

        group.notify(queue: .main) { [weak self] in
            guard let self = self else { return }
            let fallback = DailyRitualSnapshot.offlineFallback()

            let cardObj = dailyJSON?["cardOfTheDay"] as? [String: Any]
            let runeObj = dailyJSON?["runeOfTheDay"] as? [String: Any]
            let moonObj = dailyJSON?["moon"] as? [String: Any]
            let peakObj = timingJSON?["peakWindow"] as? [String: Any]

            let lunarDay = (moonObj?["lunarDay"] as? Int) ?? fallback.lunarDay
            let cardId = (cardObj?["id"] as? Int) ?? -1
            let cardRoman = cardId >= 0 ? DailyRitualSnapshot.romanNumeral(for: cardId) : fallback.cardRoman

            let snapshot = DailyRitualSnapshot(
                dateIso: (dailyJSON?["date"] as? String) ?? fallback.dateIso,
                lunarDay: lunarDay,
                moonPhaseName: (moonObj?["phaseName"] as? String) ?? fallback.moonPhaseName,
                moonEmoji: DailyRitualSnapshot.emojiForLunarDay(lunarDay),
                illuminationPct: (moonObj?["illuminationPct"] as? Int) ?? fallback.illuminationPct,
                moonNote: (moonObj?["energyNote"] as? String) ?? fallback.moonNote,
                cardRoman: cardRoman,
                cardName: (cardObj?["name"] as? String) ?? fallback.cardName,
                cardArchetype: (cardObj?["archetype"] as? String) ?? fallback.cardArchetype,
                cardAdvice: (cardObj?["advice"] as? String) ?? fallback.cardAdvice,
                runeSymbol: (runeObj?["symbol"] as? String) ?? fallback.runeSymbol,
                runeName: (runeObj?["name"] as? String) ?? fallback.runeName,
                runeMeaning: (runeObj?["meaning"] as? String) ?? fallback.runeMeaning,
                powerStart: (peakObj?["start"] as? String) ?? fallback.powerStart,
                powerEnd: (peakObj?["end"] as? String) ?? fallback.powerEnd,
                powerLabel: (peakObj?["label"] as? String) ?? fallback.powerLabel,
                isLive: dailyJSON != nil
            )

            self.current = snapshot
            self.onUpdate?(snapshot)
            completion?(snapshot)
        }
    }
}

// MARK: - Global Hotkey Manager (⌘⇧G via Carbon RegisterEventHotKey, zero Accessibility permissions needed)

final class GlobalHotkeyManager {
    private var hotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?
    private let onTrigger: () -> Void

    init(onTrigger: @escaping () -> Void) {
        self.onTrigger = onTrigger
        register()
    }

    deinit {
        unregister()
    }

    private func register() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            { _, _, userData in
                guard let userData = userData else { return noErr }
                let manager = Unmanaged<GlobalHotkeyManager>.fromOpaque(userData).takeUnretainedValue()
                DispatchQueue.main.async {
                    manager.onTrigger()
                }
                return noErr
            },
            1,
            &eventType,
            selfPtr,
            &eventHandlerRef
        )
        guard status == noErr else { return }

        // ⌘⇧G -> signature 'GDLK' (0x47444C4B), id 1
        let hotKeyID = EventHotKeyID(signature: OSType(0x4744_4C4B), id: 1)
        let modifiers = UInt32(cmdKey | shiftKey)
        RegisterEventHotKey(
            UInt32(kVK_ANSI_G),
            modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
    }

    func unregister() {
        if let ref = hotKeyRef {
            UnregisterEventHotKey(ref)
            hotKeyRef = nil
        }
        if let handler = eventHandlerRef {
            RemoveEventHandler(handler)
            eventHandlerRef = nil
        }
    }
}

// MARK: - Native Notifications (UNUserNotificationCenter)

final class GadalkaNotificationManager: NSObject, UNUserNotificationCenterDelegate {
    var onOpenDestination: ((URL) -> Void)?

    private var isBundledApp: Bool {
        Bundle.main.bundleURL.pathExtension.lowercased() == "app" && Bundle.main.bundleIdentifier != nil
    }

    var isEnabled: Bool {
        get {
            if UserDefaults.standard.object(forKey: AppConfig.notificationsEnabledKey) == nil {
                return true
            }
            return UserDefaults.standard.bool(forKey: AppConfig.notificationsEnabledKey)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: AppConfig.notificationsEnabledKey)
            if !newValue {
                cancelAllScheduled()
            }
        }
    }

    func setupIfAvailable() {
        guard isBundledApp else { return }
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        guard isEnabled else { return }
        center.requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    func scheduleDailyRituals(with snapshot: DailyRitualSnapshot) {
        guard isBundledApp, isEnabled else { return }
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { [weak self] settings in
            guard let self = self else { return }
            guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else {
                return
            }

            // 1. Morning Card of the Day & Lunar Day (09:00 local)
            let morningContent = UNMutableNotificationContent()
            morningContent.title = "✦ Карта дня · \(snapshot.cardName)"
            morningContent.subtitle = "\(snapshot.moonEmoji) \(snapshot.lunarDay)-й лунный день · Час силы \(snapshot.powerWindowText)"
            morningContent.body = snapshot.cardAdvice
            morningContent.sound = .default
            morningContent.userInfo = ["url": AppConfig.homeURL.absoluteString]

            var morningDate = DateComponents()
            morningDate.hour = 9
            morningDate.minute = 0
            let morningTrigger = UNCalendarNotificationTrigger(dateMatching: morningDate, repeats: true)
            let morningReq = UNNotificationRequest(
                identifier: "tv.gadalka.desktop.daily.morning",
                content: morningContent,
                trigger: morningTrigger
            )
            center.add(morningReq, withCompletionHandler: nil)

            // 2. Today's Power Hour reminder (if upcoming today)
            let parts = snapshot.powerStart.split(separator: ":").compactMap { Int($0) }
            if parts.count == 2 {
                let now = Date()
                var comps = Calendar.current.dateComponents([.year, .month, .day], from: now)
                comps.hour = parts[0]
                comps.minute = parts[1]
                if let targetDate = Calendar.current.date(from: comps), targetDate.timeIntervalSince(now) > 60 {
                    let powerContent = UNMutableNotificationContent()
                    powerContent.title = "✦ Начался Час силы (\(snapshot.powerWindowText))"
                    powerContent.subtitle = snapshot.powerLabel
                    powerContent.body = "Откройте Gadalka или напишите Татьяне в удачное окно дня."
                    powerContent.sound = .default
                    powerContent.userInfo = ["url": AppConfig.chatURL.absoluteString]

                    let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                    let req = UNNotificationRequest(
                        identifier: "tv.gadalka.desktop.daily.powerhour",
                        content: powerContent,
                        trigger: trigger
                    )
                    center.add(req, withCompletionHandler: nil)
                }
            }
            _ = self
        }
    }

    func sendInstantPreview(snapshot: DailyRitualSnapshot) {
        guard isBundledApp else { return }
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = "✦ \(snapshot.lunarDay) л.д. · \(snapshot.cardName)"
            content.subtitle = "Час силы: \(snapshot.powerWindowText) · \(snapshot.powerLabel)"
            content.body = snapshot.cardAdvice
            content.sound = .default
            content.userInfo = ["url": AppConfig.homeURL.absoluteString]

            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1.0, repeats: false)
            let req = UNNotificationRequest(
                identifier: "tv.gadalka.desktop.preview.\(Int(Date().timeIntervalSince1970))",
                content: content,
                trigger: trigger
            )
            center.add(req, withCompletionHandler: nil)
        }
    }

    func cancelAllScheduled() {
        guard isBundledApp else { return }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [
            "tv.gadalka.desktop.daily.morning",
            "tv.gadalka.desktop.daily.powerhour",
        ])
    }

    // Show notification banner even when Gadalka is the active foreground app
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        if let urlStr = response.notification.request.content.userInfo["url"] as? String,
           let url = URL(string: urlStr) {
            DispatchQueue.main.async { [weak self] in
                self?.onOpenDestination?(url)
            }
        }
        completionHandler()
    }
}

// MARK: - Museum-Grade Gold & Obsidian Button

final class SanctuaryButton: NSButton {
    private let isPrimaryGold: Bool

    init(title: String, primaryGold: Bool, target: AnyObject?, action: Selector?) {
        self.isPrimaryGold = primaryGold
        super.init(frame: .zero)
        self.title = title
        self.target = target
        self.action = action
        self.isBordered = false
        self.wantsLayer = true
        self.translatesAutoresizingMaskIntoConstraints = false
        styleButton(highlighted: false)
    }

    required init?(coder: NSCoder) {
        self.isPrimaryGold = false
        super.init(coder: coder)
    }

    override var isHighlighted: Bool {
        didSet { styleButton(highlighted: isHighlighted) }
    }

    private func styleButton(highlighted: Bool) {
        layer?.cornerRadius = isPrimaryGold ? 10 : 8
        if isPrimaryGold {
            layer?.backgroundColor = (highlighted ? AppConfig.goldBright : AppConfig.goldColor).cgColor
            layer?.borderWidth = 0
            let attrs: [NSAttributedString.Key: Any] = [
                .foregroundColor: AppConfig.obsidianColor,
                .font: NSFont.systemFont(ofSize: 13.5, weight: .semibold),
            ]
            attributedTitle = NSAttributedString(string: title, attributes: attrs)
        } else {
            layer?.backgroundColor = (highlighted
                ? AppConfig.goldColor.withAlphaComponent(0.18)
                : AppConfig.elevatedColor).cgColor
            layer?.borderWidth = 1
            layer?.borderColor = AppConfig.goldColor.withAlphaComponent(0.28).cgColor
            let attrs: [NSAttributedString.Key: Any] = [
                .foregroundColor: AppConfig.textPrimary,
                .font: NSFont.systemFont(ofSize: 11.5, weight: .medium),
            ]
            attributedTitle = NSAttributedString(string: title, attributes: attrs)
        }
    }
}

// MARK: - Menu Bar Quick Popover (Карта дня + Час силы + 1-клик «Написать Татьяне»)

final class GadalkaPopoverViewController: NSViewController {
    var onOpenURL: ((URL) -> Void)?
    var onToggleMainWindow: (() -> Void)?
    var onRefresh: (() -> Void)?
    var onQuit: (() -> Void)?

    private let lunarBadgeLabel = NSTextField(labelWithString: "")
    private let cardCaptionLabel = NSTextField(labelWithString: "КАРТА ДНЯ")
    private let cardTitleLabel = NSTextField(labelWithString: "")
    private let cardArchetypeLabel = NSTextField(wrappingLabelWithString: "")
    private let cardAdviceLabel = NSTextField(wrappingLabelWithString: "")
    private let runeLabel = NSTextField(labelWithString: "")
    private let powerWindowLabel = NSTextField(labelWithString: "")
    private let powerDetailLabel = NSTextField(wrappingLabelWithString: "")

    private var currentSnapshot: DailyRitualSnapshot

    init(snapshot: DailyRitualSnapshot) {
        self.currentSnapshot = snapshot
        super.init(nibName: nil, bundle: nil)
        self.preferredContentSize = NSSize(width: 348, height: 432)
    }

    required init?(coder: NSCoder) {
        self.currentSnapshot = DailyRitualSnapshot.offlineFallback()
        super.init(coder: coder)
    }

    override func loadView() {
        let root = NSVisualEffectView(frame: NSRect(x: 0, y: 0, width: 348, height: 432))
        root.material = .hudWindow
        root.blendingMode = .behindWindow
        root.state = .active
        root.appearance = NSAppearance(named: .darkAqua)
        root.wantsLayer = true
        root.layer?.backgroundColor = AppConfig.obsidianColor.withAlphaComponent(0.94).cgColor

        // Header Row
        let brandLabel = NSTextField(labelWithString: "✦ GADALKA.TV")
        brandLabel.font = NSFont.systemFont(ofSize: 11, weight: .bold)
        brandLabel.textColor = AppConfig.goldColor
        brandLabel.translatesAutoresizingMaskIntoConstraints = false

        lunarBadgeLabel.font = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .medium)
        lunarBadgeLabel.textColor = AppConfig.textMuted
        lunarBadgeLabel.alignment = .right
        lunarBadgeLabel.translatesAutoresizingMaskIntoConstraints = false

        let refreshBtn = NSButton(title: "↻", target: self, action: #selector(refreshClicked))
        refreshBtn.isBordered = false
        refreshBtn.font = NSFont.systemFont(ofSize: 14, weight: .medium)
        refreshBtn.contentTintColor = AppConfig.goldColor
        refreshBtn.toolTip = "Обновить лунный ритм и Карту дня"
        refreshBtn.translatesAutoresizingMaskIntoConstraints = false

        let headerRow = NSStackView(views: [brandLabel, lunarBadgeLabel, refreshBtn])
        headerRow.orientation = .horizontal
        headerRow.alignment = .centerY
        headerRow.spacing = 8
        headerRow.translatesAutoresizingMaskIntoConstraints = false

        // Card of the Day Museum Panel
        let cardBox = NSView()
        cardBox.wantsLayer = true
        cardBox.layer?.backgroundColor = AppConfig.surfaceColor.cgColor
        cardBox.layer?.cornerRadius = 14
        cardBox.layer?.borderWidth = 1
        cardBox.layer?.borderColor = AppConfig.goldColor.withAlphaComponent(0.32).cgColor
        cardBox.translatesAutoresizingMaskIntoConstraints = false

        cardCaptionLabel.font = NSFont.systemFont(ofSize: 10, weight: .semibold)
        cardCaptionLabel.textColor = AppConfig.goldColor
        cardCaptionLabel.translatesAutoresizingMaskIntoConstraints = false

        let serifDesc = NSFontDescriptor(name: "Georgia", size: 20)
        cardTitleLabel.font = NSFont(descriptor: serifDesc, size: 20) ?? NSFont.systemFont(ofSize: 20, weight: .semibold)
        cardTitleLabel.textColor = AppConfig.textPrimary
        cardTitleLabel.translatesAutoresizingMaskIntoConstraints = false

        cardArchetypeLabel.font = NSFont.systemFont(ofSize: 12, weight: .medium)
        cardArchetypeLabel.textColor = AppConfig.goldBright
        cardArchetypeLabel.translatesAutoresizingMaskIntoConstraints = false

        cardAdviceLabel.font = NSFont.systemFont(ofSize: 12.5, weight: .regular)
        cardAdviceLabel.textColor = AppConfig.textPrimary.withAlphaComponent(0.88)
        cardAdviceLabel.maximumNumberOfLines = 3
        cardAdviceLabel.lineBreakMode = .byTruncatingTail
        cardAdviceLabel.translatesAutoresizingMaskIntoConstraints = false

        runeLabel.font = NSFont.systemFont(ofSize: 11.5, weight: .medium)
        runeLabel.textColor = AppConfig.textMuted
        runeLabel.translatesAutoresizingMaskIntoConstraints = false

        let cardStack = NSStackView(views: [cardCaptionLabel, cardTitleLabel, cardArchetypeLabel, cardAdviceLabel, runeLabel])
        cardStack.orientation = .vertical
        cardStack.alignment = .leading
        cardStack.spacing = 6
        cardStack.translatesAutoresizingMaskIntoConstraints = false
        cardBox.addSubview(cardStack)

        // Power Hour Box
        let powerBox = NSView()
        powerBox.wantsLayer = true
        powerBox.layer?.backgroundColor = NSColor(srgbRed: 24.0 / 255.0, green: 20.0 / 255.0, blue: 14.0 / 255.0, alpha: 1.0).cgColor
        powerBox.layer?.cornerRadius = 12
        powerBox.layer?.borderWidth = 1
        powerBox.layer?.borderColor = AppConfig.goldColor.withAlphaComponent(0.38).cgColor
        powerBox.translatesAutoresizingMaskIntoConstraints = false

        let powerCaption = NSTextField(labelWithString: "✦ ЧАС СИЛЫ")
        powerCaption.font = NSFont.systemFont(ofSize: 10, weight: .bold)
        powerCaption.textColor = AppConfig.goldColor
        powerCaption.translatesAutoresizingMaskIntoConstraints = false

        powerWindowLabel.font = NSFont.monospacedDigitSystemFont(ofSize: 14, weight: .bold)
        powerWindowLabel.textColor = AppConfig.textPrimary
        powerWindowLabel.alignment = .right
        powerWindowLabel.translatesAutoresizingMaskIntoConstraints = false

        let powerTopRow = NSStackView(views: [powerCaption, powerWindowLabel])
        powerTopRow.orientation = .horizontal
        powerTopRow.alignment = .centerY
        powerTopRow.distribution = .fill
        powerTopRow.translatesAutoresizingMaskIntoConstraints = false

        powerDetailLabel.font = NSFont.systemFont(ofSize: 11.5, weight: .regular)
        powerDetailLabel.textColor = AppConfig.textMuted
        powerDetailLabel.maximumNumberOfLines = 2
        powerDetailLabel.translatesAutoresizingMaskIntoConstraints = false

        let powerStack = NSStackView(views: [powerTopRow, powerDetailLabel])
        powerStack.orientation = .vertical
        powerStack.alignment = .leading
        powerStack.spacing = 4
        powerStack.translatesAutoresizingMaskIntoConstraints = false
        powerBox.addSubview(powerStack)

        // Primary CTA: Написать Татьяне (1-click)
        let chatCTA = SanctuaryButton(title: "✦  Написать Татьяне", primaryGold: true, target: self, action: #selector(openChatClicked))
        chatCTA.heightAnchor.constraint(equalToConstant: 38).isActive = true

        // Secondary quick links
        let todayBtn = SanctuaryButton(title: "Карта дня", primaryGold: false, target: self, action: #selector(openTodayClicked))
        let kumalakBtn = SanctuaryButton(title: "Кумалак 41", primaryGold: false, target: self, action: #selector(openKumalakClicked))
        let dreamsBtn = SanctuaryButton(title: "Сонник", primaryGold: false, target: self, action: #selector(openDreamsClicked))
        for b in [todayBtn, kumalakBtn, dreamsBtn] {
            b.heightAnchor.constraint(equalToConstant: 30).isActive = true
        }
        let quickRow = NSStackView(views: [todayBtn, kumalakBtn, dreamsBtn])
        quickRow.orientation = .horizontal
        quickRow.distribution = .fillEqually
        quickRow.spacing = 8
        quickRow.translatesAutoresizingMaskIntoConstraints = false

        // Footer
        let hotkeyHint = NSTextField(labelWithString: "⌘⇧G — показать / скрыть окно")
        hotkeyHint.font = NSFont.systemFont(ofSize: 10.5, weight: .regular)
        hotkeyHint.textColor = AppConfig.textMuted.withAlphaComponent(0.8)
        hotkeyHint.translatesAutoresizingMaskIntoConstraints = false

        let openWinBtn = NSButton(title: "Окно", target: self, action: #selector(toggleWindowClicked))
        openWinBtn.isBordered = false
        openWinBtn.font = NSFont.systemFont(ofSize: 11, weight: .medium)
        openWinBtn.contentTintColor = AppConfig.goldColor

        let quitBtn = NSButton(title: "Выход", target: self, action: #selector(quitClicked))
        quitBtn.isBordered = false
        quitBtn.font = NSFont.systemFont(ofSize: 11, weight: .regular)
        quitBtn.contentTintColor = AppConfig.textMuted

        let footerRow = NSStackView(views: [hotkeyHint, openWinBtn, quitBtn])
        footerRow.orientation = .horizontal
        footerRow.alignment = .centerY
        footerRow.spacing = 10
        footerRow.translatesAutoresizingMaskIntoConstraints = false

        let mainStack = NSStackView(views: [headerRow, cardBox, powerBox, chatCTA, quickRow, footerRow])
        mainStack.orientation = .vertical
        mainStack.alignment = .leading
        mainStack.spacing = 12
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(mainStack)

        NSLayoutConstraint.activate([
            mainStack.topAnchor.constraint(equalTo: root.topAnchor, constant: 16),
            mainStack.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 16),
            mainStack.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -16),
            mainStack.bottomAnchor.constraint(lessThanOrEqualTo: root.bottomAnchor, constant: -14),

            headerRow.widthAnchor.constraint(equalTo: mainStack.widthAnchor),
            cardBox.widthAnchor.constraint(equalTo: mainStack.widthAnchor),
            powerBox.widthAnchor.constraint(equalTo: mainStack.widthAnchor),
            chatCTA.widthAnchor.constraint(equalTo: mainStack.widthAnchor),
            quickRow.widthAnchor.constraint(equalTo: mainStack.widthAnchor),
            footerRow.widthAnchor.constraint(equalTo: mainStack.widthAnchor),

            cardStack.topAnchor.constraint(equalTo: cardBox.topAnchor, constant: 14),
            cardStack.leadingAnchor.constraint(equalTo: cardBox.leadingAnchor, constant: 14),
            cardStack.trailingAnchor.constraint(equalTo: cardBox.trailingAnchor, constant: -14),
            cardStack.bottomAnchor.constraint(equalTo: cardBox.bottomAnchor, constant: -14),
            cardArchetypeLabel.widthAnchor.constraint(lessThanOrEqualToConstant: 288),
            cardAdviceLabel.widthAnchor.constraint(lessThanOrEqualToConstant: 288),

            powerStack.topAnchor.constraint(equalTo: powerBox.topAnchor, constant: 11),
            powerStack.leadingAnchor.constraint(equalTo: powerBox.leadingAnchor, constant: 14),
            powerStack.trailingAnchor.constraint(equalTo: powerBox.trailingAnchor, constant: -14),
            powerStack.bottomAnchor.constraint(equalTo: powerBox.bottomAnchor, constant: -11),
            powerTopRow.widthAnchor.constraint(equalTo: powerStack.widthAnchor),
            powerDetailLabel.widthAnchor.constraint(lessThanOrEqualToConstant: 288),
        ])

        self.view = root
        apply(snapshot: currentSnapshot)
    }

    func apply(snapshot: DailyRitualSnapshot) {
        currentSnapshot = snapshot
        guard isViewLoaded else { return }
        lunarBadgeLabel.stringValue = "\(snapshot.moonEmoji) \(snapshot.lunarDay) л.д. · \(snapshot.illuminationPct)%"
        cardCaptionLabel.stringValue = "КАРТА ДНЯ · АРКАН \(snapshot.cardRoman)"
        cardTitleLabel.stringValue = snapshot.cardName
        cardArchetypeLabel.stringValue = snapshot.cardArchetype
        cardAdviceLabel.stringValue = snapshot.cardAdvice
        runeLabel.stringValue = "Руна дня: \(snapshot.runeSymbol) \(snapshot.runeName) · \(snapshot.runeMeaning)"
        powerWindowLabel.stringValue = snapshot.powerWindowText
        powerDetailLabel.stringValue = snapshot.powerLabel
    }

    @objc private func openChatClicked() { onOpenURL?(AppConfig.chatURL) }
    @objc private func openTodayClicked() { onOpenURL?(AppConfig.homeURL) }
    @objc private func openKumalakClicked() { onOpenURL?(AppConfig.kumalakURL) }
    @objc private func openDreamsClicked() { onOpenURL?(AppConfig.dreamsURL) }
    @objc private func toggleWindowClicked() { onToggleMainWindow?() }
    @objc private func refreshClicked() { onRefresh?() }
    @objc private func quitClicked() { onQuit?() }
}

// MARK: - Offline Recovery View

final class OfflineOverlayView: NSView {
    private let titleLabel = NSTextField(labelWithString: "Связь временно прервана")
    private let subtitleLabel = NSTextField(wrappingLabelWithString: "Gadalka.tv не может связаться с сервером. Проверьте подключение к интернету и попробуйте снова.")
    private let detailLabel = NSTextField(labelWithString: "")
    private let retryButton = NSButton(title: "Повторить", target: nil, action: nil)
    private let homeButton = NSButton(title: "На главную", target: nil, action: nil)

    var onRetry: (() -> Void)?
    var onHome: (() -> Void)?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupUI()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }

    private func setupUI() {
        wantsLayer = true
        layer?.backgroundColor = AppConfig.obsidianColor.cgColor

        let card = NSView()
        card.translatesAutoresizingMaskIntoConstraints = false
        card.wantsLayer = true
        card.layer?.backgroundColor = AppConfig.surfaceColor.cgColor
        card.layer?.cornerRadius = 18
        card.layer?.borderWidth = 1
        card.layer?.borderColor = AppConfig.goldColor.withAlphaComponent(0.32).cgColor
        addSubview(card)

        let emblem = NSTextField(labelWithString: "✦")
        emblem.font = NSFont.systemFont(ofSize: 34, weight: .light)
        emblem.textColor = AppConfig.goldColor
        emblem.alignment = .center
        emblem.translatesAutoresizingMaskIntoConstraints = false

        titleLabel.font = NSFont.systemFont(ofSize: 20, weight: .semibold)
        titleLabel.textColor = AppConfig.textPrimary
        titleLabel.alignment = .center
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        subtitleLabel.font = NSFont.systemFont(ofSize: 13.5, weight: .regular)
        subtitleLabel.textColor = AppConfig.textMuted
        subtitleLabel.alignment = .center
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false

        detailLabel.font = NSFont.monospacedSystemFont(ofSize: 11, weight: .regular)
        detailLabel.textColor = AppConfig.textMuted.withAlphaComponent(0.75)
        detailLabel.alignment = .center
        detailLabel.lineBreakMode = .byTruncatingMiddle
        detailLabel.translatesAutoresizingMaskIntoConstraints = false

        retryButton.bezelStyle = .rounded
        retryButton.contentTintColor = AppConfig.goldColor
        retryButton.keyEquivalent = "\r"
        retryButton.target = self
        retryButton.action = #selector(retryTapped)
        retryButton.translatesAutoresizingMaskIntoConstraints = false

        homeButton.bezelStyle = .rounded
        homeButton.target = self
        homeButton.action = #selector(homeTapped)
        homeButton.translatesAutoresizingMaskIntoConstraints = false

        let buttonStack = NSStackView(views: [retryButton, homeButton])
        buttonStack.orientation = .horizontal
        buttonStack.spacing = 12
        buttonStack.translatesAutoresizingMaskIntoConstraints = false

        let stack = NSStackView(views: [emblem, titleLabel, subtitleLabel, detailLabel, buttonStack])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)

        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: centerXAnchor),
            card.centerYAnchor.constraint(equalTo: centerYAnchor),
            card.widthAnchor.constraint(lessThanOrEqualToConstant: 440),
            card.widthAnchor.constraint(greaterThanOrEqualToConstant: 320),
            card.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 24),
            card.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -24),

            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 28),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -28),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 28),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -28),
            subtitleLabel.widthAnchor.constraint(lessThanOrEqualToConstant: 360),
            detailLabel.widthAnchor.constraint(lessThanOrEqualToConstant: 360),
        ])
    }

    func showError(_ message: String) {
        detailLabel.stringValue = message
        detailLabel.isHidden = message.isEmpty
        isHidden = false
    }

    @objc private func retryTapped() { onRetry?() }
    @objc private func homeTapped() { onHome?() }
}

// MARK: - Main Application Delegate

final class GadalkaAppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, WKNavigationDelegate, WKUIDelegate {
    private var window: NSWindow!
    private var webView: WKWebView!
    private var progressTrack: NSView!
    private var progressFill: NSView!
    private var progressWidthConstraint: NSLayoutConstraint!
    private var offlineOverlay: OfflineOverlayView!
    private var progressObservation: NSKeyValueObservation?
    private var titleObservation: NSKeyValueObservation?
    private var lastRequestedURL: URL = AppConfig.homeURL

    private let ritualStore = DailyRitualStore()
    private let notificationManager = GadalkaNotificationManager()
    private var hotkeyManager: GlobalHotkeyManager?

    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var popoverVC: GadalkaPopoverViewController!
    private var refreshTimer: Timer?
    private var notificationsMenuItem: NSMenuItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.appearance = NSAppearance(named: .darkAqua)
        setupMainMenu()
        setupWindow()
        setupStatusBarAndPopover()
        setupGlobalHotkey()
        setupNotifications()
        setupPeriodicRefresh()

        loadURL(AppConfig.homeURL)
        ritualStore.refresh()
        GadalkaTelemetry.shared.track(
            eventType: "app_open",
            target: "desktop_launch",
            screen: "today",
            metaTag: "v_\(AppConfig.version)",
            flushImmediately: true
        )
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationWillTerminate(_ notification: Notification) {
        GadalkaTelemetry.shared.flushOnTerminate()
        refreshTimer?.invalidate()
        hotkeyManager?.unregister()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        // Keep Menu Bar live strip and ⌘⇧G hotkey alive in background
        return false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showMainWindow()
        return true
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            handleDeepLink(url)
        }
    }

    // MARK: - Deep Links (gadalka://)

    private func handleDeepLink(_ url: URL) {
        guard url.scheme?.lowercased() == "gadalka" else { return }
        let route = (url.host ?? url.path).trimmingCharacters(in: CharacterSet(charactersIn: "/")).lowercased()
        let target: URL
        switch route {
        case "chat", "tatiana": target = AppConfig.chatURL
        case "tarot", "tarot78": target = AppConfig.tarotURL
        case "kumalak", "kumalak41": target = AppConfig.kumalakURL
        case "dreams", "sonnik": target = AppConfig.dreamsURL
        case "tv", "sanctuary": target = AppConfig.tvModeURL
        default: target = AppConfig.homeURL
        }
        openDestinationInMainWindow(target)
    }

    // MARK: - NSStatusBar Live Strip & Popover

    private func setupStatusBarAndPopover() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.target = self
            button.action = #selector(statusItemClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        popoverVC = GadalkaPopoverViewController(snapshot: ritualStore.current)
        popoverVC.onOpenURL = { [weak self] url in
            self?.closePopover()
            self?.openDestinationInMainWindow(url)
        }
        popoverVC.onToggleMainWindow = { [weak self] in
            self?.closePopover()
            self?.toggleMainWindow()
        }
        popoverVC.onRefresh = { [weak self] in
            self?.ritualStore.refresh()
        }
        popoverVC.onQuit = {
            NSApp.terminate(nil)
        }

        popover = NSPopover()
        popover.contentViewController = popoverVC
        popover.behavior = .transient
        popover.animates = true
        popover.appearance = NSAppearance(named: .darkAqua)

        ritualStore.onUpdate = { [weak self] snapshot in
            guard let self = self else { return }
            self.updateStatusBar(with: snapshot)
            self.popoverVC.apply(snapshot: snapshot)
            self.notificationManager.scheduleDailyRituals(with: snapshot)
        }
        updateStatusBar(with: ritualStore.current)
    }

    private func updateStatusBar(with snapshot: DailyRitualSnapshot) {
        guard let button = statusItem.button else { return }
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 12.5, weight: .medium),
        ]
        button.attributedTitle = NSAttributedString(string: snapshot.menuBarTitle, attributes: attrs)
        button.toolTip = snapshot.menuBarTooltip
    }

    @objc private func statusItemClicked(_ sender: AnyObject?) {
        guard let event = NSApp.currentEvent else {
            togglePopover()
            return
        }
        let isRightClick = event.type == .rightMouseUp
            || (event.type == .leftMouseUp && event.modifierFlags.contains(.control))
        if isRightClick {
            closePopover()
            showStatusContextMenu()
        } else {
            togglePopover()
        }
    }

    private func togglePopover() {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            GadalkaTelemetry.shared.track(
                eventType: "tab_click",
                target: "tray_popover",
                screen: "tray_popover",
                metaTag: "card_\(ritualStore.current.cardRoman)"
            )
            popoverVC.apply(snapshot: ritualStore.current)
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    private func closePopover() {
        if popover.isShown {
            popover.performClose(nil)
        }
    }

    private func showStatusContextMenu() {
        let menu = NSMenu()
        let snap = ritualStore.current

        let header = NSMenuItem(
            title: "\(snap.moonEmoji) \(snap.lunarDay) л.д. · \(snap.cardName) · Час силы \(snap.powerWindowText)",
            action: nil,
            keyEquivalent: ""
        )
        header.isEnabled = false
        menu.addItem(header)
        menu.addItem(.separator())

        let toggleItem = menu.addItem(withTitle: "Показать / Скрыть Gadalka (⌘⇧G)", action: #selector(toggleMainWindow), keyEquivalent: "")
        toggleItem.target = self
        menu.addItem(.separator())

        let chatItem = menu.addItem(withTitle: "✦ Написать Татьяне", action: #selector(openChatAndFocus), keyEquivalent: "")
        chatItem.target = self
        let todayItem = menu.addItem(withTitle: "Карта дня", action: #selector(openHomeAndFocus), keyEquivalent: "")
        todayItem.target = self
        let tarotItem = menu.addItem(withTitle: "Таро 78", action: #selector(openTarotAndFocus), keyEquivalent: "")
        tarotItem.target = self
        let kumalakItem = menu.addItem(withTitle: "Кумалак 41", action: #selector(openKumalakAndFocus), keyEquivalent: "")
        kumalakItem.target = self
        let dreamsItem = menu.addItem(withTitle: "Сонник", action: #selector(openDreamsAndFocus), keyEquivalent: "")
        dreamsItem.target = self
        menu.addItem(.separator())

        let notifToggle = menu.addItem(withTitle: "Уведомления (Карта дня и Час силы)", action: #selector(toggleNotifications), keyEquivalent: "")
        notifToggle.target = self
        notifToggle.state = notificationManager.isEnabled ? .on : .off

        let testNotif = menu.addItem(withTitle: "Показать уведомление сейчас", action: #selector(sendTestNotification), keyEquivalent: "")
        testNotif.target = self

        let refreshItem = menu.addItem(withTitle: "Обновить лунный ритм", action: #selector(refreshRitualNow), keyEquivalent: "")
        refreshItem.target = self
        menu.addItem(.separator())

        menu.addItem(withTitle: "Выход из \(AppConfig.appName)", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    // MARK: - Global Hotkey & Notifications & Refresh

    private func setupGlobalHotkey() {
        hotkeyManager = GlobalHotkeyManager { [weak self] in
            GadalkaTelemetry.shared.track(
                eventType: "tool_used",
                target: "desktop_hotkey",
                screen: "window_toggle",
                metaTag: "cmd_shift_g"
            )
            self?.toggleMainWindow()
        }
    }

    private func setupNotifications() {
        notificationManager.onOpenDestination = { [weak self] url in
            self?.openDestinationInMainWindow(url)
        }
        notificationManager.setupIfAvailable()
    }

    private func setupPeriodicRefresh() {
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 1800, repeats: true) { [weak self] _ in
            self?.ritualStore.refresh()
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(refreshRitualNow),
            name: NSWorkspace.didWakeNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(refreshRitualNow),
            name: .NSCalendarDayChanged,
            object: nil
        )
    }

    // MARK: - Window Management

    @objc private func toggleMainWindow() {
        if NSApp.isActive && window.isVisible && !window.isMiniaturized {
            NSApp.hide(nil)
        } else {
            showMainWindow()
        }
    }

    private func showMainWindow() {
        if window.isMiniaturized {
            window.deminiaturize(nil)
        }
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func openDestinationInMainWindow(_ url: URL) {
        showMainWindow()
        loadURL(url)
    }

    private func setupWindow() {
        let initialRect = NSRect(x: 0, y: 0, width: 1180, height: 820)
        let style: NSWindow.StyleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]

        window = NSWindow(contentRect: initialRect, styleMask: style, backing: .buffered, defer: false)
        window.title = AppConfig.appName
        window.titleVisibility = .visible
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = false
        window.backgroundColor = AppConfig.obsidianColor
        window.appearance = NSAppearance(named: .darkAqua)
        window.minSize = NSSize(width: 420, height: 720)
        window.collectionBehavior = [.fullScreenPrimary]
        window.delegate = self

        let container = NSView(frame: initialRect)
        container.wantsLayer = true
        container.layer?.backgroundColor = AppConfig.obsidianColor.cgColor
        window.contentView = container

        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.applicationNameForUserAgent = "GadalkaDesktop/\(AppConfig.version)"
        config.preferences.javaScriptCanOpenWindowsAutomatically = true
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        config.mediaTypesRequiringUserActionForPlayback = []

        webView = WKWebView(frame: .zero, configuration: config)
        webView.translatesAutoresizingMaskIntoConstraints = false
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.setValue(false, forKey: "drawsBackground")
        container.addSubview(webView)

        progressTrack = NSView()
        progressTrack.translatesAutoresizingMaskIntoConstraints = false
        progressTrack.wantsLayer = true
        progressTrack.layer?.backgroundColor = NSColor.clear.cgColor
        progressTrack.isHidden = true
        container.addSubview(progressTrack)

        progressFill = NSView()
        progressFill.translatesAutoresizingMaskIntoConstraints = false
        progressFill.wantsLayer = true
        progressFill.layer?.backgroundColor = AppConfig.goldColor.cgColor
        progressTrack.addSubview(progressFill)

        offlineOverlay = OfflineOverlayView()
        offlineOverlay.translatesAutoresizingMaskIntoConstraints = false
        offlineOverlay.isHidden = true
        offlineOverlay.onRetry = { [weak self] in
            self?.retryCurrentPage()
        }
        offlineOverlay.onHome = { [weak self] in
            self?.loadURL(AppConfig.homeURL)
        }
        container.addSubview(offlineOverlay)

        progressWidthConstraint = progressFill.widthAnchor.constraint(equalToConstant: 0)

        let safeTop = window.contentLayoutRect.height < window.frame.height
            ? container.safeAreaLayoutGuide.topAnchor
            : container.topAnchor

        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: safeTop),
            webView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: container.bottomAnchor),

            progressTrack.topAnchor.constraint(equalTo: safeTop),
            progressTrack.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            progressTrack.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            progressTrack.heightAnchor.constraint(equalToConstant: 2),

            progressFill.topAnchor.constraint(equalTo: progressTrack.topAnchor),
            progressFill.leadingAnchor.constraint(equalTo: progressTrack.leadingAnchor),
            progressFill.bottomAnchor.constraint(equalTo: progressTrack.bottomAnchor),
            progressWidthConstraint,

            offlineOverlay.topAnchor.constraint(equalTo: safeTop),
            offlineOverlay.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            offlineOverlay.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            offlineOverlay.bottomAnchor.constraint(equalTo: container.bottomAnchor),
        ])

        progressObservation = webView.observe(\.estimatedProgress, options: [.new]) { [weak self] view, _ in
            guard let self = self else { return }
            let progress = view.estimatedProgress
            DispatchQueue.main.async {
                if progress >= 1.0 {
                    self.progressWidthConstraint.constant = self.progressTrack.bounds.width
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                        if self.webView.estimatedProgress >= 1.0 {
                            self.progressTrack.isHidden = true
                            self.progressWidthConstraint.constant = 0
                        }
                    }
                } else {
                    self.progressTrack.isHidden = false
                    self.progressWidthConstraint.constant = max(16, self.progressTrack.bounds.width * CGFloat(progress))
                }
            }
        }

        titleObservation = webView.observe(\.title, options: [.new]) { [weak self] view, _ in
            guard let self = self else { return }
            let raw = (view.title ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            DispatchQueue.main.async {
                self.window.title = raw.isEmpty ? AppConfig.appName : raw
            }
        }

        window.center()
        window.setFrameAutosaveName("GadalkaDesktopMainWindow")
        window.makeKeyAndOrderFront(nil)
    }

    private func setupMainMenu() {
        let mainMenu = NSMenu()

        // 1. Gadalka (App Menu)
        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu(title: AppConfig.appName)
        appMenu.addItem(withTitle: "О программе \(AppConfig.appName)", action: #selector(showAboutDialog), keyEquivalent: "")
        appMenu.addItem(withTitle: "Проверить обновления…", action: #selector(checkForUpdates), keyEquivalent: "")
        appMenu.addItem(.separator())
        let notifItem = appMenu.addItem(withTitle: "Уведомления о Карте дня и Часе силы", action: #selector(toggleNotifications), keyEquivalent: "")
        notifItem.state = notificationManager.isEnabled ? .on : .off
        notificationsMenuItem = notifItem
        appMenu.addItem(withTitle: "Показать уведомление сейчас", action: #selector(sendTestNotification), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Скрыть \(AppConfig.appName)", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        let hideOthers = appMenu.addItem(withTitle: "Скрыть остальные", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        hideOthers.keyEquivalentModifierMask = [.command, .option]
        appMenu.addItem(withTitle: "Показать все", action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Завершить \(AppConfig.appName)", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        // 2. Edit Menu
        let editMenuItem = NSMenuItem()
        let editMenu = NSMenu(title: "Правка")
        editMenu.addItem(withTitle: "Отменить", action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(withTitle: "Повторить", action: Selector(("redo:")), keyEquivalent: "Z")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Вырезать", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Скопировать", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Вставить", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Выбрать всё", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editMenuItem.submenu = editMenu
        mainMenu.addItem(editMenuItem)

        // 3. View Menu
        let viewMenuItem = NSMenuItem()
        let viewMenu = NSMenu(title: "Вид")
        viewMenu.addItem(withTitle: "Назад", action: #selector(goBack), keyEquivalent: "[")
        viewMenu.addItem(withTitle: "Вперёд", action: #selector(goForward), keyEquivalent: "]")
        viewMenu.addItem(withTitle: "Обновить страницу", action: #selector(reloadPage), keyEquivalent: "r")
        viewMenu.addItem(.separator())
        viewMenu.addItem(withTitle: "Обычный масштаб", action: #selector(zoomReset), keyEquivalent: "0")
        viewMenu.addItem(withTitle: "Увеличить", action: #selector(zoomIn), keyEquivalent: "+")
        viewMenu.addItem(withTitle: "Уменьшить", action: #selector(zoomOut), keyEquivalent: "-")
        viewMenu.addItem(.separator())
        let fullScreenItem = viewMenu.addItem(withTitle: "Полноэкранный режим", action: #selector(NSWindow.toggleFullScreen(_:)), keyEquivalent: "f")
        fullScreenItem.keyEquivalentModifierMask = [.command, .control]
        viewMenuItem.submenu = viewMenu
        mainMenu.addItem(viewMenuItem)

        // 4. Rituals Menu (⌘1..⌘5)
        let ritualsMenuItem = NSMenuItem()
        let ritualsMenu = NSMenu(title: "Практики")
        let homeItem = ritualsMenu.addItem(withTitle: "Сегодня и Карта дня", action: #selector(openHome), keyEquivalent: "h")
        homeItem.keyEquivalentModifierMask = [.command, .shift]
        ritualsMenu.addItem(.separator())
        ritualsMenu.addItem(withTitle: "Таро 78", action: #selector(openTarot), keyEquivalent: "1")
        ritualsMenu.addItem(withTitle: "Кумалак 41", action: #selector(openKumalak), keyEquivalent: "2")
        ritualsMenu.addItem(withTitle: "Сонник", action: #selector(openDreams), keyEquivalent: "3")
        ritualsMenu.addItem(withTitle: "Чат с Татьяной", action: #selector(openChat), keyEquivalent: "4")
        ritualsMenu.addItem(withTitle: "Вечерний режим (ТВ)", action: #selector(openTVMode), keyEquivalent: "5")
        ritualsMenu.addItem(.separator())
        ritualsMenu.addItem(withTitle: "Обновить живую строку", action: #selector(refreshRitualNow), keyEquivalent: "l")
        ritualsMenuItem.submenu = ritualsMenu
        mainMenu.addItem(ritualsMenuItem)

        // 5. Window Menu
        let windowMenuItem = NSMenuItem()
        let windowMenu = NSMenu(title: "Окно")
        let quickToggle = windowMenu.addItem(withTitle: "Показать / Скрыть Gadalka", action: #selector(toggleMainWindow), keyEquivalent: "G")
        quickToggle.keyEquivalentModifierMask = [.command, .shift]
        windowMenu.addItem(.separator())
        windowMenu.addItem(withTitle: "Свернуть", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(withTitle: "Развернуть", action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")
        windowMenu.addItem(.separator())
        windowMenu.addItem(withTitle: "Все окна на передний план", action: #selector(NSApplication.arrangeInFront(_:)), keyEquivalent: "")
        windowMenuItem.submenu = windowMenu
        mainMenu.addItem(windowMenuItem)
        NSApp.windowsMenu = windowMenu

        // 6. Help Menu
        let helpMenuItem = NSMenuItem()
        let helpMenu = NSMenu(title: "Справка")
        helpMenu.addItem(withTitle: "Поддержка Gadalka.tv", action: #selector(openSupport), keyEquivalent: "")
        helpMenu.addItem(withTitle: "Политика конфиденциальности", action: #selector(openPrivacy), keyEquivalent: "")
        helpMenu.addItem(withTitle: "Условия использования", action: #selector(openTerms), keyEquivalent: "")
        helpMenuItem.submenu = helpMenu
        mainMenu.addItem(helpMenuItem)
        NSApp.helpMenu = helpMenu

        NSApp.mainMenu = mainMenu
    }

    private func screenKey(for url: URL) -> String {
        let p = url.path.lowercased()
        if p.contains("chat") { return "chat" }
        if p.contains("kumalak") { return "kumalak" }
        if p.contains("tarot") { return "tarot78" }
        if p.contains("sonnik") { return "dreams" }
        if p.contains("/tv") { return "tv_mode" }
        return "today"
    }

    private func loadURL(_ url: URL) {
        lastRequestedURL = url
        offlineOverlay.isHidden = true
        let nextScreen = screenKey(for: url)
        GadalkaTelemetry.shared.enterScreen(nextScreen)
        if nextScreen == "chat" {
            GadalkaTelemetry.shared.track(
                eventType: "tatiana_chat_click",
                target: "chat",
                screen: "chat",
                flushImmediately: true
            )
        } else {
            GadalkaTelemetry.shared.track(
                eventType: "tab_click",
                target: nextScreen,
                screen: nextScreen
            )
        }
        var request = URLRequest(url: url, cachePolicy: .useProtocolCachePolicy, timeoutInterval: 30)
        request.setValue("GadalkaDesktop/\(AppConfig.version)", forHTTPHeaderField: "X-Gadalka-Client")
        webView.load(request)
    }

    private func retryCurrentPage() {
        offlineOverlay.isHidden = true
        if let current = webView.url, current.scheme == "https" {
            webView.reload()
        } else {
            loadURL(lastRequestedURL)
        }
    }

    // MARK: - Actions

    @objc private func goBack() { if webView.canGoBack { webView.goBack() } }
    @objc private func goForward() { if webView.canGoForward { webView.goForward() } }
    @objc private func reloadPage() { retryCurrentPage() }
    @objc private func zoomIn() { webView.pageZoom = min(2.0, webView.pageZoom + 0.1) }
    @objc private func zoomOut() { webView.pageZoom = max(0.6, webView.pageZoom - 0.1) }
    @objc private func zoomReset() { webView.pageZoom = 1.0 }

    @objc private func openHome() { loadURL(AppConfig.homeURL) }
    @objc private func openTarot() { loadURL(AppConfig.tarotURL) }
    @objc private func openKumalak() { loadURL(AppConfig.kumalakURL) }
    @objc private func openDreams() { loadURL(AppConfig.dreamsURL) }
    @objc private func openChat() { loadURL(AppConfig.chatURL) }
    @objc private func openTVMode() { loadURL(AppConfig.tvModeURL) }

    @objc private func openHomeAndFocus() { openDestinationInMainWindow(AppConfig.homeURL) }
    @objc private func openTarotAndFocus() { openDestinationInMainWindow(AppConfig.tarotURL) }
    @objc private func openKumalakAndFocus() { openDestinationInMainWindow(AppConfig.kumalakURL) }
    @objc private func openDreamsAndFocus() { openDestinationInMainWindow(AppConfig.dreamsURL) }
    @objc private func openChatAndFocus() { openDestinationInMainWindow(AppConfig.chatURL) }

    @objc private func refreshRitualNow() { ritualStore.refresh() }

    @objc private func toggleNotifications() {
        notificationManager.isEnabled.toggle()
        notificationsMenuItem?.state = notificationManager.isEnabled ? .on : .off
        if notificationManager.isEnabled {
            notificationManager.setupIfAvailable()
            notificationManager.scheduleDailyRituals(with: ritualStore.current)
        }
    }

    @objc private func sendTestNotification() {
        notificationManager.sendInstantPreview(snapshot: ritualStore.current)
    }

    @objc private func openSupport() { NSWorkspace.shared.open(AppConfig.supportURL) }
    @objc private func openPrivacy() { NSWorkspace.shared.open(AppConfig.privacyURL) }
    @objc private func openTerms() { NSWorkspace.shared.open(AppConfig.termsURL) }

    @objc private func showAboutDialog() {
        let alert = NSAlert()
        alert.messageText = "\(AppConfig.appName) для macOS"
        alert.informativeText = "Версия \(AppConfig.version) (Universal Apple Silicon + Intel)\nЖивая строка лунного дня в меню, быстрый вызов ⌘⇧G, уведомления о Часе силы, Таро 78, Кумалак 41, сонник и личный чат с Татьяной (18+).\n\nhttps://app.gadalka.tv/"
        alert.alertStyle = .informational
        alert.addButton(withTitle: "ОК")
        alert.addButton(withTitle: "Открыть сайт")
        if alert.runModal() == .alertSecondButtonReturn {
            NSWorkspace.shared.open(AppConfig.homeURL)
        }
    }

    @objc private func checkForUpdates() {
        let task = URLSession.shared.dataTask(with: AppConfig.updateFeedURL) { data, _, error in
            DispatchQueue.main.async {
                let alert = NSAlert()
                if let error = error {
                    alert.messageText = "Не удалось проверить обновления"
                    alert.informativeText = error.localizedDescription
                    alert.runModal()
                    return
                }
                guard
                    let data = data,
                    let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                    let latest = obj["version"] as? String
                else {
                    alert.messageText = "Проверка обновлений недоступна"
                    alert.informativeText = "Не удалось прочитать сведения о последнем выпуске."
                    alert.runModal()
                    return
                }

                if latest == AppConfig.version {
                    alert.messageText = "У вас актуальная версия"
                    alert.informativeText = "\(AppConfig.appName) \(AppConfig.version) — последняя версия для macOS."
                    alert.runModal()
                } else {
                    alert.messageText = "Доступно обновление (\(latest))"
                    alert.informativeText = "Новая версия \(latest) готова к загрузке с Gadalka.tv."
                    alert.addButton(withTitle: "Скачать обновление")
                    alert.addButton(withTitle: "Позже")
                    if alert.runModal() == .alertFirstButtonReturn,
                       let urlStr = obj["url"] as? String,
                       let dlURL = URL(string: urlStr) {
                        NSWorkspace.shared.open(dlURL)
                    }
                }
            }
        }
        task.resume()
    }

    // MARK: - WKNavigationDelegate

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }

        if let scheme = url.scheme?.lowercased(), scheme != "http" && scheme != "https" {
            if scheme == "gadalka" {
                handleDeepLink(url)
                decisionHandler(.cancel)
            } else if scheme == "about" || scheme == "blob" || scheme == "data" {
                decisionHandler(.allow)
            } else {
                NSWorkspace.shared.open(url)
                decisionHandler(.cancel)
            }
            return
        }

        if navigationAction.targetFrame == nil {
            if let host = url.host?.lowercased(), AppConfig.allowedInAppHosts.contains(host) {
                webView.load(navigationAction.request)
            } else {
                NSWorkspace.shared.open(url)
            }
            decisionHandler(.cancel)
            return
        }

        if let host = url.host?.lowercased(), !AppConfig.allowedInAppHosts.contains(host),
           navigationAction.navigationType == .linkActivated {
            NSWorkspace.shared.open(url)
            decisionHandler(.cancel)
            return
        }

        if let targetFrame = navigationAction.targetFrame, targetFrame.isMainFrame {
            lastRequestedURL = url
        }
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        offlineOverlay.isHidden = true
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        handleLoadError(error)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        handleLoadError(error)
    }

    private func handleLoadError(_ error: Error) {
        let nsErr = error as NSError
        if nsErr.domain == NSURLErrorDomain && nsErr.code == NSURLErrorCancelled { return }
        if nsErr.domain == "WebKitErrorDomain" && nsErr.code == 102 { return }
        offlineOverlay.showError(nsErr.localizedDescription)
    }

    // MARK: - WKUIDelegate

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = navigationAction.request.url {
            if let host = url.host?.lowercased(), AppConfig.allowedInAppHosts.contains(host) {
                webView.load(navigationAction.request)
            } else {
                NSWorkspace.shared.open(url)
            }
        }
        return nil
    }

    func webView(_ webView: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping ([URL]?) -> Void) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = parameters.allowsDirectories
        panel.allowsMultipleSelection = parameters.allowsMultipleSelection
        panel.beginSheetModal(for: window) { response in
            completionHandler(response == .OK ? panel.urls : nil)
        }
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let alert = NSAlert()
        alert.messageText = AppConfig.appName
        alert.informativeText = message
        alert.addButton(withTitle: "ОК")
        alert.beginSheetModal(for: window) { _ in completionHandler() }
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let alert = NSAlert()
        alert.messageText = AppConfig.appName
        alert.informativeText = message
        alert.addButton(withTitle: "ОК")
        alert.addButton(withTitle: "Отмена")
        alert.beginSheetModal(for: window) { response in
            completionHandler(response == .alertFirstButtonReturn)
        }
    }

    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (String?) -> Void) {
        let alert = NSAlert()
        alert.messageText = AppConfig.appName
        alert.informativeText = prompt
        let input = NSTextField(frame: NSRect(x: 0, y: 0, width: 280, height: 24))
        input.stringValue = defaultText ?? ""
        alert.accessoryView = input
        alert.addButton(withTitle: "ОК")
        alert.addButton(withTitle: "Отмена")
        alert.beginSheetModal(for: window) { response in
            completionHandler(response == .alertFirstButtonReturn ? input.stringValue : nil)
        }
    }
}

@main
enum GadalkaDesktopEntry {
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        let delegate = GadalkaAppDelegate()
        app.delegate = delegate
        app.run()
    }
}
