import Foundation
import Security

/// A saved workout as the Top Shelf shows it.
struct TopShelfWorkout: Codable, Hashable {
    var id: String      // WorkoutRecipe.id
    var title: String   // e.g. "Monday Tabata"
    var kind: String    // WorkoutKind raw value; picks the card image
}

/// Hands the saved-workout list from the app to the Top Shelf extension.
///
/// Apps usually share data with their extensions through an App Group, but free
/// Apple IDs can't use App Groups. Keychain Sharing works with any account, so the
/// list lives in one small keychain item in an access group both targets share
/// (see `Config/*.entitlements`).
///
/// This file is compiled into both the app and the extension.
enum TopShelfStore {
    static let urlScheme = "workouttimer"

    private static let service = "WorkoutTimer.TopShelf"
    private static let account = "savedWorkouts"

    /// The link a Top Shelf card opens: `workouttimer://start/<id>`.
    static func startURL(for id: String) -> URL {
        URL(string: "\(urlScheme)://start/\(id)")!
    }

    private static var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }

    static func save(_ workouts: [TopShelfWorkout]) {
        let data = (try? JSONEncoder().encode(workouts)) ?? Data()
        SecItemDelete(baseQuery as CFDictionary)
        var item = baseQuery
        item[kSecValueData as String] = data
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        // Lands in the first access group in the entitlements: the shared one.
        SecItemAdd(item as CFDictionary, nil)
    }

    static func load() -> [TopShelfWorkout] {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return [] }
        return (try? JSONDecoder().decode([TopShelfWorkout].self, from: data)) ?? []
    }
}
