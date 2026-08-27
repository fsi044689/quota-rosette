import Foundation

struct CodexOfficialUsageClient: Sendable {
  let http: any HTTPClient

  init(http: any HTTPClient = URLSessionHTTPClient()) {
    self.http = http
  }

  func query(provider: ProviderDescriptor, credential: OfficialCodexCredential) async
    -> ProviderUsage
  {
    do {
      var request = URLRequest(url: URL(string: "https://chatgpt.com/backend-api/wham/usage")!)
      request.timeoutInterval = 15
      request.setValue("Bearer \(credential.accessToken)", forHTTPHeaderField: "Authorization")
      request.setValue("codex-cli", forHTTPHeaderField: "User-Agent")
      request.setValue("application/json", forHTTPHeaderField: "Accept")
      if let accountID = credential.accountID {
        request.setValue(accountID, forHTTPHeaderField: "ChatGPT-Account-Id")
      }

      let response = try await http.send(request)
      guard (200..<300).contains(response.statusCode) else {
        return .failure(
          provider: provider,
          error: responseError(statusCode: response.statusCode, service: "Codex"))
      }
      let decoder = JSONDecoder()
      decoder.keyDecodingStrategy = .convertFromSnakeCase
      let payload = try decoder.decode(CodexUsagePayload.self, from: response.data)
      let windows = [payload.rateLimit?.primaryWindow, payload.rateLimit?.secondaryWindow]
        .compactMap { $0 }
        .compactMap { window -> UsageWindow? in
          guard let utilization = window.usedPercent else { return nil }
          return UsageWindow(
            name: tierName(seconds: window.limitWindowSeconds),
            utilization: utilization,
            resetsAt: window.resetAt.map(isoTimestamp),
            windowSeconds: window.limitWindowSeconds
          )
        }
      let details = OfficialDetails(
        planType: payload.planType,
        allowed: payload.rateLimit?.allowed,
        limitReached: payload.rateLimit?.limitReached,
        creditBalance: payload.credits?.balance,
        hasCredits: payload.credits?.hasCredits,
        unlimitedCredits: payload.credits?.unlimited,
        resetCreditsAvailable: payload.rateLimitResetCredits?.availableCount
      )
      return ProviderUsage(
        provider: provider,
        status: .ok,
        planName: payload.planType,
        windows: windows,
        official: details
      )
    } catch {
      return .failure(provider: provider, error: requestFailure(error))
    }
  }
}

struct ClaudeOfficialUsageClient: Sendable {
  let http: any HTTPClient
  let credentialStore: any ClaudeCredentialLoading

  init(
    http: any HTTPClient = URLSessionHTTPClient(),
    credentialStore: any ClaudeCredentialLoading = ClaudeCredentialStore()
  ) {
    self.http = http
    self.credentialStore = credentialStore
  }

  func query(provider: ProviderDescriptor) async -> ProviderUsage {
    do {
      let credential = try credentialStore.load()
      var request = URLRequest(url: URL(string: "https://api.anthropic.com/api/oauth/usage")!)
      request.timeoutInterval = 15
      request.setValue("Bearer \(credential.accessToken)", forHTTPHeaderField: "Authorization")
      request.setValue("oauth-2025-04-20", forHTTPHeaderField: "anthropic-beta")
      request.setValue("application/json", forHTTPHeaderField: "Accept")

      let response = try await http.send(request)
      guard (200..<300).contains(response.statusCode) else {
        return .failure(
          provider: provider,
          error: responseError(statusCode: response.statusCode, service: "Claude"))
      }
      guard let root = try JSONSerialization.jsonObject(with: response.data) as? [String: Any]
      else {
        throw UsageError(
          code: "invalid_response", message: "Claude usage response was not a JSON object")
      }

      let windows = root.compactMap { key, value -> UsageWindow? in
        guard key != "extra_usage", let window = value as? [String: Any] else { return nil }
        guard let utilization = number(window["utilization"]) else { return nil }
        return UsageWindow(
          name: key,
          utilization: utilization,
          resetsAt: window["resets_at"] as? String
        )
      }.sorted { tierOrder($0.name) < tierOrder($1.name) }

      let extra: ExtraUsage?
      if let object = root["extra_usage"] as? [String: Any] {
        extra = ExtraUsage(
          isEnabled: object["is_enabled"] as? Bool ?? false,
          monthlyLimit: number(object["monthly_limit"]),
          usedCredits: number(object["used_credits"]),
          utilization: number(object["utilization"]),
          currency: object["currency"] as? String
        )
      } else {
        extra = nil
      }

      return ProviderUsage(
        provider: provider,
        status: .ok,
        planName: "Claude Official",
        windows: windows,
        extraUsage: extra,
        official: OfficialDetails(
          planType: nil,
          allowed: nil,
          limitReached: nil,
          creditBalance: nil,
          hasCredits: nil,
          unlimitedCredits: nil,
          resetCreditsAvailable: nil
        )
      )
    } catch {
      return .failure(provider: provider, error: requestFailure(error))
    }
  }
}

private struct CodexUsagePayload: Decodable {
  let planType: String?
  let rateLimit: CodexRateLimit?
  let credits: CodexCredits?
  let rateLimitResetCredits: CodexResetCredits?
}

private struct CodexRateLimit: Decodable {
  let allowed: Bool?
  let limitReached: Bool?
  let primaryWindow: CodexRateLimitWindow?
  let secondaryWindow: CodexRateLimitWindow?
}

private struct CodexRateLimitWindow: Decodable {
  let usedPercent: Double?
  let limitWindowSeconds: Int?
  let resetAt: Int?
}

private struct CodexCredits: Decodable {
  let hasCredits: Bool?
  let unlimited: Bool?
  let balance: String?
}

private struct CodexResetCredits: Decodable {
  let availableCount: Int?
}

private func tierName(seconds: Int?) -> String {
  switch seconds {
  case 18_000: "five_hour"
  case 604_800: "seven_day"
  case 2_592_000: "30_day"
  case .some(let value) where value >= 86_400: "\(value / 86_400)_day"
  case .some(let value): "\(value / 3_600)_hour"
  case nil: "unknown"
  }
}

private func isoTimestamp(_ timestamp: Int) -> String {
  ISO8601DateFormatter().string(from: Date(timeIntervalSince1970: TimeInterval(timestamp)))
}

private func number(_ value: Any?) -> Double? {
  (value as? NSNumber)?.doubleValue
}

private func tierOrder(_ name: String) -> String {
  let order = [
    "five_hour": "00", "seven_day": "01", "seven_day_opus": "02", "seven_day_sonnet": "03",
  ]
  return (order[name] ?? "99") + name
}
