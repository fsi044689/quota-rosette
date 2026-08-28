import Foundation
import UsageCore

enum AppLanguage: Equatable, Sendable {
  case chinese
  case english

  static let current = resolve(preferredLanguages: Locale.preferredLanguages)

  static func resolve(preferredLanguages: [String]) -> AppLanguage {
    guard let preferred = preferredLanguages.first?.lowercased(), preferred.hasPrefix("zh") else {
      return .english
    }
    return .chinese
  }
}

struct AppStrings: Sendable {
  static let current = AppStrings(language: .current)

  let language: AppLanguage

  init(language: AppLanguage) {
    self.language = language
  }

  private func text(_ chinese: String, _ english: String) -> String {
    language == .chinese ? chinese : english
  }

  var overview: String { text("概览", "Overview") }
  var all: String { text("全部", "All") }
  var live: String { "LIVE" }
  var quit: String { text("退出", "Quit") }
  var showOverview: String { text("显示关键额度", "Show key quotas") }
  var showAll: String { text("显示完整明细", "Show all details") }
  var noAvailableProviders: String { text("没有可用的 provider", "No providers available") }
  var menuBarRotation: String { text("菜单栏轮换", "Menu Bar Rotation") }
  var rotationInterval: String { text("切换间隔", "Rotation Interval") }
  var appearance: String { text("外观", "Appearance") }
  var frostedGlass: String { text("毛玻璃效果", "Frosted Glass") }
  var startup: String { text("启动", "Startup") }
  var launchAtLogin: String { text("登录时启动", "Launch at Login") }
  var launchAtLoginRequiresApproval: String {
    text(
      "已请求，需要在系统设置中批准",
      "Requested; approval is required in System Settings")
  }
  var openLoginItemsSettings: String {
    text("打开登录项设置", "Open Login Items Settings")
  }
  var launchAtLoginNotFound: String {
    text(
      "macOS 尚未识别登录项，可尝试开启",
      "macOS has not recognized the login item yet; try enabling it")
  }
  var launchAtLoginUnknown: String {
    text("无法确定登录时启动状态", "Unable to determine the Launch at Login status")
  }
  var launchAtLoginRegistrationFailed: String {
    text("无法启用登录时启动，请重试", "Unable to enable Launch at Login. Try again")
  }
  var launchAtLoginUnregistrationFailed: String {
    text("无法关闭登录时启动，请重试", "Unable to disable Launch at Login. Try again")
  }
  var chooseProviders: String { text("选择要显示的 provider", "Choose providers to display") }
  var codexRails: String { text("CODEX 额度明细", "CODEX QUOTA DETAILS") }
  var officialAndRelay: String { text("官方 + Relay", "OFFICIAL + RELAY") }
  var claudeRails: String { text("CLAUDE 额度明细", "CLAUDE QUOTA DETAILS") }
  var officialGrid: String { text("官方额度", "OFFICIAL QUOTA OVERVIEW") }
  var fiveHourAndSevenDay: String { text("5小时 / 7天", "5H / 7D") }
  var fiveHourShort: String { text("5小时", "5h") }
  var sevenDayShort: String { text("7天", "7d") }
  var sub2APIBlocks: String { text("Sub2API 今日用量", "SUB2API DAILY USAGE") }
  var spendAndLimit: String { text("消费 / 上限", "SPEND / LIMIT") }
  var fetchingUsage: String { text("正在获取用量…", "Fetching usage…") }
  var noData: String { text("暂无数据", "No data") }
  var clickRefresh: String { text("点击右上角刷新", "Click Refresh in the top-right corner") }
  var noEnabledProviders: String { text("没有启用的 provider", "No providers enabled") }
  var chooseFromMenu: String { text("在右上角菜单中选择", "Choose providers from the top-right menu") }
  var refreshing: String { text("刷新中", "Refreshing") }
  var refresh: String { text("刷新", "Refresh") }
  var refreshingEllipsis: String { text("正在刷新…", "Refreshing…") }
  var noDisplayableUsage: String { text("没有可显示的用量数据", "No usage data to display") }
  var current: String { text("当前", "Current") }
  var cached: String { text("缓存", "Cached") }
  var error: String { text("错误", "Error") }
  var currentProvider: String { text("当前使用中的 provider", "Currently active provider") }
  var staleData: String { text("数据陈旧", "Stale data") }
  var queryFailed: String { text("查询失败", "Query failed") }
  var noUsage: String { text("暂无用量", "No usage data") }
  var resetUnknown: String { text("重置时间未知", "Reset time unknown") }
  var balance: String { text("余额", "Balance") }
  var today: String { text("今日", "Today") }
  var thisWeek: String { text("本周", "This week") }
  var thisMonth: String { text("本月", "This month") }
  var extra: String { text("额外", "Extra") }
  var credits: String { text("积分", "Credits") }
  var railBalanceCode: String { "BAL" }
  var railCreditsCode: String { "CRED" }
  var railDailyCode: String { "DAY" }
  var railWeeklyCode: String { "WK" }
  var railMonthlyCode: String { "MO" }
  var railExtraCode: String { "XTRA" }
  var enabled: String { text("已启用", "Enabled") }
  var unlimited: String { text("不限", "Unlimited") }
  var cachedRefreshFailure: String { text("刷新失败，显示缓存数据", "Refresh failed; showing cached data") }
  var reAuthenticate: String {
    text("请通过 CC Switch 重新登录", "Sign in again through CC Switch")
  }
  var countdownUnknown: String { text("时间未知", "Unknown") }
  var countdownElapsed: String { text("等待刷新", "Awaiting refresh") }
  var countdownImminent: String { text("1分内", "<1m") }
  var countdownUnknownSpoken: String { text("刷新时间未知", "Refresh time unknown") }
  var countdownImminentSpoken: String { text("1 分钟内刷新", "Refreshes in under 1 minute") }
  var reset: String { text("已重置", "Reset") }
  var resetsWithinMinute: String { text("1 分钟内重置", "Resets in under 1 minute") }
  var neverUpdated: String { text("尚未更新", "Not updated yet") }
  var justUpdated: String { text("刚刚更新", "Updated just now") }
  var updated: String { text("已更新", "Updated") }

  func modeAccessibility(_ title: String) -> String {
    text("显示\(title)", "Show \(title)")
  }

  func seconds(_ value: Int) -> String {
    text("\(value) 秒", "\(value) seconds")
  }

  func launchAtLoginError(_ failure: LaunchAtLoginFailure) -> String {
    switch failure {
    case .registration: return launchAtLoginRegistrationFailed
    case .unregistration: return launchAtLoginUnregistrationFailed
    }
  }

  func sourceWarning(hasCachedData: Bool) -> String {
    if hasCachedData {
      return text("CC Switch 暂不可用，显示缓存数据", "CC Switch is unavailable; showing cached data")
    }
    return text("无法读取 CC Switch", "Unable to read CC Switch")
  }

  func dailyUsageAccessibility(provider: String, value: String?) -> String {
    let displayedValue = value ?? noData
    return text(
      "\(provider)，今日已用和上限：\(displayedValue)",
      "\(provider), today's usage and limit: \(displayedValue)")
  }

  func gaugeNoUsage(provider: String, label: String) -> String {
    text("\(provider) \(label)：暂无用量", "\(provider) \(label): no usage data")
  }

  func gaugeUsage(provider: String, label: String, percent: Int, countdown: String) -> String {
    text(
      "\(provider) \(label)：已用 \(percent)%，\(countdown)",
      "\(provider) \(label): \(percent)% used, \(countdown)")
  }

  func countdownSpoken(_ countdown: String) -> String {
    switch countdown {
    case countdownUnknown: return countdownUnknownSpoken
    case countdownElapsed: return countdownElapsed
    case countdownImminent: return countdownImminentSpoken
    default: return text("\(countdown)后刷新", "Refreshes in \(countdown)")
    }
  }

  func compactDuration(days: Int, hours: Int, minutes: Int) -> String {
    var components: [String] = []
    if days > 0 { components.append(text("\(days)天", "\(days)d")) }
    if hours > 0 { components.append(text("\(hours)时", "\(hours)h")) }
    if minutes > 0 { components.append(text("\(minutes)分", "\(minutes)m")) }
    return components.joined()
  }

  func shortDuration(_ interval: TimeInterval, maximumUnitCount: Int = 2) -> String? {
    let totalMinutes = Int(interval / 60)
    guard totalMinutes > 0 else { return nil }
    let values = [
      (totalMinutes / (24 * 60), text("天", "d")),
      ((totalMinutes % (24 * 60)) / 60, text("小时", "h")),
      (totalMinutes % 60, text("分钟", "m")),
    ]
    let components = values.compactMap { value, unit in
      value > 0 ? "\(value)\(unit)" : nil
    }
    return components.prefix(maximumUnitCount).joined(separator: " ")
  }

  func resetText(duration: String) -> String {
    text("\(duration)后重置", "Resets in \(duration)")
  }

  func updatedText(duration: String) -> String {
    text("\(duration)前更新", "Updated \(duration) ago")
  }

  func windowName(_ raw: String) -> String {
    switch raw {
    case "five_hour": return text("5 小时", "5 hours")
    case "seven_day": return text("7 天", "7 days")
    case "seven_day_opus": return text("7 天 · Opus", "7 days · Opus")
    case "seven_day_sonnet": return text("7 天 · Sonnet", "7 days · Sonnet")
    case "30_day": return text("30 天", "30 days")
    case "unknown", "": return text("窗口", "Window")
    default:
      let parts = raw.split(separator: "_")
      if parts.count == 2, let count = Int(parts[0]) {
        if parts[1] == "day" {
          return text("\(count) 天", "\(count) \(count == 1 ? "day" : "days")")
        }
        if parts[1] == "hour" {
          return text("\(count) 小时", "\(count) \(count == 1 ? "hour" : "hours")")
        }
      }
      return raw.replacingOccurrences(of: "_", with: " ")
    }
  }

  func windowCode(_ raw: String) -> String {
    switch raw {
    case "five_hour": return "5H"
    case "seven_day": return "7D"
    case "seven_day_opus": return "7D·O"
    case "seven_day_sonnet": return "7D·S"
    case "30_day": return "30D"
    case "unknown", "": return "WIN"
    default:
      let parts = raw.split(separator: "_")
      if parts.count == 2, let count = Int(parts[0]) {
        if parts[1] == "day" { return "\(count)D" }
        if parts[1] == "hour" { return "\(count)H" }
      }
      return String(raw.uppercased().prefix(4))
    }
  }

  func used(_ value: String) -> String {
    text("已用 \(value)", "Used \(value)")
  }

  func plan(_ value: String) -> String {
    text("计划：\(value)", "Plan: \(value)")
  }

  func windowHelp(name: String, percent: String, reset: String) -> String {
    text("\(name)：已用 \(percent)，\(reset)", "\(name): \(percent) used, \(reset)")
  }

  func extraUsage(_ value: String) -> String {
    text("额外用量：\(value)", "Extra usage: \(value)")
  }

  func credits(_ value: String) -> String {
    text("积分：\(value)", "Credits: \(value)")
  }

  func metricValue(label: String, value: String) -> String {
    text("\(label)：\(value)", "\(label): \(value)")
  }

  func balanceHelp(value: String, usedPercent: String?) -> String {
    if let usedPercent {
      return text(
        "余额（剩余 / 总额）：\(value)，已用 \(usedPercent)",
        "Balance (remaining / total): \(value), \(usedPercent) used")
    }
    return text("余额（剩余 / 总额）：\(value)", "Balance (remaining / total): \(value)")
  }

  func menuBarDescription(provider: String, state: String) -> String {
    "\(provider) · \(state)"
  }

  func errorMessage(for error: UsageError) -> String {
    switch error.code.lowercased() {
    case "ccswitch_db_not_found", "ccswitch_db_open_failed", "ccswitch_query_failed",
      "ccswitch_read_failed":
      return text("无法读取 CC Switch 配置", "Unable to read the CC Switch configuration")
    case "claude_credentials_not_found", "claude_credentials_invalid":
      return text("Claude 登录凭据不可用", "Claude sign-in credentials are unavailable")
    case "credentials_expired", "unauthorized":
      return text("认证凭据已失效", "Authentication credentials have expired")
    case "claude_keychain_failed":
      return text("无法访问 Claude Keychain 凭据", "Unable to access Claude Keychain credentials")
    case "network_error", "timeout", "timed_out":
      return text("网络连接失败，请稍后重试", "Network request failed. Try again later")
    case "http_error", "invalid_http_response", "invalid_response":
      return text("服务响应异常，请稍后重试", "The service returned an invalid response. Try again later")
    case "provider_result_missing", "provider_query_failed":
      return text("未能获取 provider 用量", "Unable to fetch provider usage")
    case "provider_not_found":
      return text("未找到对应的 provider", "The requested provider was not found")
    default:
      return error.message
    }
  }
}
