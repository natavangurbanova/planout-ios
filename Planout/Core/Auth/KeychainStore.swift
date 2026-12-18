//
//  KeychainStore.swift
//  Planout
//

import Foundation
import Security

nonisolated enum KeychainStore {

    private static let service = "com.natavangurbanova.Planout.auth"

    enum Key: String, CaseIterable {
        case session
        case appleIdentityToken
        case googleRefreshToken
    }

    static func save(_ data: Data, for key: Key) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key.rawValue,
        ]

        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]

        let status = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if status == errSecItemNotFound {
            SecItemAdd(query.merging(attributes) { $1 } as CFDictionary, nil)
        }
    }

    static func read(_ key: Key) -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key.rawValue,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]

        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess else {
            return nil
        }
        return item as? Data
    }

    static func delete(_ key: Key) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key.rawValue,
        ]
        SecItemDelete(query as CFDictionary)
    }

    static func deleteAll() {
        Key.allCases.forEach(delete)
    }

    static func save(_ value: some Encodable, for key: Key) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        save(data, for: key)
    }

    static func read<T: Decodable>(_ type: T.Type, for key: Key) -> T? {
        guard let data = read(key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    static func saveString(_ value: String, for key: Key) {
        save(Data(value.utf8), for: key)
    }
}
