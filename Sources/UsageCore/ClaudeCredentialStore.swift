import Foundation
import Security

struct ClaudeCredential: Sendable {
  let accessToken: String
  let expiresAt: Date?
}

protocol ClaudeCredentialLoading: Sendable {
  func load() throws -> ClaudeCredential
}

public struct ClaudeCredentialStore: ClaudeCredentialLoading, Sendable {
  public init() {}

  func load() throws -> ClaudeCredential {
    if let keychainData = try readKeychain() {
      return try parse(keychainData)
    }

    let fileURL = FileManager.default.homeDirectoryForCurrentUser
      .appendingPathComponent(".claude/.credentials.json")
    guard let data = try? Data(contentsOf: fileURL) else {
      throw UsageError(
        code: "claude_credentials_not_found",
        message:
          "Claude official credentials were not found in Keychain or ~/.claude/.credentials.json")
    }
    return try parse(data)
  }

  private func readKeychain() throws -> Data? {
    let query: [CFString: Any] = [
      kSecClass: kSecClassGenericPassword,
      kSecAttrService: "Claude Code-credentials",
      kSecReturnData: true,
      kSecMatchLimit: kSecMatchLimitOne,
    ]
    var result: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &result)
    if status == errSecItemNotFound { return nil }
    guard status == errSecSuccess else {
      throw UsageError(
        code: "claude_keychain_failed",
        message: "Unable to read Claude official credentials from Keychain (OSStatus \(status))")
    }
    return result as? Data
  }

  private func parse(_ data: Data) throws -> ClaudeCredential {
    guard
      let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
      let oauth = (root["claudeAiOauth"] ?? root["claude.ai_oauth"]) as? [String: Any],
      let accessToken = oauth["accessToken"] as? String,
      !accessToken.isEmpty
    else {
      throw UsageError(
        code: "claude_credentials_invalid",
        message: "Claude official credential JSON does not contain claudeAiOauth.accessToken")
    }

    let expiresAt: Date?
    if let milliseconds = oauth["expiresAt"] as? Double {
      expiresAt = Date(
        timeIntervalSince1970: milliseconds > 1_000_000_000_000 ? milliseconds / 1000 : milliseconds
      )
    } else if let milliseconds = oauth["expiresAt"] as? Int64 {
      expiresAt = Date(
        timeIntervalSince1970: Double(
          milliseconds > 1_000_000_000_000 ? milliseconds / 1000 : milliseconds))
    } else if let string = oauth["expiresAt"] as? String {
      expiresAt = ISO8601DateFormatter().date(from: string)
    } else {
      expiresAt = nil
    }

    return ClaudeCredential(accessToken: accessToken, expiresAt: expiresAt)
  }
}
