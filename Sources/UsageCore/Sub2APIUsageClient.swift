import Foundation

struct Sub2APIUsageClient: Sendable {
  let http: any HTTPClient
  /// 判定「服务端 daily 是否停留在上一日」需要一个本地日概念。
  /// 生产用系统当前时间与当前日历；测试注入固定值，避免依赖真实当天。
  let now: @Sendable () -> Date
  let calendar: Calendar

  init(
    http: any HTTPClient = URLSessionHTTPClient(),
    now: @escaping @Sendable () -> Date = { Date() },
    calendar: Calendar = .current
  ) {
    self.http = http
    self.now = now
    self.calendar = calendar
  }

  func query(provider: ProviderDescriptor, credential: Sub2APICredential) async -> ProviderUsage {
    do {
      var request = URLRequest(url: credential.baseURL)
      request.timeoutInterval = 15
      request.setValue("Bearer \(credential.apiKey)", forHTTPHeaderField: "Authorization")
      request.setValue("application/json", forHTTPHeaderField: "Accept")

      let response = try await http.send(request)
      guard (200..<300).contains(response.statusCode) else {
        return .failure(
          provider: provider,
          error: responseError(statusCode: response.statusCode, service: "Sub2API"))
      }
      let decoder = JSONDecoder()
      decoder.keyDecodingStrategy = .convertFromSnakeCase
      let payload = try decoder.decode(Sub2APIUsagePayload.self, from: response.data)
      let reported = payload.subscription.map {
        SubscriptionLimits(
          dailyUsageUSD: $0.dailyUsageUsd,
          dailyLimitUSD: $0.dailyLimitUsd,
          weeklyUsageUSD: $0.weeklyUsageUsd,
          weeklyLimitUSD: $0.weeklyLimitUsd,
          monthlyUsageUSD: $0.monthlyUsageUsd,
          monthlyLimitUSD: $0.monthlyLimitUsd,
          weeklyWindowStart: $0.weeklyWindowStart,
          expiresAt: $0.expiresAt
        )
      }
      let dailyUsage = payload.dailyUsage ?? []
      let details = Sub2APIDetails(
        mode: payload.mode,
        isValid: payload.isValid,
        subscription: Self.effectiveSubscription(
          reported,
          today: payload.usage?.today,
          dailyUsage: dailyUsage,
          now: now(),
          calendar: calendar
        ),
        today: payload.usage?.today,
        total: payload.usage?.total,
        dailyUsage: dailyUsage,
        modelStats: payload.modelStats ?? [],
        averageDurationMs: payload.usage?.averageDurationMs,
        rpm: payload.usage?.rpm,
        tpm: payload.usage?.tpm
      )
      return ProviderUsage(
        provider: provider,
        status: .ok,
        planName: payload.planName,
        balance: Balance(
          total: payload.total,
          used: payload.used,
          remaining: payload.remaining,
          unit: payload.unit
        ),
        sub2api: details
      )
    } catch {
      return .failure(provider: provider, error: requestFailure(error))
    }
  }
}

extension Sub2APIUsageClient {
  /// 金额容差：半分钱。subscription daily 与 dated row 是同一笔金额的不同精度表示，
  /// 容差只用来吸收服务端的小数位差异，远小于任何有意义的用量差别。
  static let amountTolerance = 0.005

  /// 服务端在新的一天尚无首笔用量时，会惰性保留上一日的 subscription daily
  /// （真机证据：daily_usage_usd 仍是昨天的 61.02798348，而网页显示 0/200）。
  ///
  /// 只有服务端自己同时给出三个正面信号，才把 daily 已用按 0 处理：
  /// 1. usage.today 明确全零 —— 请求数为 0、金额为 0、tokens 若存在也为 0；
  /// 2. 最新一条带日期的 daily row 严格早于本地当天；
  /// 3. 该 row 的金额与残留的 subscription daily 在容差内相同，证明是同一份陈旧数据。
  ///
  /// 任何一条缺失都原样保留服务端数值，绝不把 today 的金额混进 subscription 口径。
  /// 请求失败根本走不到这里，旧快照仍由 UsageStore 保留。
  static func effectiveSubscription(
    _ subscription: SubscriptionLimits?,
    today: TokenUsage?,
    dailyUsage: [DailyUsage],
    now: Date,
    calendar: Calendar
  ) -> SubscriptionLimits? {
    guard let subscription,
      let stale = subscription.dailyUsageUSD,
      stale > amountTolerance,
      let today,
      isIdle(today),
      let latest = latestDatedRow(dailyUsage),
      let rowAmount = latest.amount,
      abs(rowAmount - stale) <= amountTolerance,
      let currentDay = localDay(now, calendar: calendar),
      latest.day < currentDay
    else { return subscription }

    // 只替换 daily 已用，limit 与周/月/窗口字段全部保持服务端原值。
    return SubscriptionLimits(
      dailyUsageUSD: 0,
      dailyLimitUSD: subscription.dailyLimitUSD,
      weeklyUsageUSD: subscription.weeklyUsageUSD,
      weeklyLimitUSD: subscription.weeklyLimitUSD,
      monthlyUsageUSD: subscription.monthlyUsageUSD,
      monthlyLimitUSD: subscription.monthlyLimitUSD,
      weeklyWindowStart: subscription.weeklyWindowStart,
      expiresAt: subscription.expiresAt
    )
  }

  /// 「今天确实一笔都没有」必须由服务端明说：requests 与金额都要存在且为零。
  static func isIdle(_ usage: TokenUsage) -> Bool {
    guard usage.requests == 0 else { return false }
    guard let amount = usage.actualCost ?? usage.cost, abs(amount) <= amountTolerance else {
      return false
    }
    if let tokens = usage.totalTokens, tokens != 0 { return false }
    return true
  }

  static func latestDatedRow(_ rows: [DailyUsage]) -> (day: String, amount: Double?)? {
    guard let latest = rows.filter({ isCalendarDay($0.date) }).max(by: { $0.date < $1.date })
    else { return nil }
    return (latest.date, latest.actualCost ?? latest.cost)
  }

  /// 严格的 yyyy-MM-dd：零填充后可直接按字符串比较先后。
  static func isCalendarDay(_ text: String) -> Bool {
    let parts = text.split(separator: "-", omittingEmptySubsequences: false)
    guard parts.count == 3, parts[0].count == 4, parts[1].count == 2, parts[2].count == 2
    else { return false }
    return parts.allSatisfy { $0.allSatisfy { $0.isASCII && $0.isNumber } }
  }

  /// 本地日固定用公历表达，只借用传入日历的时区；
  /// 系统日历若是佛历等非公历，年份口径会和服务端的 yyyy-MM-dd 对不上。
  static func localDay(_ date: Date, calendar: Calendar) -> String? {
    var gregorian = Calendar(identifier: .gregorian)
    gregorian.timeZone = calendar.timeZone
    let components = gregorian.dateComponents([.year, .month, .day], from: date)
    guard let year = components.year, let month = components.month, let day = components.day
    else { return nil }
    return String(format: "%04d-%02d-%02d", year, month, day)
  }
}

private struct Sub2APIUsagePayload: Decodable {
  let mode: String?
  let isValid: Bool?
  let planName: String?
  let total: Double?
  let used: Double?
  let remaining: Double?
  let unit: String?
  let subscription: Sub2APISubscriptionPayload?
  let usage: Sub2APIUsageSummary?
  let dailyUsage: [DailyUsage]?
  let modelStats: [ModelUsage]?
}

private struct Sub2APISubscriptionPayload: Decodable {
  let dailyUsageUsd: Double?
  let dailyLimitUsd: Double?
  let weeklyUsageUsd: Double?
  let weeklyLimitUsd: Double?
  let monthlyUsageUsd: Double?
  let monthlyLimitUsd: Double?
  let weeklyWindowStart: String?
  let expiresAt: String?
}

private struct Sub2APIUsageSummary: Decodable {
  let today: TokenUsage?
  let total: TokenUsage?
  let averageDurationMs: Double?
  let rpm: Int?
  let tpm: Int?
}
