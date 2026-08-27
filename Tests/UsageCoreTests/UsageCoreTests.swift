import CSQLite
import Foundation
import Testing

@testable import UsageCore

private struct MockHTTPClient: HTTPClient {
  let responses: [String: Data]

  func send(_ request: URLRequest) async throws -> HTTPResponse {
    let key = request.url!.host! + request.url!.path
    guard let data = responses[key] else {
      throw UsageError(code: "unexpected_url", message: key)
    }
    return HTTPResponse(statusCode: 200, data: data)
  }
}

private struct MockClaudeCredentialStore: ClaudeCredentialLoading {
  func load() throws -> ClaudeCredential {
    ClaudeCredential(accessToken: "claude-secret", expiresAt: nil)
  }
}

private struct PartialFailureHTTPClient: HTTPClient {
  let successes: MockHTTPClient

  func send(_ request: URLRequest) async throws -> HTTPResponse {
    if request.url?.host == "sub.example.test" {
      throw URLError(.timedOut)
    }
    return try await successes.send(request)
  }
}

@Test("CC Switch classification keeps one Codex source and only current official Claude")
func providerClassification() throws {
  let fixture = try DatabaseFixture()
  let providers = try CCSwitchRepository(databaseURL: fixture.url).providers()

  #expect(providers.count == 3)
  #expect(providers.contains { $0.id == "codex-official" && $0.kind == .officialSubscription })
  #expect(providers.contains { $0.id == "codex-sub2api" && $0.kind == .sub2api })
  #expect(providers.contains { $0.id == "claude-official" && $0.app == .claude })
  #expect(!providers.contains { $0.id == "claude-other" })
}

@Test("Unified query normalizes all three monitored provider types without leaking credentials")
func unifiedQuery() async throws {
  let fixture = try DatabaseFixture()
  let responses = [
    "chatgpt.com/backend-api/wham/usage": Data(
      #"{"plan_type":"plus","rate_limit":{"allowed":true,"limit_reached":false,"primary_window":{"used_percent":12,"limit_window_seconds":604800,"reset_at":1800000000}},"credits":{"has_credits":false,"unlimited":false,"balance":"0"}}"#
        .utf8),
    "sub.example.test/v1/usage": Data(
      #"{"mode":"unrestricted","isValid":true,"planName":"Personal","remaining":42.5,"unit":"USD","usage":{"today":{"requests":2,"total_tokens":100,"cost":1.5},"total":{"requests":10,"total_tokens":500,"cost":8.5},"rpm":1,"tpm":100},"daily_usage":[],"model_stats":[]}"#
        .utf8),
    "api.anthropic.com/api/oauth/usage": Data(
      #"{"five_hour":{"utilization":7,"resets_at":"2026-08-25T13:20:00Z"},"seven_day":{"utilization":25,"resets_at":"2026-08-30T21:00:00Z"},"extra_usage":{"is_enabled":false}}"#
        .utf8),
  ]
  let monitor = UsageMonitor(
    repository: CCSwitchRepository(databaseURL: fixture.url),
    http: MockHTTPClient(responses: responses),
    claudeCredentialStore: MockClaudeCredentialStore()
  )

  let snapshot = try await monitor.query()
  #expect(snapshot.providers.count == 3)
  #expect(snapshot.providers.allSatisfy { $0.status == .ok })
  #expect(
    snapshot.providers.first { $0.provider.id == "codex-sub2api" }?.balance?.remaining == 42.5)
  #expect(snapshot.providers.first { $0.provider.id == "claude-official" }?.windows.count == 2)

  let encoded = String(decoding: try JSONEncoder().encode(snapshot), as: UTF8.self)
  #expect(!encoded.contains("codex-secret"))
  #expect(!encoded.contains("sub2api-secret"))
  #expect(!encoded.contains("claude-secret"))
}

@Test("One provider failure does not discard successful provider results")
func partialFailureIsolation() async throws {
  let fixture = try DatabaseFixture()
  let successfulResponses = MockHTTPClient(responses: [
    "chatgpt.com/backend-api/wham/usage": Data(
      #"{"plan_type":"plus","rate_limit":{"primary_window":{"used_percent":1,"limit_window_seconds":604800}}}"#
        .utf8),
    "api.anthropic.com/api/oauth/usage": Data(#"{"five_hour":{"utilization":2}}"#.utf8),
  ])
  let monitor = UsageMonitor(
    repository: CCSwitchRepository(databaseURL: fixture.url),
    http: PartialFailureHTTPClient(successes: successfulResponses),
    claudeCredentialStore: MockClaudeCredentialStore()
  )

  let snapshot = try await monitor.query()
  #expect(snapshot.providers.count == 3)
  #expect(snapshot.providers.filter { $0.status == .ok }.count == 2)
  let failure = snapshot.providers.first { $0.provider.id == "codex-sub2api" }
  #expect(failure?.status == .error)
  #expect(failure?.error?.transient == true)
}

/// Sub2API 惰性 daily 的确定性测试夹具：固定时区 + 固定时刻，不依赖真实当天。
private let sub2APITimeZone = TimeZone(identifier: "Asia/Shanghai")!

private var sub2APICalendar: Calendar {
  var calendar = Calendar(identifier: .gregorian)
  calendar.timeZone = sub2APITimeZone
  return calendar
}

/// 2026 年 8 月 `day` 日 09:00（Asia/Shanghai）。
private func sub2APIDate(_ day: Int) -> Date {
  var components = DateComponents()
  components.year = 2026
  components.month = 8
  components.day = day
  components.hour = 9
  components.timeZone = sub2APITimeZone
  return sub2APICalendar.date(from: components)!
}

private func sub2APIUsage(json: String, now: Date) async -> ProviderUsage {
  let provider = ProviderDescriptor(
    id: "sub2api",
    name: "Sub2API",
    app: .codex,
    kind: .sub2api,
    isCurrent: true
  )
  let client = Sub2APIUsageClient(
    http: MockHTTPClient(responses: ["sub.example.test/v1/usage": Data(json.utf8)]),
    now: { now },
    calendar: sub2APICalendar
  )
  return await client.query(
    provider: provider,
    credential: Sub2APICredential(
      baseURL: URL(string: "https://sub.example.test/v1/usage")!,
      apiKey: "test-secret"
    )
  )
}

@Test("Sub2API zeroes subscription daily only on a server-confirmed idle day")
func sub2APIResetsSubscriptionDailyOnConfirmedIdleDay() async throws {
  // 真机证据：新的一天尚无首笔用量时，服务端惰性保留上一日的 subscription daily，
  // 同时 usage.today 全零、最新 dated row 停在昨天且金额与残留值一致。
  let response = """
    {"subscription":{"daily_usage_usd":61.02798348,"daily_limit_usd":200,\
    "weekly_usage_usd":420.5,"weekly_limit_usd":1000,\
    "monthly_usage_usd":1200.25,"monthly_limit_usd":4000},\
    "usage":{"today":{"requests":0,"total_tokens":0,"actual_cost":0}},\
    "daily_usage":[{"date":"2026-08-25","actual_cost":58.4},\
    {"date":"2026-08-26","actual_cost":61.02798348}]}
    """
  let usage = await sub2APIUsage(json: response, now: sub2APIDate(27))

  #expect(usage.status == .ok)
  #expect(usage.sub2api?.subscription?.dailyUsageUSD == 0)
  // 只有 daily 已用被归零，limit 与周/月字段、原始 daily rows、today 一律原样保留。
  #expect(usage.sub2api?.subscription?.dailyLimitUSD == 200)
  #expect(usage.sub2api?.subscription?.weeklyUsageUSD == 420.5)
  #expect(usage.sub2api?.subscription?.weeklyLimitUSD == 1000)
  #expect(usage.sub2api?.subscription?.monthlyUsageUSD == 1200.25)
  #expect(usage.sub2api?.subscription?.monthlyLimitUSD == 4000)
  #expect(usage.sub2api?.dailyUsage.map(\.date) == ["2026-08-25", "2026-08-26"])
  #expect(usage.sub2api?.today?.actualCost == 0)
}

@Test("Sub2API keeps the reported subscription daily when the idle-day proof is incomplete")
func sub2APIKeepsSubscriptionDailyWithoutIdleDayProof() async throws {
  let stale = 61.02798348
  let now = sub2APIDate(27)

  // 最新 dated row 就是本地当天：服务端数值没有过期。
  let sameDay = await sub2APIUsage(
    json: """
      {"subscription":{"daily_usage_usd":61.02798348,"daily_limit_usd":200},\
      "usage":{"today":{"requests":0,"total_tokens":0,"actual_cost":0}},\
      "daily_usage":[{"date":"2026-08-27","actual_cost":61.02798348}]}
      """,
    now: now)
  #expect(sameDay.sub2api?.subscription?.dailyUsageUSD == stale)

  // today 非零：新的一天已经产生用量，subscription daily 由服务端负责。
  let busyToday = await sub2APIUsage(
    json: """
      {"subscription":{"daily_usage_usd":61.02798348,"daily_limit_usd":200},\
      "usage":{"today":{"requests":3,"total_tokens":900,"actual_cost":2.5}},\
      "daily_usage":[{"date":"2026-08-26","actual_cost":61.02798348}]}
      """,
    now: now)
  #expect(busyToday.sub2api?.subscription?.dailyUsageUSD == stale)

  // 最新 row 金额与残留 subscription daily 不同：不能证明是同一份惰性数据。
  let mismatched = await sub2APIUsage(
    json: """
      {"subscription":{"daily_usage_usd":61.02798348,"daily_limit_usd":200},\
      "usage":{"today":{"requests":0,"total_tokens":0,"actual_cost":0}},\
      "daily_usage":[{"date":"2026-08-26","actual_cost":12.5}]}
      """,
    now: now)
  #expect(mismatched.sub2api?.subscription?.dailyUsageUSD == stale)

  // 没有任何 dated row：无从判断服务端停在哪一天。
  let noRows = await sub2APIUsage(
    json: """
      {"subscription":{"daily_usage_usd":61.02798348,"daily_limit_usd":200},\
      "usage":{"today":{"requests":0,"total_tokens":0,"actual_cost":0}},\
      "daily_usage":[]}
      """,
    now: now)
  #expect(noRows.sub2api?.subscription?.dailyUsageUSD == stale)

  // 响应里没有 usage.today：拿不到「今天为零」的正面信号。
  let noToday = await sub2APIUsage(
    json: """
      {"subscription":{"daily_usage_usd":61.02798348,"daily_limit_usd":200},\
      "daily_usage":[{"date":"2026-08-26","actual_cost":61.02798348}]}
      """,
    now: now)
  #expect(noToday.sub2api?.subscription?.dailyUsageUSD == stale)
}

@Test("Sub2API keeps subscription usage separate from dated API-key usage")
func sub2APIDoesNotMixDailyScopes() async throws {
  // subscription daily 是订阅口径的累计额度，dated row 是 API key 口径的当日消费，
  // 两者数量级不同且都非零，任何情况下都不得互相覆盖。
  let usage = await sub2APIUsage(
    json: """
      {"subscription":{"daily_usage_usd":36.333602,"daily_limit_usd":100},\
      "usage":{"today":{"requests":1,"actual_cost":0.94325}},\
      "daily_usage":[{"date":"2026-08-26","actual_cost":0.94325}]}
      """,
    now: sub2APIDate(26))

  #expect(usage.status == .ok)
  #expect(usage.sub2api?.subscription?.dailyUsageUSD == 36.333602)
  #expect(usage.sub2api?.dailyUsage.first?.actualCost == 0.94325)
  #expect(usage.sub2api?.today?.actualCost == 0.94325)
}

private final class DatabaseFixture {
  let url: URL

  init() throws {
    url = FileManager.default.temporaryDirectory
      .appendingPathComponent("usage-monitor-\(UUID().uuidString).db")
    var database: OpaquePointer?
    guard sqlite3_open(url.path, &database) == SQLITE_OK, let database else {
      throw UsageError(code: "fixture_open_failed", message: "Could not create fixture DB")
    }
    defer { sqlite3_close(database) }

    try execute(
      database,
      """
      CREATE TABLE providers (
          id TEXT, app_type TEXT, name TEXT, settings_config TEXT,
          category TEXT, is_current INTEGER, meta TEXT, sort_index INTEGER
      )
      """)
    try insert(
      database, id: "codex-official", app: "codex", name: "Plus", category: "official", current: 1,
      settings: [
        "auth": json([
          "auth_mode": "chatgpt",
          "tokens": ["access_token": "codex-secret", "account_id": "account-1"],
        ]),
        "config": "model_provider = \"chatgpt\"",
      ])
    try insert(
      database, id: "codex-sub2api", app: "codex", name: "Backend", category: "official",
      current: 0,
      settings: [
        "auth": json([
          "auth_mode": "chatgpt",
          "tokens": ["access_token": "stale-official-secret", "account_id": "stale-account"],
        ]),
        "config": """
        model_provider = "backend"
        [model_providers.backend]
        base_url = "https://sub.example.test/backend-api"
        experimental_bearer_token = "sub2api-secret"
        """,
      ])
    try insert(
      database, id: "claude-official", app: "claude", name: "Claude Official", category: "official",
      current: 1, settings: [:])
    try insert(
      database, id: "claude-other", app: "claude", name: "Other", category: "custom", current: 0,
      settings: [:])
  }

  deinit { try? FileManager.default.removeItem(at: url) }

  private func insert(
    _ database: OpaquePointer,
    id: String,
    app: String,
    name: String,
    category: String?,
    current: Int,
    settings: [String: Any]
  ) throws {
    let categorySQL = category.map(sqlQuote) ?? "NULL"
    let sql =
      "INSERT INTO providers VALUES (\(sqlQuote(id)), \(sqlQuote(app)), \(sqlQuote(name)), \(sqlQuote(json(settings))), \(categorySQL), \(current), '{}', 0)"
    try execute(database, sql)
  }

  private func execute(_ database: OpaquePointer, _ sql: String) throws {
    var error: UnsafeMutablePointer<CChar>?
    guard sqlite3_exec(database, sql, nil, nil, &error) == SQLITE_OK else {
      let message = error.map { String(cString: $0) } ?? "SQLite fixture error"
      sqlite3_free(error)
      throw UsageError(code: "fixture_sql_failed", message: message)
    }
  }
}

private func json(_ value: Any) -> String {
  String(decoding: try! JSONSerialization.data(withJSONObject: value), as: UTF8.self)
}

private func sqlQuote(_ value: String) -> String {
  "'" + value.replacingOccurrences(of: "'", with: "''") + "'"
}
