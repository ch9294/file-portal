import Foundation

public final class FolderStore {
    public private(set) var settings: AppSettings

    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    private let storageKey: String

    public init(defaults: UserDefaults = .standard, storageKey: String = "file-portal.settings") {
        self.defaults = defaults
        self.storageKey = storageKey

        if let data = defaults.data(forKey: storageKey),
           let settings = try? decoder.decode(AppSettings.self, from: data) {
            self.settings = FolderStore.normalize(settings: settings)
        } else {
            self.settings = AppSettings()
        }
    }

    public func addFolder(url: URL) {
        guard !settings.folders.contains(where: { $0.url == url }) else {
            return
        }

        settings.folders.append(ConfiguredFolder(url: url, displayOrder: settings.folders.count))
        persist()
    }

    public func removeFolders(atOffsets offsets: IndexSet) {
        for offset in offsets.sorted(by: >) {
            guard settings.folders.indices.contains(offset) else {
                continue
            }
            settings.folders.remove(at: offset)
        }
        settings = Self.normalize(settings: settings)
        persist()
    }

    public func moveFolders(fromOffsets offsets: IndexSet, toOffset destination: Int) {
        let movingItems = offsets.compactMap { index in
            settings.folders.indices.contains(index) ? settings.folders[index] : nil
        }

        removeFolders(atOffsets: offsets)

        let clampedDestination = min(max(destination - offsets.filter { $0 < destination }.count, 0), settings.folders.count)
        settings.folders.insert(contentsOf: movingItems, at: clampedDestination)
        settings = Self.normalize(settings: settings)
        persist()
    }

    public func updateHotkey(_ hotkey: GlobalShortcut) {
        settings.hotkey = hotkey
        persist()
    }

    public func updateHUDWidth(_ hudWidth: Double?) {
        settings.hudWidth = hudWidth
        persist()
    }

    private func persist() {
        settings = Self.normalize(settings: settings)
        guard let data = try? encoder.encode(settings) else {
            return
        }
        defaults.set(data, forKey: storageKey)
    }

    private static func normalize(settings: AppSettings) -> AppSettings {
        AppSettings(
            folders: settings.folders.enumerated().map { index, folder in
                ConfiguredFolder(id: folder.id, url: folder.url, displayOrder: index)
            },
            hotkey: settings.hotkey,
            hudWidth: settings.hudWidth
        )
    }
}
