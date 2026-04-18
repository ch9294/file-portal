import Foundation

public struct AppSettings: Codable, Equatable, Sendable {
    public var folders: [ConfiguredFolder]
    public var hotkey: GlobalShortcut
    public var hudWidth: Double?

    public init(
        folders: [ConfiguredFolder] = [],
        hotkey: GlobalShortcut = .default,
        hudWidth: Double? = nil
    ) {
        self.folders = folders
        self.hotkey = hotkey
        self.hudWidth = hudWidth
    }
}
