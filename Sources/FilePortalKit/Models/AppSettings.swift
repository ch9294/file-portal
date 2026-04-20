import Foundation

public struct AppSettings: Codable, Equatable, Sendable {
    public var folders: [ConfiguredFolder]
    public var hotkey: GlobalShortcut

    public init(
        folders: [ConfiguredFolder] = [],
        hotkey: GlobalShortcut = .default
    ) {
        self.folders = folders
        self.hotkey = hotkey
    }
}
