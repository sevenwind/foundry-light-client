import AppKit

/// Движок окна игры: встроенный WebKit или внешний Chromium-браузер в app-режиме
enum Engine: String, CaseIterable {
    case safari, chrome

    var title: String { self == .safari ? "Safari" : "Chrome" }

    private static let defaultsKey = "engine"
    static var saved: Engine {
        get { UserDefaults.standard.string(forKey: defaultsKey).flatMap(Engine.init) ?? .safari }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: defaultsKey) }
    }
}

/// Открывает сервер в установленном Chromium-браузере: окно без вкладок и адресной строки,
/// отдельный профиль Foundry Lite, чтобы не смешивать вход и кэш с личным браузером
enum ChromiumLauncher {
    /// В порядке предпочтения: первый установленный и будет использован
    private static let bundleIDs = [
        "com.google.Chrome",
        "org.chromium.Chromium",
        "com.brave.Browser",
        "com.microsoft.edgemac",
        "com.vivaldi.Vivaldi",
    ]

    enum LaunchError: LocalizedError {
        case notInstalled
        var errorDescription: String? {
            "Не найден Chromium-браузер: установите Google Chrome, Chromium, Brave, Edge или Vivaldi."
        }
    }

    static var browserURL: URL? {
        bundleIDs.lazy.compactMap { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) }.first
    }

    private static var profileDir: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("FoundryLite/Chromium", isDirectory: true)
    }

    /// Повторный запуск с тем же профилем передаётся уже открытому экземпляру и открывает в нём новое окно
    static func open(_ url: URL, completion: @escaping (Error?) -> Void) {
        guard let browser = browserURL else { return completion(LaunchError.notInstalled) }
        let config = NSWorkspace.OpenConfiguration()
        // Иначе LaunchServices просто активирует уже запущенный личный браузер и проигнорирует аргументы
        config.createsNewApplicationInstance = true
        config.arguments = [
            "--user-data-dir=\(profileDir.path)",
            "--app=\(url.absoluteString)",
            "--no-first-run",
            "--no-default-browser-check",
            "--autoplay-policy=no-user-gesture-required",  // звуки и музыка Foundry без клика
        ]
        NSWorkspace.shared.openApplication(at: browser, configuration: config) { _, error in
            DispatchQueue.main.async { completion(error) }
        }
    }
}
