import Foundation

enum AppInfo {
    static let name = "MenuAnywhere"
    static let bundleID = "com.example.menuanywhere"
    static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }
}
