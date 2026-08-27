import CSQLite
import Foundation
import TOMLKit

struct OfficialCodexCredential: Sendable {
  let accessToken: String
  let accountID: String?
}

struct Sub2APICredential: Sendable {
  let baseURL: URL
  let apiKey: String
}

enum QueryTarget: Sendable {
  case codexOfficial(ProviderDescriptor, OfficialCodexCredential)
  case codexSub2API(ProviderDescriptor, Sub2APICredential)
  case claudeOfficial(ProviderDescriptor)

  var descriptor: ProviderDescriptor {
    switch self {
    case .codexOfficial(let descriptor, _), .codexSub2API(let descriptor, _),
      .claudeOfficial(let descriptor):
      descriptor
    }
  }
}

private struct CodexConfiguration: Decodable {
  let modelProvider: String?
  let modelProviders: [String: CodexModelProvider]?

  enum CodingKeys: String, CodingKey {
    case modelProvider = "model_provider"
    case modelProviders = "model_providers"
  }
}

private struct CodexModelProvider: Decodable {
  let baseURL: String?
  let experimentalBearerToken: String?

  enum CodingKeys: String, CodingKey {
    case baseURL = "base_url"
    case experimentalBearerToken = "experimental_bearer_token"
  }
}

public struct CCSwitchRepository: Sendable {
  public static let defaultDatabaseURL = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent(".cc-switch/cc-switch.db")

  public let databaseURL: URL

  public init(databaseURL: URL = CCSwitchRepository.defaultDatabaseURL) {
    self.databaseURL = databaseURL
  }

  public func providers() throws -> [ProviderDescriptor] {
    try loadTargets().map(\.descriptor)
  }

  func loadTargets() throws -> [QueryTarget] {
    guard FileManager.default.fileExists(atPath: databaseURL.path) else {
      throw UsageError(
        code: "ccswitch_db_not_found",
        message: "CC Switch database not found at \(databaseURL.path)")
    }

    var connection: OpaquePointer?
    let flags = SQLITE_OPEN_READONLY | SQLITE_OPEN_NOMUTEX
    guard sqlite3_open_v2(databaseURL.path, &connection, flags, nil) == SQLITE_OK, let connection
    else {
      let message = connection.map { String(cString: sqlite3_errmsg($0)) } ?? "unknown SQLite error"
      if connection != nil { sqlite3_close(connection) }
      throw UsageError(code: "ccswitch_db_open_failed", message: message)
    }
    defer { sqlite3_close(connection) }

    let sql = """
      SELECT id, app_type, name, settings_config, category, is_current, meta
      FROM providers
      WHERE app_type IN ('codex', 'claude')
      ORDER BY app_type, COALESCE(sort_index, 2147483647), name
      """
    var statement: OpaquePointer?
    guard sqlite3_prepare_v2(connection, sql, -1, &statement, nil) == SQLITE_OK, let statement
    else {
      throw UsageError(
        code: "ccswitch_query_failed", message: String(cString: sqlite3_errmsg(connection)))
    }
    defer { sqlite3_finalize(statement) }

    var targets: [QueryTarget] = []
    while sqlite3_step(statement) == SQLITE_ROW {
      guard
        let id = columnText(statement, 0),
        let appType = columnText(statement, 1),
        let name = columnText(statement, 2)
      else { continue }

      let settingsData = Data((columnText(statement, 3) ?? "{}").utf8)
      let settings =
        (try? JSONSerialization.jsonObject(with: settingsData)) as? [String: Any] ?? [:]
      let category = columnText(statement, 4)
      let isCurrent = sqlite3_column_int(statement, 5) == 1

      if appType == AppKind.claude.rawValue {
        guard category == "official", isCurrent else { continue }
        let descriptor = ProviderDescriptor(
          id: id,
          name: name,
          app: .claude,
          kind: .officialSubscription,
          isCurrent: true
        )
        targets.append(.claudeOfficial(descriptor))
        continue
      }

      guard appType == AppKind.codex.rawValue else { continue }
      // codex-backend gives the active model provider's direct token precedence.
      // Some direct providers retain stale ChatGPT auth data in settings_config.
      if let credential = parseSub2APICredential(settings) {
        let descriptor = ProviderDescriptor(
          id: id,
          name: name,
          app: .codex,
          kind: .sub2api,
          isCurrent: isCurrent
        )
        targets.append(.codexSub2API(descriptor, credential))
        continue
      }

      if category == "official", let credential = parseOfficialCodexCredential(settings) {
        let descriptor = ProviderDescriptor(
          id: id,
          name: name,
          app: .codex,
          kind: .officialSubscription,
          isCurrent: isCurrent
        )
        targets.append(.codexOfficial(descriptor, credential))
      }
    }
    return targets
  }
}

private func columnText(_ statement: OpaquePointer, _ index: Int32) -> String? {
  guard let value = sqlite3_column_text(statement, index) else { return nil }
  return String(cString: value)
}

private func parseOfficialCodexCredential(_ settings: [String: Any]) -> OfficialCodexCredential? {
  let auth: [String: Any]?
  if let object = settings["auth"] as? [String: Any] {
    auth = object
  } else if let text = settings["auth"] as? String,
    let data = text.data(using: .utf8)
  {
    auth = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
  } else {
    auth = nil
  }

  guard
    let auth,
    (auth["auth_mode"] as? String) == "chatgpt",
    let tokens = auth["tokens"] as? [String: Any],
    let accessToken = tokens["access_token"] as? String,
    !accessToken.isEmpty
  else { return nil }

  return OfficialCodexCredential(
    accessToken: accessToken,
    accountID: (tokens["account_id"] as? String).flatMap { $0.isEmpty ? nil : $0 }
  )
}

private func parseSub2APICredential(_ settings: [String: Any]) -> Sub2APICredential? {
  guard let configText = settings["config"] as? String else { return nil }
  guard let table = try? TOMLTable(string: configText) else { return nil }
  guard let config = try? TOMLDecoder().decode(CodexConfiguration.self, from: table) else {
    return nil
  }
  guard
    let providerID = config.modelProvider,
    let provider = config.modelProviders?[providerID],
    let rawBaseURL = provider.baseURL,
    let token = provider.experimentalBearerToken,
    !token.isEmpty,
    let usageURL = sub2APIUsageURL(from: rawBaseURL)
  else { return nil }

  return Sub2APICredential(baseURL: usageURL, apiKey: token)
}

private func sub2APIUsageURL(from rawBaseURL: String) -> URL? {
  guard var components = URLComponents(string: rawBaseURL) else { return nil }
  guard components.scheme != nil, components.host != nil else { return nil }
  components.path = "/v1/usage"
  components.query = nil
  components.fragment = nil
  return components.url
}
