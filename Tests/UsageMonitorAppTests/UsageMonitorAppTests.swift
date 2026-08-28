import AppKit
import Foundation
import SwiftUI
import Testing

@testable import UsageCore
@testable import UsageMonitorApp

private let disabledProviderIDsKey = "AIUsageMonitor.disabledProviderIDs"
private let menuBarRotationSecondsKey = "AIUsageMonitor.menuBarRotationSeconds"

@Test("App language uses Chinese only when the first preferred identifier starts with zh")
func appLanguageResolution() {
  for identifier in ["zh-Hans", "zh-Hant", "zh-CN", "zh-TW"] {
    #expect(AppLanguage.resolve(preferredLanguages: [identifier]) == .chinese)
  }
  #expect(AppLanguage.resolve(preferredLanguages: ["en"]) == .english)
  #expect(AppLanguage.resolve(preferredLanguages: ["ja"]) == .english)
  #expect(AppLanguage.resolve(preferredLanguages: ["ZH-hans"]) == .chinese)
  #expect(AppLanguage.resolve(preferredLanguages: []) == .english)
  #expect(AppLanguage.resolve(preferredLanguages: [""]) == .english)
  #expect(AppLanguage.resolve(preferredLanguages: ["ja", "zh-CN"]) == .english)
}

@MainActor
@Test("Representative GUI strings and known errors are available in Chinese and English")
func representativeAppStrings() {
  let chinese = AppStrings(language: .chinese)
  let english = AppStrings(language: .english)

  #expect(SummaryMode.overview.title(strings: chinese) == "概览")
  #expect(SummaryMode.all.title(strings: english) == "All")
  #expect(chinese.seconds(3) == "3 秒")
  #expect(english.seconds(5) == "5 seconds")
  #expect(chinese.live == "LIVE")
  #expect(english.live == "LIVE")
  #expect(chinese.officialGrid == "官方额度")
  #expect(english.officialGrid == "OFFICIAL QUOTA OVERVIEW")
  #expect(chinese.sub2APIBlocks == "Sub2API 今日用量")
  #expect(english.sub2APIBlocks == "SUB2API DAILY USAGE")
  #expect(chinese.codexRails == "CODEX 额度明细")
  #expect(english.codexRails == "CODEX QUOTA DETAILS")
  #expect(chinese.claudeRails == "CLAUDE 额度明细")
  #expect(english.claudeRails == "CLAUDE QUOTA DETAILS")
  #expect(chinese.officialAndRelay == "官方 + Relay")
  #expect(english.officialAndRelay == "OFFICIAL + RELAY")
  #expect(chinese.spendAndLimit == "消费 / 上限")
  #expect(english.spendAndLimit == "SPEND / LIMIT")
  #expect(chinese.startup == "启动")
  #expect(english.startup == "Startup")
  #expect(chinese.launchAtLogin == "登录时启动")
  #expect(english.launchAtLogin == "Launch at Login")
  #expect(chinese.launchAtLoginRequiresApproval == "已请求，需要在系统设置中批准")
  #expect(
    english.launchAtLoginRequiresApproval
      == "Requested; approval is required in System Settings")
  #expect(chinese.launchAtLoginNotFound == "macOS 尚未识别登录项，可尝试开启")
  #expect(
    english.launchAtLoginNotFound
      == "macOS has not recognized the login item yet; try enabling it")
  #expect(chinese.launchAtLoginUnknown == "无法确定登录时启动状态")
  #expect(english.launchAtLoginUnknown == "Unable to determine the Launch at Login status")
  let tabFont = NSFont.systemFont(ofSize: 11, weight: .semibold)
  for title in [chinese.overview, chinese.all, english.overview, english.all] {
    let width = (title as NSString).size(withAttributes: [.font: tabFont]).width
    #expect(width <= 54, "Localized tab title exceeds its fixed width: \(title), \(width)pt")
  }
  #expect(
    chinese.dailyUsageAccessibility(provider: "Codex", value: "$1.00") == "Codex，今日已用和上限：$1.00")
  #expect(
    english.dailyUsageAccessibility(provider: "Codex", value: "$1.00")
      == "Codex, today's usage and limit: $1.00")

  let known = UsageError(code: "network_error", message: "socket details", transient: true)
  #expect(chinese.errorMessage(for: known) == "网络连接失败，请稍后重试")
  #expect(english.errorMessage(for: known) == "Network request failed. Try again later")
  let unknown = UsageError(code: "future_credential_error", message: "future fallback")
  #expect(chinese.errorMessage(for: unknown) == "future fallback")
  #expect(english.errorMessage(for: unknown) == "future fallback")
  let expired = UsageError(code: "credentials_expired", message: "expired")
  #expect(
    ProviderErrorLine.displayText(for: expired, strings: chinese) == "请通过 CC Switch 重新登录")
  #expect(
    ProviderErrorLine.displayText(for: expired, strings: english)
      == "Sign in again through CC Switch")

  let englishOutputs = [
    english.overview, english.all, english.live, english.quit, english.showOverview,
    english.showAll,
    english.noAvailableProviders, english.menuBarRotation, english.rotationInterval,
    english.appearance, english.frostedGlass, english.startup, english.launchAtLogin,
    english.launchAtLoginRequiresApproval, english.openLoginItemsSettings,
    english.launchAtLoginNotFound, english.launchAtLoginUnknown,
    english.launchAtLoginRegistrationFailed,
    english.launchAtLoginUnregistrationFailed, english.chooseProviders, english.codexRails,
    english.officialAndRelay, english.claudeRails, english.officialGrid,
    english.fiveHourAndSevenDay, english.fiveHourShort, english.sevenDayShort,
    english.sub2APIBlocks, english.spendAndLimit, english.fetchingUsage, english.noData,
    english.clickRefresh, english.noEnabledProviders, english.chooseFromMenu, english.refreshing,
    english.refresh, english.refreshingEllipsis, english.noDisplayableUsage, english.current,
    english.cached, english.error, english.currentProvider, english.staleData, english.queryFailed,
    english.noUsage, english.resetUnknown, english.balance, english.today, english.thisWeek,
    english.thisMonth, english.extra, english.credits, english.enabled, english.unlimited,
    english.railBalanceCode, english.railCreditsCode, english.railDailyCode,
    english.railWeeklyCode, english.railMonthlyCode, english.railExtraCode,
    english.cachedRefreshFailure, english.countdownUnknown, english.countdownElapsed,
    english.countdownImminent, english.countdownUnknownSpoken, english.countdownImminentSpoken,
    english.reset, english.resetsWithinMinute, english.neverUpdated, english.justUpdated,
    english.updated, english.modeAccessibility("Overview"), english.seconds(3),
    english.sourceWarning(hasCachedData: true),
    english.dailyUsageAccessibility(provider: "Codex", value: nil),
    english.gaugeNoUsage(provider: "Codex", label: "5H"),
    english.gaugeUsage(provider: "Codex", label: "5H", percent: 42, countdown: "1h"),
    english.countdownSpoken("1h"), english.compactDuration(days: 1, hours: 2, minutes: 3),
    english.shortDuration(26 * 60 * 60) ?? "", english.resetText(duration: "1h"),
    english.updatedText(duration: "1h"), english.windowName("five_hour"),
    english.windowCode("five_hour"), english.used("$1.00"), english.plan("Plus"),
    english.windowHelp(name: "5 hours", percent: "42%", reset: "Resets in 1h"),
    english.extraUsage("$1.00"), english.credits("$1.00"),
    english.metricValue(label: "Today", value: "$1.00"),
    english.balanceHelp(value: "$1.00 / $2.00", usedPercent: "50%"),
    english.errorMessage(for: known), english.errorMessage(for: unknown),
  ]
  for output in englishOutputs {
    #expect(!containsLocalizedCJKCopy(output), "English GUI output contains Chinese: \(output)")
  }
}

@MainActor
@Test("Launch at Login reflects all system statuses without registering by default")
func launchAtLoginReflectsSystemStatus() {
  for status in LaunchAtLoginStatus.fixtureCases {
    let service = FakeLaunchAtLoginService(status: status)
    let model = LaunchAtLoginModel(service: service)

    #expect(model.status == status)
    #expect(model.isEnabled == (status == .enabled || status == .requiresApproval))
    #expect(
      model.canToggle
        == (status == .notRegistered || status == .enabled || status == .requiresApproval
          || status == .notFound))
    #expect(
      model.canOpenSystemSettings
        == (status == .requiresApproval || status == .notFound || status == .unknown))
    #expect(service.statusReadCount == 1)
    #expect(service.registerCallCount == 0)
    #expect(service.unregisterCallCount == 0)
  }
}

@MainActor
@Test("Launch at Login register and unregister are successful and idempotent")
func launchAtLoginSuccessfulOperationsAreIdempotent() {
  let service = FakeLaunchAtLoginService(status: .notRegistered)
  let model = LaunchAtLoginModel(service: service)

  model.setEnabled(false)
  #expect(service.unregisterCallCount == 0)

  model.setEnabled(true)
  #expect(model.status == .enabled)
  #expect(service.registerCallCount == 1)
  model.setEnabled(true)
  #expect(service.registerCallCount == 1)

  model.setEnabled(false)
  #expect(model.status == .notRegistered)
  #expect(service.unregisterCallCount == 1)
  model.setEnabled(false)
  #expect(service.unregisterCallCount == 1)
  #expect(model.failure == nil)
}

@MainActor
@Test(
  "Launch at Login approval is cancellable, not-found can register, and unknown stays disabled")
func launchAtLoginApprovalAndUnavailableStatesStayAccurate() {
  let service = FakeLaunchAtLoginService(status: .notRegistered)
  service.statusAfterRegister = .requiresApproval
  let model = LaunchAtLoginModel(service: service)

  model.setEnabled(true)
  #expect(model.status == .requiresApproval)
  #expect(model.isEnabled)
  #expect(model.canToggle)
  #expect(model.canOpenSystemSettings)
  #expect(model.failure == nil)
  model.setEnabled(true)
  #expect(service.registerCallCount == 1)

  model.openSystemSettingsLoginItems()
  #expect(service.openSettingsCallCount == 1)

  model.setEnabled(false)
  #expect(model.status == .notRegistered)
  #expect(service.unregisterCallCount == 1)

  service.status = .notFound
  model.refreshStatus()
  #expect(model.status == .notFound)
  #expect(!model.isEnabled)
  #expect(model.canToggle)
  #expect(model.canOpenSystemSettings)
  model.openSystemSettingsLoginItems()

  service.statusAfterRegister = .enabled
  model.setEnabled(true)
  #expect(model.status == .enabled)
  #expect(service.registerCallCount == 2)

  service.status = .unknown
  model.refreshStatus()
  #expect(model.status == .unknown)
  #expect(!model.isEnabled)
  #expect(!model.canToggle)
  #expect(model.canOpenSystemSettings)
  model.openSystemSettingsLoginItems()
  #expect(service.openSettingsCallCount == 3)
}

@MainActor
@Test("Launch at Login failures restore system truth and expose only safe localized errors")
func launchAtLoginFailuresUseSystemStatusAndSafeCopy() {
  let chinese = AppStrings(language: .chinese)
  let english = AppStrings(language: .english)
  let service = FakeLaunchAtLoginService(status: .notRegistered)
  service.registerFails = true
  service.statusAfterRegister = .requiresApproval
  let model = LaunchAtLoginModel(service: service)

  model.setEnabled(true)
  #expect(model.status == .requiresApproval)
  #expect(model.failure == nil)

  service.status = .notRegistered
  service.statusAfterRegister = .notRegistered
  model.refreshStatus()
  model.setEnabled(true)
  #expect(model.status == .notRegistered)
  #expect(model.failure == .registration)
  #expect(chinese.launchAtLoginError(.registration) == "无法启用登录时启动，请重试")
  #expect(
    english.launchAtLoginError(.registration) == "Unable to enable Launch at Login. Try again")

  model.refreshStatus()
  #expect(model.status == .notRegistered)
  #expect(model.failure == nil)

  service.status = .requiresApproval
  service.unregisterFails = true
  service.statusAfterUnregister = .requiresApproval
  model.refreshStatus()
  model.setEnabled(false)
  #expect(model.status == .requiresApproval)
  #expect(model.isEnabled)
  #expect(model.canToggle)
  #expect(model.failure == .unregistration)
  #expect(chinese.launchAtLoginError(.unregistration) == "无法关闭登录时启动，请重试")
  #expect(
    english.launchAtLoginError(.unregistration)
      == "Unable to disable Launch at Login. Try again")

  service.unregisterFails = false
  service.statusAfterUnregister = .notRegistered
  model.setEnabled(false)
  #expect(model.status == .notRegistered)
  #expect(model.failure == nil)
}

extension LaunchAtLoginStatus {
  fileprivate static let fixtureCases: [LaunchAtLoginStatus] = [
    .notRegistered, .enabled, .requiresApproval, .notFound, .unknown,
  ]
}

@MainActor
private final class FakeLaunchAtLoginService: LaunchAtLoginServicing {
  private var storedStatus: LaunchAtLoginStatus
  private(set) var statusReadCount = 0
  var statusAfterRegister: LaunchAtLoginStatus = .enabled
  var statusAfterUnregister: LaunchAtLoginStatus = .notRegistered
  var registerFails = false
  var unregisterFails = false
  private(set) var registerCallCount = 0
  private(set) var unregisterCallCount = 0
  private(set) var openSettingsCallCount = 0

  var status: LaunchAtLoginStatus {
    get {
      statusReadCount += 1
      return storedStatus
    }
    set {
      storedStatus = newValue
    }
  }

  init(status: LaunchAtLoginStatus) {
    self.storedStatus = status
  }

  func register() throws {
    registerCallCount += 1
    status = statusAfterRegister
    if registerFails { throw FakeLaunchAtLoginServiceError.operationFailed }
  }

  func unregister() throws {
    unregisterCallCount += 1
    status = statusAfterUnregister
    if unregisterFails { throw FakeLaunchAtLoginServiceError.operationFailed }
  }

  func openSystemSettingsLoginItems() {
    openSettingsCallCount += 1
  }
}

private enum FakeLaunchAtLoginServiceError: Error {
  case operationFailed
}

private func containsLocalizedCJKCopy(_ value: String) -> Bool {
  value.unicodeScalars.contains { scalar in
    switch scalar.value {
    case 0x2E80...0x2EFF, 0x2F00...0x2FDF, 0x3000...0x303F, 0x3400...0x4DBF,
      0x4E00...0x9FFF, 0xF900...0xFAFF, 0xFE30...0xFE4F, 0xFF00...0xFFEF,
      0x20000...0x2FA1F:
      return true
    default: return false
    }
  }
}

@Test("Localized CJK copy detection covers full-width punctuation and compatibility ideographs")
func localizedCJKCopyDetectionCoverage() {
  for value in ["Plan：Plus", "Codex，today", "Done。", "Balance（total）", "\u{FA0C}", "概览"] {
    #expect(containsLocalizedCJKCopy(value), "CJK copy was not detected: \(value)")
  }
  for value in ["Balance", "5H / 7D", "OFFICIAL + RELAY", "Sub2API"] {
    #expect(!containsLocalizedCJKCopy(value), "ASCII copy was misclassified: \(value)")
  }
}

@Test("SnapshotCache round-trips snapshots through an isolated temporary path")
func snapshotCacheRoundTrip() throws {
  let temporaryDirectory = try TemporaryDirectory()
  let cacheURL = temporaryDirectory.url
    .appendingPathComponent("nested/cache/snapshot.json")
  let cache = SnapshotCache(fileURL: cacheURL)
  let snapshot = UsageSnapshot(
    generatedAt: Date(timeIntervalSince1970: 1_700_000_000),
    providers: [
      ProviderUsage(
        provider: descriptor(id: "cached", name: "Cached"),
        status: .ok,
        queriedAt: Date(timeIntervalSince1970: 1_699_999_000),
        planName: "Plus",
        windows: [UsageWindow(name: "five_hour", utilization: 42, resetsAt: nil)],
        balance: Balance(total: 100, used: 25, remaining: 75, unit: "USD")
      )
    ]
  )

  try cache.save(snapshot)

  #expect(FileManager.default.fileExists(atPath: cacheURL.path))
  #expect(cache.load() == snapshot)
}

@Test("SnapshotCache restricts existing cache directories and files")
func snapshotCachePermissions() throws {
  let temporaryDirectory = try TemporaryDirectory()
  let cacheDirectory = temporaryDirectory.url.appendingPathComponent("existing-cache")
  let cacheURL = cacheDirectory.appendingPathComponent("snapshot.json")
  try FileManager.default.createDirectory(
    at: cacheDirectory,
    withIntermediateDirectories: true,
    attributes: [.posixPermissions: 0o755]
  )
  try Data("old cache".utf8).write(to: cacheURL)
  try FileManager.default.setAttributes(
    [.posixPermissions: 0o644], ofItemAtPath: cacheURL.path)

  let cache = SnapshotCache(fileURL: cacheURL)
  try cache.save(UsageSnapshot(providers: []))

  let savedDirectoryAttributes = try FileManager.default.attributesOfItem(
    atPath: cacheDirectory.path)
  let savedFileAttributes = try FileManager.default.attributesOfItem(atPath: cacheURL.path)
  #expect((savedDirectoryAttributes[.posixPermissions] as? NSNumber)?.intValue == 0o700)
  #expect((savedFileAttributes[.posixPermissions] as? NSNumber)?.intValue == 0o600)

  try FileManager.default.setAttributes(
    [.posixPermissions: 0o755], ofItemAtPath: cacheDirectory.path)
  try FileManager.default.setAttributes(
    [.posixPermissions: 0o644], ofItemAtPath: cacheURL.path)
  #expect(cache.load() != nil)

  let loadedDirectoryAttributes = try FileManager.default.attributesOfItem(
    atPath: cacheDirectory.path)
  let loadedFileAttributes = try FileManager.default.attributesOfItem(atPath: cacheURL.path)
  #expect((loadedDirectoryAttributes[.posixPermissions] as? NSNumber)?.intValue == 0o700)
  #expect((loadedFileAttributes[.posixPermissions] as? NSNumber)?.intValue == 0o600)
}

@Test("SnapshotCache treats missing and corrupt files as cache misses")
func snapshotCacheCorruptFile() throws {
  let temporaryDirectory = try TemporaryDirectory()
  let cacheURL = temporaryDirectory.url.appendingPathComponent("snapshot.json")
  let cache = SnapshotCache(fileURL: cacheURL)

  #expect(cache.load() == nil)
  try Data("{not-json".utf8).write(to: cacheURL)
  #expect(cache.load() == nil)
}

@MainActor
@Test("UsageFormat clamps percentage and fraction boundaries")
func usageFormatNumericBoundaries() {
  #expect(UsageFormat.compactPercent(-0.6) == "0%")
  #expect(UsageFormat.compactPercent(0.49) == "0%")
  #expect(UsageFormat.compactPercent(0.5) == "1%")
  #expect(UsageFormat.percent(-1) == "0%")
  #expect(UsageFormat.percent(0) == "0%")
  #expect(UsageFormat.percent(0.1) == "0.1%")
  #expect(UsageFormat.percent(9.9) == "9.9%")
  #expect(UsageFormat.percent(10) == "10%")

  #expect(UsageFormat.fraction(-1) == 0)
  #expect(UsageFormat.fraction(50) == 0.5)
  #expect(UsageFormat.fraction(100) == 1)
  #expect(UsageFormat.fraction(101) == 1)
  #expect(UsageFormat.fraction(used: 1, limit: nil) == nil)
  #expect(UsageFormat.fraction(used: 1, limit: 0) == nil)
  #expect(UsageFormat.fraction(used: -1, limit: 10) == 0)
  #expect(UsageFormat.fraction(used: 15, limit: 10) == 1)

  #expect(UsageFormat.tint(percent: nil) == Color.secondary)
  #expect(UsageFormat.tint(percent: 69.999) == Color.secondary)
  #expect(UsageFormat.tint(percent: 70) == Color.orange)
  #expect(UsageFormat.tint(percent: 89.999) == Color.orange)
  #expect(UsageFormat.tint(percent: 90) == Color.red)
}

@MainActor
@Test("UsageFormat handles labels, balances, dates, and explicit time thresholds")
func usageFormatValueBoundaries() {
  let chinese = AppStrings(language: .chinese)
  let english = AppStrings(language: .english)
  #expect(UsageFormat.windowName("five_hour", strings: chinese) == "5 小时")
  #expect(UsageFormat.windowName("1_day", strings: chinese) == "1 天")
  #expect(UsageFormat.windowName("12_hour", strings: chinese) == "12 小时")
  #expect(UsageFormat.windowName("unknown", strings: chinese) == "窗口")
  #expect(UsageFormat.windowName("five_hour", strings: english) == "5 hours")
  #expect(UsageFormat.windowName("1_day", strings: english) == "1 day")
  #expect(UsageFormat.windowName("unknown", strings: english) == "Window")
  #expect(UsageFormat.windowName("custom_window", strings: english) == "custom window")

  #expect(UsageFormat.moneyPair(used: nil, limit: nil, unit: "USD") == nil)
  #expect(UsageFormat.moneyPair(used: 1, limit: nil, unit: "USD") == "$1.00")
  #expect(UsageFormat.moneyPair(used: nil, limit: 2, unit: "USD") == "— / $2.00")
  #expect(UsageFormat.balanceFraction(Balance(total: 0, used: 0)) == nil)
  #expect(UsageFormat.balanceFraction(Balance(total: 100, used: -1)) == 0)
  #expect(UsageFormat.balanceFraction(Balance(total: 100, used: 120)) == 1)
  #expect(UsageFormat.balanceFraction(Balance(total: 100, remaining: 25)) == 0.75)

  #expect(UsageFormat.date(nil) == nil)
  #expect(UsageFormat.date("") == nil)
  #expect(UsageFormat.date("not-a-date") == nil)
  #expect(
    UsageFormat.date("2024-01-02T03:04:05Z")
      == Date(timeIntervalSince1970: 1_704_164_645))
  #expect(
    UsageFormat.date("2024-01-02T03:04:05.000Z")
      == Date(timeIntervalSince1970: 1_704_164_645))

  let now = Date(timeIntervalSince1970: 2_000_000_000)
  #expect(UsageFormat.resetText(to: now, now: now, strings: chinese) == "已重置")
  #expect(
    UsageFormat.resetText(to: now.addingTimeInterval(59), now: now, strings: chinese)
      == "1 分钟内重置")
  #expect(UsageFormat.updatedText(nil, now: now, strings: chinese) == "尚未更新")
  #expect(UsageFormat.updatedText(now, now: now, strings: chinese) == "刚刚更新")
  #expect(UsageFormat.resetText(to: now, now: now, strings: english) == "Reset")
  #expect(
    UsageFormat.resetText(to: now.addingTimeInterval(3600), now: now, strings: english)
      == "Resets in 1h")
  #expect(UsageFormat.updatedText(nil, now: now, strings: english) == "Not updated yet")
  #expect(
    UsageFormat.updatedText(now.addingTimeInterval(-3600), now: now, strings: english)
      == "Updated 1h ago")
  #expect(
    UsageFormat.balanceText(Balance(used: 2, unit: "USD"), strings: chinese) == "已用 $2.00")
  #expect(
    UsageFormat.balanceText(Balance(used: 2, unit: "USD"), strings: english) == "Used $2.00")
}

@MainActor
@Test("Menu utilization aggregates the per-provider ring value and clamps it")
func menuUtilization() throws {
  let temporaryDirectory = try TemporaryDirectory()
  let defaultsFixture = IsolatedUserDefaults()
  defaultsFixture.defaults.set([], forKey: disabledProviderIDsKey)

  let officialProvider = descriptor(id: "official", name: "Official")
  let overflowProvider = descriptor(id: "overflow", name: "Overflow")
  let relayProvider = descriptor(id: "relay", name: "Relay", kind: .sub2api)
  let failedProvider = descriptor(id: "failed", name: "Failed")
  let snapshot = UsageSnapshot(
    generatedAt: Date(timeIntervalSince1970: 4_102_444_800),
    providers: [
      ProviderUsage(
        provider: officialProvider,
        status: .ok,
        windows: [
          UsageWindow(name: "five_hour", utilization: 42, resetsAt: nil),
          UsageWindow(name: "seven_day", utilization: 88, resetsAt: nil),
        ]
      ),
      // 越界值仍要 clamp 到 0...100
      ProviderUsage(
        provider: overflowProvider,
        status: .ok,
        windows: [UsageWindow(name: "five_hour", utilization: 137.5, resetsAt: nil)]
      ),
      ProviderUsage(
        provider: relayProvider,
        status: .ok,
        sub2api: sub2APIDetails(
          subscription: SubscriptionLimits(
            dailyUsageUSD: 12,
            dailyLimitUSD: 10,
            weeklyUsageUSD: nil,
            weeklyLimitUSD: nil,
            monthlyUsageUSD: nil,
            monthlyLimitUSD: 0,
            weeklyWindowStart: nil,
            expiresAt: nil
          ))
      ),
      ProviderUsage(
        provider: failedProvider,
        status: .error,
        windows: [UsageWindow(name: "five_hour", utilization: 99, resetsAt: nil)],
        error: UsageError(code: "failed", message: "failed")
      ),
    ]
  )
  let cacheURL = temporaryDirectory.url.appendingPathComponent("snapshot.json")
  try SnapshotCache(fileURL: cacheURL).save(snapshot)
  let store = UsageStore(
    monitor: monitorAtMissingTemporaryDatabase(in: temporaryDirectory),
    cache: SnapshotCache(fileURL: cacheURL),
    userDefaults: defaultsFixture.defaults
  )

  store.start()

  let byID = Dictionary(uniqueKeysWithValues: store.menuBarProviders.map { ($0.id, $0) })
  // 官方只看 5 小时窗口，7 天的 88% 不得抬高菜单栏
  #expect(byID["official"]?.utilization == 42)
  #expect(byID["overflow"]?.utilization == 100)
  #expect(byID["relay"]?.utilization == 100)
  // 失败的 provider 不参与聚合
  #expect(byID["failed"]?.utilization == nil)
  #expect(store.menuBarUtilization == 100)
  #expect(
    store.displayedProviders.map(\.provider.id) == [
      "official", "overflow", "relay", "failed",
    ])

  store.setProviderEnabled(overflowProvider.id, enabled: false)
  store.setProviderEnabled(relayProvider.id, enabled: false)
  #expect(store.menuBarUtilization == 42)
  #expect(!store.displayedProviders.contains { $0.provider.id == relayProvider.id })
}

@MainActor
@Test("Provider preferences enable all providers by default and persist selection")
func providerSelectionDefaultsAndPersistence() throws {
  let temporaryDirectory = try TemporaryDirectory()
  let database = try ProviderDatabase(
    directory: temporaryDirectory,
    providers: [
      .init(id: "legacy", name: "Legacy Relay", accountID: "legacy-account"),
      .init(id: "current", name: "Codex Primary", accountID: "current-account"),
    ]
  )
  let cacheURL = temporaryDirectory.url.appendingPathComponent("selection-cache.json")
  try SnapshotCache(fileURL: cacheURL).save(
    UsageSnapshot(
      generatedAt: Date(timeIntervalSince1970: 4_102_444_800),
      providers: [
        ProviderUsage(provider: descriptor(id: "legacy", name: "Legacy Relay"), status: .ok),
        ProviderUsage(provider: descriptor(id: "current", name: "Codex Primary"), status: .ok),
      ]
    ))
  let defaultsFixture = IsolatedUserDefaults()
  let monitor = UsageMonitor(
    repository: CCSwitchRepository(databaseURL: database.url),
    http: UnexpectedHTTPClient(),
    claudeCredentialStore: UnexpectedClaudeCredentialStore()
  )
  let store = UsageStore(
    monitor: monitor,
    cache: SnapshotCache(fileURL: cacheURL),
    userDefaults: defaultsFixture.defaults
  )

  store.start()

  #expect(store.descriptors.map(\.id) == ["current", "legacy"])
  #expect(store.isProviderEnabled("legacy"))
  #expect(store.isProviderEnabled("current"))
  #expect(defaultsFixture.defaults.stringArray(forKey: disabledProviderIDsKey) == [])
  #expect(store.displayedProviders.map(\.provider.id) == ["legacy", "current"])

  store.setProviderEnabled("current", enabled: false)
  #expect(!store.isProviderEnabled("current"))
  #expect(defaultsFixture.defaults.stringArray(forKey: disabledProviderIDsKey) == ["current"])

  let storedDefaults = IsolatedUserDefaults()
  storedDefaults.defaults.set(["legacy"], forKey: disabledProviderIDsKey)
  let storedPreferenceStore = UsageStore(
    monitor: monitor,
    cache: SnapshotCache(fileURL: cacheURL),
    userDefaults: storedDefaults.defaults
  )
  storedPreferenceStore.start()
  #expect(!storedPreferenceStore.isProviderEnabled("legacy"))
  #expect(storedPreferenceStore.isProviderEnabled("current"))
}

@MainActor
@Test("Refresh isolates failures and retains stale data only for transient errors")
func refreshFailureIsolation() async throws {
  let temporaryDirectory = try TemporaryDirectory()
  let database = try ProviderDatabase(
    directory: temporaryDirectory,
    providers: [
      .init(id: "healthy", name: "Healthy", accountID: "healthy-account"),
      .init(id: "transient", name: "Transient", accountID: "transient-account"),
      .init(id: "permanent", name: "Permanent", accountID: "permanent-account"),
    ]
  )
  let defaultsFixture = IsolatedUserDefaults()
  defaultsFixture.defaults.set([], forKey: disabledProviderIDsKey)
  let transientError = UsageError(
    code: "network_error", message: "temporary failure", transient: true)
  let permanentError = UsageError(
    code: "credentials_expired", message: "sign in again", transient: false)
  let http = ScriptedHTTPClient(scripts: [
    "healthy-account": [
      .success(codexResponse(utilization: 10)), .success(codexResponse(utilization: 40)),
    ],
    "transient-account": [
      .success(codexResponse(utilization: 20)), .failure(transientError),
    ],
    "permanent-account": [
      .success(codexResponse(utilization: 30)), .failure(permanentError),
    ],
  ])
  let monitor = UsageMonitor(
    repository: CCSwitchRepository(databaseURL: database.url),
    http: http,
    claudeCredentialStore: UnexpectedClaudeCredentialStore()
  )
  let store = UsageStore(
    monitor: monitor,
    cache: SnapshotCache(fileURL: temporaryDirectory.url.appendingPathComponent("refresh.json")),
    userDefaults: defaultsFixture.defaults
  )

  await store.refresh(force: true)
  #expect(store.snapshot?.providers.count == 3)
  #expect(store.snapshot?.providers.allSatisfy { $0.status == .ok } == true)
  #expect(store.menuBarUtilization == 30)

  await store.refresh(force: true)

  let usages = Dictionary(
    uniqueKeysWithValues: try #require(store.snapshot).providers.map { ($0.provider.id, $0) })
  #expect(usages["healthy"]?.windows.first?.utilization == 40)
  #expect(usages["healthy"]?.status == .ok)
  #expect(usages["transient"]?.windows.first?.utilization == 20)
  #expect(usages["transient"]?.status == .ok)
  #expect(store.staleError(for: "transient") == transientError)
  #expect(usages["permanent"]?.status == .error)
  #expect(usages["permanent"]?.error == permanentError)
  #expect(store.staleError(for: "permanent") == nil)
  #expect(store.menuBarUtilization == 40)
}

@MainActor
@Test("Menu bar rotation advances once per tick and restarts when its interval changes")
func menuBarRotation() async throws {
  let temporaryDirectory = try TemporaryDirectory()
  let defaultsFixture = IsolatedUserDefaults()
  defaultsFixture.defaults.set([], forKey: disabledProviderIDsKey)
  let sleeper = ControlledMenuBarSleeper()
  let cacheURL = temporaryDirectory.url.appendingPathComponent("rotation.json")
  try SnapshotCache(fileURL: cacheURL).save(
    UsageSnapshot(
      generatedAt: Date(timeIntervalSince1970: 4_102_444_800),
      providers: [
        ProviderUsage(provider: descriptor(id: "one", name: "One"), status: .ok),
        ProviderUsage(provider: descriptor(id: "two", name: "Two"), status: .ok),
        ProviderUsage(provider: descriptor(id: "three", name: "Three"), status: .error),
      ]
    ))
  let store = UsageStore(
    monitor: monitorAtMissingTemporaryDatabase(in: temporaryDirectory),
    cache: SnapshotCache(fileURL: cacheURL),
    userDefaults: defaultsFixture.defaults,
    menuBarSleep: { duration in
      try await sleeper.sleep(for: duration)
    }
  )

  store.start()

  #expect(store.menuBarRotationSeconds == 5)
  #expect(store.currentMenuBarProvider?.id == "one")
  await sleeper.waitUntilPending(exactly: [.seconds(5)])

  #expect(await sleeper.resumeNext(duration: .seconds(5)))
  await sleeper.waitUntilPending(exactly: [.seconds(5)])
  #expect(store.currentMenuBarProvider?.id == "two")

  store.setMenuBarRotationSeconds(3)
  #expect(store.menuBarRotationSeconds == 3)
  #expect(defaultsFixture.defaults.integer(forKey: menuBarRotationSecondsKey) == 3)
  #expect(store.currentMenuBarProvider?.id == "two")
  await sleeper.waitUntilPending(exactly: [.seconds(3)])

  #expect(await sleeper.resumeNext(duration: .seconds(3)))
  await sleeper.waitUntilPending(exactly: [.seconds(3)])
  #expect(store.currentMenuBarProvider?.id == "three")
}

@MainActor
@Test("Menu bar symbols classify each provider category deterministically")
func menuBarSymbolClassification() {
  let codexOfficial = MenuBarProviderCategory(app: .codex, kind: .officialSubscription)
  let codexRelay = MenuBarProviderCategory(app: .codex, kind: .sub2api)
  let claudeOfficial = MenuBarProviderCategory(app: .claude, kind: .officialSubscription)

  #expect(MenuBarProviderSymbol.name(for: codexOfficial) == "terminal.fill")
  #expect(MenuBarProviderSymbol.name(for: codexRelay) == "arrow.triangle.branch")
  #expect(MenuBarProviderSymbol.name(for: claudeOfficial) == "staroflife.fill")

  let names = Set(
    [codexOfficial, codexRelay, claudeOfficial].map(MenuBarProviderSymbol.name(for:)))
  #expect(names.count == 3)

  for name in names.union([MenuBarProviderSymbol.placeholder]) {
    #expect(
      NSImage(systemSymbolName: name, accessibilityDescription: nil) != nil,
      "SF Symbol \(name) does not resolve")
  }
}

@MainActor
@Test("Menu bar ordinal formatting renders a number only when one is assigned")
func menuBarOrdinalFormatting() {
  #expect(MenuBarOrdinalFormatter.text(for: nil) == "")
  #expect(MenuBarOrdinalFormatter.text(for: 1) == "1")
  #expect(MenuBarOrdinalFormatter.text(for: 12) == "12")
}

@MainActor
@Test("Menu bar numbers providers per category and hides the number for a lone member")
func menuBarCategoryOrdinals() throws {
  let temporaryDirectory = try TemporaryDirectory()
  let defaultsFixture = IsolatedUserDefaults()
  defaultsFixture.defaults.set([], forKey: disabledProviderIDsKey)
  let cacheURL = temporaryDirectory.url.appendingPathComponent("ordinals.json")
  try SnapshotCache(fileURL: cacheURL).save(
    UsageSnapshot(
      generatedAt: Date(timeIntervalSince1970: 4_102_444_800),
      providers: [
        ProviderUsage(
          provider: descriptor(id: "codex-1", name: "Codex Official A"), status: .ok),
        ProviderUsage(
          provider: descriptor(id: "relay-1", name: "Relay A", kind: .sub2api), status: .ok),
        ProviderUsage(
          provider: descriptor(id: "codex-2", name: "Codex Official B"), status: .ok),
        ProviderUsage(
          provider: descriptor(id: "relay-2", name: "Relay B", kind: .sub2api), status: .ok),
        ProviderUsage(
          provider: descriptor(id: "claude-1", name: "Claude Official", app: .claude),
          status: .ok),
      ]
    ))
  let store = UsageStore(
    monitor: monitorAtMissingTemporaryDatabase(in: temporaryDirectory),
    cache: SnapshotCache(fileURL: cacheURL),
    userDefaults: defaultsFixture.defaults
  )

  store.start()

  let states = store.menuBarProviders
  #expect(states.map(\.id) == ["codex-1", "relay-1", "codex-2", "relay-2", "claude-1"])
  // 每一类各自从 1 开始编号；Claude 只有一个，因此不编号。
  #expect(states.map(\.ordinal) == [1, 1, 2, 2, nil])
  #expect(
    states.map(\.kind) == [
      .officialSubscription, .sub2api, .officialSubscription, .sub2api, .officialSubscription,
    ])
  #expect(states.map(\.app) == [.codex, .codex, .codex, .codex, .claude])

  // 关掉一个 Codex 官方后，该类只剩一个，编号必须消失。
  store.setProviderEnabled("codex-1", enabled: false)
  let afterDisable = store.menuBarProviders
  #expect(afterDisable.map(\.id) == ["relay-1", "codex-2", "relay-2", "claude-1"])
  #expect(afterDisable.map(\.ordinal) == [1, nil, 2, nil])

  // 只留一个中转后，全部四类成员都唯一，全部不编号。
  store.setProviderEnabled("relay-2", enabled: false)
  let allUnique = store.menuBarProviders
  #expect(allUnique.map(\.id) == ["relay-1", "codex-2", "claude-1"])
  #expect(allUnique.allSatisfy { $0.ordinal == nil })
}

@MainActor
@Test("Menu bar label width stays constant across every rotated provider")
func menuBarLabelConstantWidth() async throws {
  let temporaryDirectory = try TemporaryDirectory()
  let defaultsFixture = IsolatedUserDefaults()
  defaultsFixture.defaults.set([], forKey: disabledProviderIDsKey)
  let sleeper = ControlledMenuBarSleeper()
  let cacheURL = temporaryDirectory.url.appendingPathComponent("label-width.json")
  try SnapshotCache(fileURL: cacheURL).save(
    UsageSnapshot(
      generatedAt: Date(timeIntervalSince1970: 4_102_444_800),
      providers: [
        // 编号 1，最短百分比
        ProviderUsage(
          provider: descriptor(id: "codex-1", name: "Codex Official A"),
          status: .ok,
          windows: [UsageWindow(name: "five_hour", utilization: 7, resetsAt: nil)]),
        // 编号 2，最长百分比
        ProviderUsage(
          provider: descriptor(id: "codex-2", name: "Codex Official B"),
          status: .ok,
          windows: [UsageWindow(name: "five_hour", utilization: 100, resetsAt: nil)]),
        // 无编号 + 错误态
        ProviderUsage.failure(
          provider: descriptor(id: "relay-1", name: "Relay A", kind: .sub2api),
          error: UsageError(code: "provider_query_failed", message: "boom", transient: true)),
        // 无编号（Claude 只有一个）
        ProviderUsage(
          provider: descriptor(id: "claude-1", name: "Claude Official", app: .claude),
          status: .ok,
          windows: [UsageWindow(name: "five_hour", utilization: 42, resetsAt: nil)]),
      ]
    ))
  let store = UsageStore(
    monitor: monitorAtMissingTemporaryDatabase(in: temporaryDirectory),
    cache: SnapshotCache(fileURL: cacheURL),
    userDefaults: defaultsFixture.defaults,
    menuBarSleep: { duration in
      try await sleeper.sleep(for: duration)
    }
  )

  store.start()

  var sizes: Set<String> = []
  var rotated: [String] = []
  var ordinals: [Int?] = []
  for _ in 0..<4 {
    let provider = try #require(store.currentMenuBarProvider)
    rotated.append(provider.id)
    ordinals.append(provider.ordinal)
    let hosting = NSHostingView(rootView: MenuBarLabel(store: store))
    let size = hosting.fittingSize
    sizes.insert("\(size.width.rounded())x\(size.height.rounded())")

    await sleeper.waitUntilPending(exactly: [.seconds(5)])
    #expect(await sleeper.resumeNext(duration: .seconds(5)))
    await sleeper.waitUntilPending(exactly: [.seconds(5)])
  }

  #expect(rotated == ["codex-1", "codex-2", "relay-1", "claude-1"])
  // 覆盖有编号 / 无编号、低位与满维度、错误态四种极值
  #expect(ordinals == [1, 2, nil, nil])
  // 角标是 overlay，不参与布局，因此有/无编号的 item 尺寸完全一致
  #expect(
    sizes == ["\(MenuBarLabel.totalWidth.rounded())x\(MenuBarLabel.totalHeight.rounded())"])
}

@MainActor
@Test("Ring fraction clamps utilization into 0...1")
func menuBarRingFractionClamping() {
  #expect(MenuBarUsageRing.clamp(nil) == 0)
  #expect(MenuBarUsageRing.clamp(0) == 0)
  #expect(MenuBarUsageRing.clamp(50) == 0.5)
  #expect(MenuBarUsageRing.clamp(100) == 1)
  #expect(MenuBarUsageRing.clamp(137.5) == 1)
  #expect(MenuBarUsageRing.clamp(-12) == 0)
}

@MainActor
@Test("Ring progress starts at the top and sweeps clockwise")
func menuBarRingGeometry() throws {
  // 0% 应完全无进度弧，50% 只覆盖右半圆，100% 覆盖四个象限
  #expect(try tintedQuadrants(fraction: 0) == [])
  #expect(try tintedQuadrants(fraction: 0.5) == [.topRight, .bottomRight])
  #expect(
    try tintedQuadrants(fraction: 1) == [.topLeft, .topRight, .bottomLeft, .bottomRight])
}

@MainActor
@Test("Ordinal badge stays a fixed 9x9 corner dot for one or two digits")
func menuBarOrdinalBadgeFixedSize() {
  #expect(MenuBarLabel.badgeMinDiameter == 9)

  var sizes: Set<String> = []
  for text in ["1", "9", "12", "99"] {
    let badge = NSHostingView(rootView: MenuBarOrdinalBadge(text: text))
    let size = badge.fittingSize
    sizes.insert("\(size.width)x\(size.height)")

    // 外框恒定：两位数只能靠 minimumScaleFactor 缩进同一个圆，绝不允许膨胀
    #expect(size.width == MenuBarLabel.badgeMinDiameter)
    #expect(size.height == MenuBarLabel.badgeMinDiameter)
    #expect(size.width + MenuBarLabel.badgeTrailingInset <= MenuBarLabel.totalWidth)
    #expect(size.height + MenuBarLabel.badgeBottomInset <= MenuBarLabel.totalHeight)
  }
  #expect(sizes.count == 1)

  // 角标只占 item 的一个小角落，而不是接近整宽的占位数字
  #expect(MenuBarLabel.badgeMinDiameter <= MenuBarLabel.totalWidth / 2)
  #expect(MenuBarLabel.badgeMinDiameter <= MenuBarLabel.ringDiameter / 2)
}

@MainActor
@Test("Composited menu bar bitmap actually contains the ring and the corner badge")
func menuBarLabelBitmapContainsRingAndBadge() throws {
  func rep(ordinal: Int?) throws -> NSBitmapImageRep {
    let provider = MenuBarProviderState(
      id: "codex-1",
      name: "Codex Official A",
      app: .codex,
      kind: .officialSubscription,
      ordinal: ordinal,
      status: .ok,
      utilization: 50
    )
    let image = MenuBarLabelRenderer.render(provider: provider, colorScheme: .dark)
    #expect(image.size.width == MenuBarLabel.totalWidth)
    #expect(image.size.height == MenuBarLabel.totalHeight)
    #expect(image.isTemplate == false)
    return try #require(image.representations.first as? NSBitmapImageRep)
  }

  let withBadge = try rep(ordinal: 1)
  let withoutBadge = try rep(ordinal: nil)

  let scale = MenuBarLabelRenderer.renderScale
  #expect(withBadge.pixelsWide == Int(MenuBarLabel.totalWidth * scale))
  #expect(withBadge.pixelsHigh == Int(MenuBarLabel.totalHeight * scale))

  // 圆环底槽覆盖整圈：沿描边中心线采样，绝大多数角度都必须有可见像素。
  // 这条断言直接守住「MenuBarExtra 把 Shape 丢掉、只剩图标和文字」的回归。
  let centerX = MenuBarLabel.totalWidth * scale / 2
  let centerY = MenuBarLabel.totalHeight * scale / 2
  let radius = (MenuBarLabel.ringDiameter - MenuBarLabel.ringLineWidth) / 2 * scale
  var onRing = 0
  let samples = 24
  for step in 0..<samples {
    let angle = Double(step) / Double(samples) * 2 * Double.pi
    let x = Int((centerX + radius * CoreGraphics.cos(angle)).rounded())
    let y = Int((centerY + radius * CoreGraphics.sin(angle)).rounded())
    let color = try #require(withBadge.colorAt(x: x, y: y))
    // 阈值取 0.2：底槽本身就是 primary@0.35，进度弧才是不透明的
    if color.alphaComponent > 0.2 { onRing += 1 }
  }
  #expect(
    onRing >= samples - 2, "ring is missing from the composited bitmap (\(onRing)/\(samples))")

  // 角标只在右下角出现，且必须让该区域的实心像素明显增多
  func solidPixelsInBottomRight(_ rep: NSBitmapImageRep) throws -> Int {
    var count = 0
    for y in Int(centerY)..<rep.pixelsHigh {
      for x in Int(centerX)..<rep.pixelsWide {
        let color = try #require(rep.colorAt(x: x, y: y))
        if color.alphaComponent > 0.9 { count += 1 }
      }
    }
    return count
  }
  let badged = try solidPixelsInBottomRight(withBadge)
  let plain = try solidPixelsInBottomRight(withoutBadge)
  #expect(badged > plain, "corner badge is missing from the composited bitmap")

  // 角标不得溢出到左上区域：没有编号时两张图在左上完全一致
  for y in 0..<Int(centerY) {
    for x in 0..<Int(centerX) {
      let a = try #require(withBadge.colorAt(x: x, y: y))
      let b = try #require(withoutBadge.colorAt(x: x, y: y))
      #expect(abs(a.alphaComponent - b.alphaComponent) < 0.01)
    }
  }
}

@MainActor
@Test("Renderer cache key reacts to state and appearance but ignores float noise")
func menuBarLabelRendererCacheKey() {
  func state(_ utilization: Double?, ordinal: Int? = 1, status: QueryStatus = .ok)
    -> MenuBarProviderState
  {
    MenuBarProviderState(
      id: "codex-1", name: "Codex Official A", app: .codex, kind: .officialSubscription,
      ordinal: ordinal, status: status, utilization: utilization)
  }

  let base = MenuBarLabelRenderer.key(for: state(50), colorScheme: .dark)
  #expect(base == MenuBarLabelRenderer.key(for: state(50.004), colorScheme: .dark))
  #expect(base != MenuBarLabelRenderer.key(for: state(51), colorScheme: .dark))
  #expect(base != MenuBarLabelRenderer.key(for: state(50), colorScheme: .light))
  #expect(base != MenuBarLabelRenderer.key(for: state(50, ordinal: 2), colorScheme: .dark))
  #expect(base != MenuBarLabelRenderer.key(for: state(50, status: .error), colorScheme: .dark))
  #expect(
    MenuBarLabelRenderer.key(for: nil, colorScheme: .dark)
      != MenuBarLabelRenderer.key(for: nil, colorScheme: .light))
}

@MainActor
@Test("Effective color scheme follows the app appearance, not just the SwiftUI environment")
func menuBarLabelEffectiveColorScheme() {
  let match = NSApplication.shared.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua])
  let expected: ColorScheme = match == .darkAqua ? .dark : .light

  // 两个 fallback 都必须被系统外观覆盖，否则外观错判会让底槽在菜单栏上消失
  #expect(MenuBarLabelRenderer.effectiveColorScheme(fallback: .light) == expected)
  #expect(MenuBarLabelRenderer.effectiveColorScheme(fallback: .dark) == expected)
}

@MainActor
@Test("Ring track stays opaque enough to be visible in the menu bar")
func menuBarRingTrackVisibility() {
  #expect(MenuBarUsageRing.trackOpacity >= 0.35)
}

@MainActor
@Test("Menu bar label keeps its fixed 24x22 footprint with and without a badge")
func menuBarLabelFixedFootprint() throws {
  #expect(MenuBarLabel.totalWidth == 24)
  #expect(MenuBarLabel.totalHeight == 22)
  #expect(MenuBarLabel.ringDiameter == 20)
  // 图标放大到 14pt，但必须仍落在 20 - 2.5 = 17.5pt 的环内直径里
  #expect(MenuBarLabel.iconSize == 14)
  #expect(MenuBarLabel.iconSize <= MenuBarLabel.ringDiameter - MenuBarLabel.ringLineWidth)
  // @4x 合成：96x88px 光栅，仍按 24x22pt 标定
  #expect(MenuBarLabelRenderer.renderScale == 4)
  // 状态维度扩到「状态 x 陈旧 x 外观」后放宽到 48，但仍必须是有界的
  #expect(MenuBarLabelRenderer.cacheLimit == 48)

  // 角标是 overlay，无论渲染与否都不得改变 item 尺寸
  var sizes: Set<String> = []
  for ordinal in [nil, 1, 12] as [Int?] {
    let badge = MenuBarOrdinalFormatter.text(for: ordinal)
    let content = ZStack {
      MenuBarUsageRing(fraction: 0.5, tint: .red)
    }
    .frame(width: MenuBarLabel.totalWidth, height: MenuBarLabel.totalHeight)
    .overlay(alignment: .bottomTrailing) {
      if !badge.isEmpty {
        MenuBarOrdinalBadge(text: badge)
          .padding(.trailing, MenuBarLabel.badgeTrailingInset)
          .padding(.bottom, MenuBarLabel.badgeBottomInset)
      }
    }
    let size = NSHostingView(rootView: content).fittingSize
    sizes.insert("\(size.width)x\(size.height)")
  }
  #expect(sizes == ["24.0x22.0"])
}

@MainActor
@Test("Brand icon resource keys separate the three provider categories")
func menuBarBrandIconResourceKeys() {
  let codexOfficial = MenuBarProviderCategory(app: .codex, kind: .officialSubscription)
  let codexRelay = MenuBarProviderCategory(app: .codex, kind: .sub2api)
  let claudeOfficial = MenuBarProviderCategory(app: .claude, kind: .officialSubscription)

  #expect(MenuBarBrandIcon.resourceName(for: codexOfficial) == "openai-blossom-template")
  #expect(MenuBarBrandIcon.resourceName(for: codexRelay) == "relay-template")
  #expect(MenuBarBrandIcon.resourceName(for: claudeOfficial) == "claude-template")

  // 官方识别资产与项目自有 relay 标记必须保持三个独立资源键。
  let keys = [codexOfficial, codexRelay, claudeOfficial].map(MenuBarBrandIcon.resourceName(for:))
  #expect(Set(keys).count == 3)
}

@MainActor
@Test("Missing bundle resources fall back to SF Symbols that actually resolve")
func menuBarBrandIconFallsBackToSymbols() throws {
  let empty = try TemporaryDirectory()
  let bundle = try #require(Bundle(url: empty.url))
  let categories = [
    MenuBarProviderCategory(app: .codex, kind: .officialSubscription),
    MenuBarProviderCategory(app: .codex, kind: .sub2api),
    MenuBarProviderCategory(app: .claude, kind: .officialSubscription),
  ]

  for category in categories {
    // 空 bundle 取不到资源时必须安静返回 nil，而不是崩溃或返回空白图
    #expect(MenuBarBrandIcon.image(for: category, in: bundle) == nil)
    let fallback = MenuBarProviderSymbol.name(for: category)
    #expect(NSImage(systemSymbolName: fallback, accessibilityDescription: nil) != nil)
  }
  #expect(
    NSImage(systemSymbolName: MenuBarProviderSymbol.placeholder, accessibilityDescription: nil)
      != nil)
}

@MainActor
@Test("Shipped brand PNGs are transparent, non-empty, white template masks")
func menuBarBrandIconAssets() throws {
  let icons = repositoryRoot().appendingPathComponent("Resources/Icons")
  let categories = [
    MenuBarProviderCategory(app: .codex, kind: .officialSubscription),
    MenuBarProviderCategory(app: .codex, kind: .sub2api),
    MenuBarProviderCategory(app: .claude, kind: .officialSubscription),
  ]
  var checked = 0

  for category in categories {
    for (pixels, fileName) in zip(
      MenuBarBrandIcon.pixelSizes, MenuBarBrandIcon.fileNames(for: category))
    {
      let url = icons.appendingPathComponent(fileName)
      let data = try #require(try? Data(contentsOf: url), "missing \(fileName)")
      let rep = try #require(NSBitmapImageRep(data: data), "undecodable \(fileName)")

      #expect(rep.pixelsWide == pixels)
      #expect(rep.pixelsHigh == pixels)
      #expect(rep.hasAlpha)

      var opaque = 0
      var transparent = 0
      var nonWhite = 0
      for y in 0..<rep.pixelsHigh {
        for x in 0..<rep.pixelsWide {
          let color = try #require(rep.colorAt(x: x, y: y))
          let alpha = color.alphaComponent
          if alpha < 0.02 {
            transparent += 1
            continue
          }
          if alpha > 0.98 {
            opaque += 1
            // template mask 的可见像素必须是白色，颜色一律交给 SwiftUI 着色
            if color.redComponent < 0.99 || color.greenComponent < 0.99
              || color.blueComponent < 0.99
            {
              nonWhite += 1
            }
          }
        }
      }

      #expect(opaque > 0, "\(fileName) has no solid pixels")
      #expect(transparent > 0, "\(fileName) has no transparent background")
      #expect(nonWhite == 0, "\(fileName) has \(nonWhite) non-white solid pixels")
      checked += 1
    }
  }

  #expect(checked == 12)
  #expect(MenuBarBrandIcon.pixelSizes == [16, 20, 32, 64])
}

/// 一张 template mask 的墨迹几何，坐标已换算到 MenuBarLabel 的 item 坐标系（24x22pt）。
private struct BrandInkGeometry {
  /// 最外侧墨迹到图标中心的距离
  var maxRadius = 0.0
  /// 最近墨迹到右下角编号角标圆心的距离
  var minBadgeDistance = Double.greatestFiniteMagnitude
  var pixels = 0
}

@MainActor
private func inkGeometry(
  of fileName: String,
  where include: (Double, Double) -> Bool = { _, _ in true }
) throws -> BrandInkGeometry {
  let url = repositoryRoot().appendingPathComponent("Resources/Icons/\(fileName)")
  let data = try #require(try? Data(contentsOf: url))
  let rep = try #require(NSBitmapImageRep(data: data))
  let n = rep.pixelsWide
  #expect(n == rep.pixelsHigh)

  let icon = Double(MenuBarLabel.iconSize)
  let originX = (Double(MenuBarLabel.totalWidth) - icon) / 2
  let originY = (Double(MenuBarLabel.totalHeight) - icon) / 2
  let badgeRadius = Double(MenuBarLabel.badgeMinDiameter) / 2
  let badgeX = Double(MenuBarLabel.totalWidth - MenuBarLabel.badgeTrailingInset) - badgeRadius
  let badgeY = Double(MenuBarLabel.totalHeight - MenuBarLabel.badgeBottomInset) - badgeRadius
  let center = Double(n - 1) / 2

  var geometry = BrandInkGeometry()
  for y in 0..<n {
    for x in 0..<n {
      let color = try #require(rep.colorAt(x: x, y: y))
      guard color.alphaComponent > 0.1 else { continue }
      let fx = Double(x) / Double(n)
      let fy = Double(y) / Double(n)
      guard include(fx, fy) else { continue }

      geometry.pixels += 1
      let dx = Double(x) - center
      let dy = Double(y) - center
      geometry.maxRadius = max(
        geometry.maxRadius, (dx * dx + dy * dy).squareRoot() / Double(n) * icon)

      let px = originX + (Double(x) + 0.5) / Double(n) * icon
      let py = originY + (Double(y) + 0.5) / Double(n) * icon
      let bd = ((px - badgeX) * (px - badgeX) + (py - badgeY) * (py - badgeY)).squareRoot()
      geometry.minBadgeDistance = min(geometry.minBadgeDistance, bd - badgeRadius)
    }
  }
  return geometry
}

@MainActor
@Test("Neutral relay route stays legible and clears the ring stroke at iconSize 14")
func menuBarRelayMarkGeometry() throws {
  let relay = "relay-template-64.png"
  let whole = try inkGeometry(of: relay)
  let leftNode = try inkGeometry(of: relay) { fx, fy in fx < 0.28 && fy > 0.45 }
  let centerNode = try inkGeometry(of: relay) { fx, fy in
    fx > 0.34 && fx < 0.66 && fy < 0.58
  }
  let rightNode = try inkGeometry(of: relay) { fx, fy in fx > 0.72 && fy > 0.45 }

  #expect(whole.pixels > 0, "relay route is missing")
  #expect(leftNode.pixels > 0, "relay route left node is missing")
  #expect(centerNode.pixels > 0, "relay route center node is missing")
  #expect(rightNode.pixels > 0, "relay route right node is missing")

  // 圆环描边带内缘：路径半径 8.75pt 减去半个 2.5pt 线宽。
  let ringInnerEdge = Double(
    (MenuBarLabel.ringDiameter - MenuBarLabel.ringLineWidth) / 2 - MenuBarLabel.ringLineWidth / 2)
  #expect(whole.maxRadius < ringInnerEdge, "relay route touches the ring stroke")
}

@MainActor
@Test("QuotaRosette branding loads the formal app icon with a fixed header footprint")
func quotaRosetteBrandingContract() throws {
  let root = repositoryRoot()
  let package = try String(
    contentsOf: root.appendingPathComponent("Package.swift"), encoding: .utf8)
  let info = try String(
    contentsOf: root.appendingPathComponent("Resources/Info.plist"), encoding: .utf8)
  let summary = try String(
    contentsOf: root.appendingPathComponent("Sources/UsageMonitorApp/UI/SummaryView.swift"),
    encoding: .utf8)

  #expect(package.contains("name: \"QuotaRosette\""))
  #expect(package.contains(".executable(name: \"usage-monitor\""))
  #expect(package.contains(".executable(name: \"UsageMonitorApp\""))
  #expect(info.components(separatedBy: "<string>QuotaRosette</string>").count == 3)
  #expect(info.contains("<string>com.sylar.ai-usage-monitor</string>"))
  #expect(info.contains("<key>CFBundleIconFile</key>"))
  #expect(info.contains("<string>QuotaRosette.icns</string>"))
  #expect(!summary.contains("Text(\"Q\")"))
  #expect(summary.contains("AppBrandLogoView()"))
  #expect(summary.contains("Text(\"QuotaRosette\")"))
  #expect(summary.contains("Text(strings.live)"))
  #expect(summary.contains(".fixedSize(horizontal: true, vertical: false)"))

  let tabTextStart = try #require(summary.range(of: "Text(mode.title(strings: strings))"))
  let tabFrame = try #require(
    summary.range(
      of: ".frame(width: 54, height: 26)", range: tabTextStart.lowerBound..<summary.endIndex))
  let tabModifiers = summary[tabTextStart.lowerBound..<tabFrame.upperBound]
  #expect(tabModifiers.contains(".lineLimit(1)"))
  #expect(tabModifiers.contains(".minimumScaleFactor(0.85)"))
  #expect(summary.contains(".frame(width: 108, height: 28)"))

  let sourceIcon = root.appendingPathComponent("Resources/Brand/QuotaRosette.icns")
  let image = try #require(AppBrandLogo.image(at: sourceIcon))
  #expect(image.isValid)
  let hosted = NSHostingView(rootView: AppBrandLogoView(image: image))
  #expect(hosted.fittingSize == NSSize(width: 25, height: 25))

  let emptyDirectory = try TemporaryDirectory()
  let emptyBundle = try #require(Bundle(url: emptyDirectory.url))
  #expect(AppBrandLogo.image(in: emptyBundle) == nil)

  let builtApp = root.appendingPathComponent("dist/QuotaRosette.app")
  if let bundle = Bundle(url: builtApp), FileManager.default.fileExists(atPath: builtApp.path) {
    #expect(AppBrandLogo.image(in: bundle) != nil)
  }
}

@MainActor
@Test("Build script copies and verifies every brand icon into the bundle")
func buildScriptBundlesBrandIcons() throws {
  let root = repositoryRoot()
  let script = try #require(
    try? String(contentsOf: root.appendingPathComponent("scripts/build-app.sh"), encoding: .utf8))

  #expect(script.contains("APP_NAME=\"QuotaRosette\""))
  #expect(script.contains("APP_DIR=\"$ROOT/dist/$APP_NAME.app\""))
  #expect(script.contains("$CONTENTS/Resources/Icons"))
  #expect(script.contains("QuotaRosette.icns"))
  #expect(script.contains("$ROOT/LICENSE"))
  #expect(script.contains("$ROOT/THIRD_PARTY_NOTICES.md"))
  #expect(script.contains("hasAlpha"))
  for name in ["openai-blossom-template", "relay-template", "claude-template"] {
    #expect(script.contains(name), "build-app.sh does not bundle \(name)")
  }

  // 若本机已构建过 app bundle，则同时校验产物里的资源确实存在
  let bundled = root.appendingPathComponent("dist/QuotaRosette.app/Contents/Resources/Icons")
  guard FileManager.default.fileExists(atPath: bundled.path) else { return }
  for category in [
    MenuBarProviderCategory(app: .codex, kind: .officialSubscription),
    MenuBarProviderCategory(app: .codex, kind: .sub2api),
    MenuBarProviderCategory(app: .claude, kind: .officialSubscription),
  ] {
    for fileName in MenuBarBrandIcon.fileNames(for: category) {
      let url = bundled.appendingPathComponent(fileName)
      let size = (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0
      #expect(size > 0, "bundle is missing \(fileName)")
    }
  }
}

/// 从测试源文件位置回溯到包根目录，避免依赖 swift test 的当前工作目录。
private func repositoryRoot() -> URL {
  URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()  // UsageMonitorAppTests/
    .deletingLastPathComponent()  // Tests/
    .deletingLastPathComponent()  // 包根
}

private enum RingQuadrant: Hashable {
  case topLeft, topRight, bottomLeft, bottomRight
}

/// 离屏渲染圆环，统计哪些象限出现了进度色像素。
/// 底槽是低透明度的中性色，不会命中红色阈值。
@MainActor
private func tintedQuadrants(fraction: Double) throws -> Set<RingQuadrant> {
  let diameter: CGFloat = 60
  let renderer = ImageRenderer(
    content: MenuBarUsageRing(fraction: fraction, tint: .red, diameter: diameter, lineWidth: 8))
  renderer.scale = 1
  let image = try #require(renderer.cgImage)

  let width = image.width
  let height = image.height
  var pixels = [UInt8](repeating: 0, count: width * height * 4)
  let context = try #require(
    CGContext(
      data: &pixels,
      width: width,
      height: height,
      bitsPerComponent: 8,
      bytesPerRow: width * 4,
      space: CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
  context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))

  // 行 0 为图像顶部；中心十字附近的像素属于弧端点，排除后避免边界歧义
  let centerX = width / 2
  let centerY = height / 2
  let margin = 5
  var found: Set<RingQuadrant> = []
  for y in 0..<height where abs(y - centerY) > margin {
    for x in 0..<width where abs(x - centerX) > margin {
      let offset = (y * width + x) * 4
      let red = pixels[offset]
      let green = pixels[offset + 1]
      let blue = pixels[offset + 2]
      let alpha = pixels[offset + 3]
      guard alpha > 200, red > 150, green < 100, blue < 100 else { continue }
      switch (x < centerX, y < centerY) {
      case (true, true): found.insert(.topLeft)
      case (false, true): found.insert(.topRight)
      case (true, false): found.insert(.bottomLeft)
      case (false, false): found.insert(.bottomRight)
      }
    }
  }
  return found
}

@MainActor
@Test("CC Switch read failures preserve cached data and expose a source warning")
func providerSourceFailurePreservesCache() async throws {
  let temporaryDirectory = try TemporaryDirectory()
  let defaultsFixture = IsolatedUserDefaults()
  defaultsFixture.defaults.set([], forKey: disabledProviderIDsKey)
  let snapshot = UsageSnapshot(
    generatedAt: Date(timeIntervalSince1970: 1_700_000_000),
    providers: [
      ProviderUsage(
        provider: descriptor(id: "cached", name: "Cached"),
        status: .ok,
        queriedAt: Date(timeIntervalSince1970: 1_699_999_000),
        windows: [UsageWindow(name: "five_hour", utilization: 25, resetsAt: nil)]
      )
    ]
  )
  let cacheURL = temporaryDirectory.url.appendingPathComponent("source-failure.json")
  try SnapshotCache(fileURL: cacheURL).save(snapshot)
  let store = UsageStore(
    monitor: monitorAtMissingTemporaryDatabase(in: temporaryDirectory),
    cache: SnapshotCache(fileURL: cacheURL),
    userDefaults: defaultsFixture.defaults
  )

  store.start()
  await store.refresh(force: true)

  #expect(store.snapshot == snapshot)
  #expect(store.sourceError?.code == "ccswitch_db_not_found")
  #expect(store.currentMenuBarProvider?.id == "cached")
}

@MainActor
@Test(
  "Background system notifications force one main-actor refresh without zeroing cached usage",
  arguments: ForcedRefreshTrigger.allCases)
private func backgroundSystemNotificationForcesRefresh(_ trigger: ForcedRefreshTrigger) async throws
{
  let temporaryDirectory = try TemporaryDirectory()
  let database = try Sub2APIProviderDatabase(directory: temporaryDirectory)
  let defaultsFixture = IsolatedUserDefaults()
  defaultsFixture.defaults.set([], forKey: disabledProviderIDsKey)
  let notificationCenter = NotificationCenter()
  let http = SuspendedHTTPClient(
    response: Data(
      #"{"subscription":{"daily_usage_usd":1.25,"daily_limit_usd":100},"daily_usage":[]}"#
        .utf8))
  let cachedDailyUsage = 35.390352
  let provider = descriptor(
    id: Sub2APIProviderDatabase.providerID,
    name: "Relay Primary",
    kind: .sub2api
  )
  let cachedSnapshot = UsageSnapshot(
    generatedAt: Date().addingTimeInterval(60),
    providers: [
      ProviderUsage(
        provider: provider,
        status: .ok,
        sub2api: sub2APIDetails(
          subscription: SubscriptionLimits(
            dailyUsageUSD: cachedDailyUsage,
            dailyLimitUSD: 100,
            weeklyUsageUSD: nil,
            weeklyLimitUSD: nil,
            monthlyUsageUSD: nil,
            monthlyLimitUSD: nil,
            weeklyWindowStart: nil,
            expiresAt: nil
          ))
      )
    ])
  let cacheURL = temporaryDirectory.url.appendingPathComponent("day-change.json")
  try SnapshotCache(fileURL: cacheURL).save(cachedSnapshot)
  let store = UsageStore(
    monitor: UsageMonitor(
      repository: CCSwitchRepository(databaseURL: database.url),
      http: http,
      claudeCredentialStore: UnexpectedClaudeCredentialStore()
    ),
    cache: SnapshotCache(fileURL: cacheURL),
    userDefaults: defaultsFixture.defaults,
    wakeNotificationCenter: notificationCenter,
    calendarNotificationCenter: notificationCenter
  )

  store.start()
  #expect(store.snapshot?.providers.first?.sub2api?.subscription?.dailyUsageUSD == cachedDailyUsage)
  for _ in 0..<3 { await Task.yield() }
  #expect(await http.requestCount() == 0)

  await postInBackground(trigger.name, to: notificationCenter)
  await http.waitUntilRequested()

  #expect(store.isRefreshing)
  #expect(store.snapshot?.providers.first?.sub2api?.subscription?.dailyUsageUSD == cachedDailyUsage)
  #expect(store.snapshot?.providers.first?.sub2api?.subscription?.dailyUsageUSD != 0)

  await http.complete()

  #expect(await waitForDailyUsage(1.25, in: store))
  #expect(await waitForRefreshToDrain(in: store))
  #expect(!store.isRefreshing)
  #expect(await http.requestCount() == 1)
}

private enum ForcedRefreshTrigger: String, CaseIterable, Sendable {
  case calendarDayChanged
  case didWake

  var name: Notification.Name {
    switch self {
    case .calendarDayChanged: return .NSCalendarDayChanged
    case .didWake: return NSWorkspace.didWakeNotification
    }
  }
}

private func postInBackground(_ name: Notification.Name, to center: NotificationCenter) async {
  await withCheckedContinuation { continuation in
    DispatchQueue.global(qos: .userInitiated).async {
      center.post(name: name, object: nil)
      continuation.resume()
    }
  }
}

private func descriptor(
  id: String,
  name: String,
  app: AppKind = .codex,
  kind: ProviderKind = .officialSubscription
) -> ProviderDescriptor {
  ProviderDescriptor(
    id: id,
    name: name,
    app: app,
    kind: kind,
    isCurrent: true
  )
}

private func sub2APIDetails(subscription: SubscriptionLimits?) -> Sub2APIDetails {
  Sub2APIDetails(
    mode: nil,
    isValid: nil,
    subscription: subscription,
    today: nil,
    total: nil,
    dailyUsage: [],
    modelStats: [],
    averageDurationMs: nil,
    rpm: nil,
    tpm: nil
  )
}

private func monitorAtMissingTemporaryDatabase(in directory: TemporaryDirectory) -> UsageMonitor {
  UsageMonitor(
    repository: CCSwitchRepository(
      databaseURL: directory.url.appendingPathComponent("missing.db")),
    http: UnexpectedHTTPClient(),
    claudeCredentialStore: UnexpectedClaudeCredentialStore()
  )
}

private func codexResponse(utilization: Double) -> Data {
  Data(
    """
    {"rate_limit":{"primary_window":{"used_percent":\(utilization),"limit_window_seconds":18000}}}
    """.utf8)
}

private struct UnexpectedHTTPClient: HTTPClient {
  func send(_ request: URLRequest) async throws -> HTTPResponse {
    throw UsageError(
      code: "unexpected_http",
      message: "Unexpected HTTP request to \(request.url?.absoluteString ?? "nil")")
  }
}

private struct UnexpectedClaudeCredentialStore: ClaudeCredentialLoading {
  func load() throws -> ClaudeCredential {
    throw UsageError(code: "unexpected_keychain", message: "Unexpected credential access")
  }
}

private actor ScriptedHTTPClient: HTTPClient {
  enum Outcome: Sendable {
    case success(Data)
    case failure(UsageError)
  }

  private var scripts: [String: [Outcome]]

  init(scripts: [String: [Outcome]]) {
    self.scripts = scripts
  }

  func send(_ request: URLRequest) async throws -> HTTPResponse {
    let accountID = request.value(forHTTPHeaderField: "ChatGPT-Account-Id") ?? ""
    guard var outcomes = scripts[accountID], !outcomes.isEmpty else {
      throw UsageError(
        code: "unexpected_request", message: "No scripted response for \(accountID)")
    }
    let outcome = outcomes.removeFirst()
    scripts[accountID] = outcomes
    switch outcome {
    case .success(let data):
      return HTTPResponse(statusCode: 200, data: data)
    case .failure(let error):
      throw error
    }
  }
}

private actor SuspendedHTTPClient: HTTPClient {
  private let response: Data
  private var requests = 0
  private var requestWaiters: [CheckedContinuation<Void, Never>] = []
  private var responseWaiter: CheckedContinuation<HTTPResponse, Never>?
  private var shouldComplete = false

  init(response: Data) {
    self.response = response
  }

  func send(_ request: URLRequest) async throws -> HTTPResponse {
    requests += 1
    for waiter in requestWaiters {
      waiter.resume()
    }
    requestWaiters.removeAll()
    return await withCheckedContinuation { continuation in
      if shouldComplete {
        continuation.resume(returning: HTTPResponse(statusCode: 200, data: response))
      } else {
        responseWaiter = continuation
      }
    }
  }

  func waitUntilRequested() async {
    guard requests == 0 else { return }
    await withCheckedContinuation { continuation in
      requestWaiters.append(continuation)
    }
  }

  func complete() {
    shouldComplete = true
    responseWaiter?.resume(returning: HTTPResponse(statusCode: 200, data: response))
    responseWaiter = nil
  }

  func requestCount() -> Int {
    requests
  }
}

@MainActor
private func waitForDailyUsage(_ expected: Double, in store: UsageStore) async -> Bool {
  for _ in 0..<10_000 {
    if store.snapshot?.providers.first?.sub2api?.subscription?.dailyUsageUSD == expected {
      return true
    }
    await Task.yield()
  }
  return false
}

@MainActor
private func waitForRefreshToDrain(in store: UsageStore) async -> Bool {
  for _ in 0..<10_000 {
    if !store.isRefreshing {
      await Task.yield()
      if !store.isRefreshing { return true }
    } else {
      await Task.yield()
    }
  }
  return false
}

private actor ControlledMenuBarSleeper {
  private struct Waiter {
    let id: UUID
    let duration: Duration
    let continuation: CheckedContinuation<Void, Error>
  }

  private struct PendingObserver {
    let expected: [Duration]
    let continuation: CheckedContinuation<Void, Never>
  }

  private var waiters: [Waiter] = []
  private var pendingObservers: [PendingObserver] = []

  func sleep(for duration: Duration) async throws {
    let id = UUID()
    try Task.checkCancellation()
    try await withTaskCancellationHandler {
      try await withCheckedThrowingContinuation { continuation in
        waiters.append(Waiter(id: id, duration: duration, continuation: continuation))
        resumeSatisfiedObservers()
      }
    } onCancel: {
      Task { await self.cancel(id: id) }
    }
  }

  func waitUntilPending(exactly expected: [Duration]) async {
    guard waiters.map(\.duration) != expected else { return }
    await withCheckedContinuation { continuation in
      pendingObservers.append(PendingObserver(expected: expected, continuation: continuation))
    }
  }

  func resumeNext(duration: Duration) -> Bool {
    guard let index = waiters.firstIndex(where: { $0.duration == duration }) else {
      return false
    }
    let waiter = waiters.remove(at: index)
    resumeSatisfiedObservers()
    waiter.continuation.resume()
    return true
  }

  private func cancel(id: UUID) {
    guard let index = waiters.firstIndex(where: { $0.id == id }) else { return }
    let waiter = waiters.remove(at: index)
    resumeSatisfiedObservers()
    waiter.continuation.resume(throwing: CancellationError())
  }

  private func resumeSatisfiedObservers() {
    let durations = waiters.map(\.duration)
    var remaining: [PendingObserver] = []
    for observer in pendingObservers {
      if observer.expected == durations {
        observer.continuation.resume()
      } else {
        remaining.append(observer)
      }
    }
    pendingObservers = remaining
  }
}

private final class TemporaryDirectory {
  let url: URL

  init() throws {
    url = FileManager.default.temporaryDirectory
      .appendingPathComponent("UsageMonitorAppTests-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
  }

  deinit {
    try? FileManager.default.removeItem(at: url)
  }
}

private final class IsolatedUserDefaults {
  let defaults: UserDefaults
  private let suiteName: String

  init() {
    suiteName = "UsageMonitorAppTests.\(UUID().uuidString)"
    guard let defaults = UserDefaults(suiteName: suiteName) else {
      fatalError("Could not create isolated UserDefaults")
    }
    self.defaults = defaults
    defaults.removePersistentDomain(forName: suiteName)
  }

  deinit {
    defaults.removePersistentDomain(forName: suiteName)
  }
}

private struct ProviderFixture {
  let id: String
  let name: String
  let accountID: String
}

private final class ProviderDatabase {
  let url: URL

  init(directory: TemporaryDirectory, providers: [ProviderFixture]) throws {
    url = directory.url.appendingPathComponent("cc-switch.db")
    let rows = try providers.map { provider -> String in
      let settings = try JSONSerialization.data(withJSONObject: [
        "auth": [
          "auth_mode": "chatgpt",
          "tokens": [
            "access_token": "test-token",
            "account_id": provider.accountID,
          ],
        ]
      ])
      let settingsJSON = String(decoding: settings, as: UTF8.self)
      return
        "INSERT INTO providers VALUES (\(sqlQuote(provider.id)), 'codex', \(sqlQuote(provider.name)), \(sqlQuote(settingsJSON)), 'official', 1, '{}', 0);"
    }
    try runSQLite(
      databaseURL: url,
      sql: """
        CREATE TABLE providers (
          id TEXT, app_type TEXT, name TEXT, settings_config TEXT,
          category TEXT, is_current INTEGER, meta TEXT, sort_index INTEGER
        );
        \(rows.joined(separator: "\n"))
        """)
  }
}

private final class Sub2APIProviderDatabase {
  static let providerID = "sub2api-day-change"

  let url: URL

  init(directory: TemporaryDirectory) throws {
    url = directory.url.appendingPathComponent("sub2api.db")
    let settings = try JSONSerialization.data(withJSONObject: [
      "config": """
      model_provider = "sub2api"
      [model_providers.sub2api]
      base_url = "https://day-change.example.test/backend"
      experimental_bearer_token = "test-token"
      """
    ])
    let settingsJSON = String(decoding: settings, as: UTF8.self)
    try runSQLite(
      databaseURL: url,
      sql: """
        CREATE TABLE providers (
          id TEXT, app_type TEXT, name TEXT, settings_config TEXT,
          category TEXT, is_current INTEGER, meta TEXT, sort_index INTEGER
        );
        INSERT INTO providers VALUES (
          \(sqlQuote(Self.providerID)), 'codex', 'Relay Primary',
          \(sqlQuote(settingsJSON)), NULL, 1, '{}', 0
        );
        """)
  }
}

private func runSQLite(databaseURL: URL, sql: String) throws {
  let process = Process()
  let standardError = Pipe()
  process.executableURL = URL(fileURLWithPath: "/usr/bin/sqlite3")
  process.arguments = [databaseURL.path, sql]
  process.standardError = standardError
  try process.run()
  process.waitUntilExit()
  guard process.terminationStatus == 0 else {
    let error = standardError.fileHandleForReading.readDataToEndOfFile()
    throw UsageError(
      code: "fixture_sql_failed",
      message: String(decoding: error, as: UTF8.self)
    )
  }
}

private func sqlQuote(_ value: String) -> String {
  "'" + value.replacingOccurrences(of: "'", with: "''") + "'"
}

@MainActor
@Test("Overview countdown keeps day/hour/minute units and covers every degenerate state")
func compactCountdownStates() {
  let chinese = AppStrings(language: .chinese)
  let english = AppStrings(language: .english)
  let now = Date(timeIntervalSince1970: 2_000_000_000)
  let minute: TimeInterval = 60
  let hour: TimeInterval = 3600
  let day: TimeInterval = 86400
  func text(_ seconds: TimeInterval) -> String {
    CompactCountdown.text(to: now.addingTimeInterval(seconds), now: now, strings: chinese)
  }

  // 天 + 时 + 分，零单位省略
  #expect(text(5 * day + 8 * hour + 12 * minute) == "5天8时12分")
  #expect(text(5 * day) == "5天")
  #expect(text(2 * day + 30 * minute) == "2天30分")
  #expect(text(2 * day + 3 * hour) == "2天3时")

  // 时 + 分
  #expect(text(4 * hour + 12 * minute) == "4时12分")
  #expect(text(hour) == "1时")
  #expect(text(minute) == "1分")

  // 秒被截断，永远不出现在文案里
  #expect(text(4 * hour + 12 * minute + 59) == "4时12分")
  #expect(!text(5 * day + 8 * hour + 12 * minute + 59).contains("秒"))

  // 不足一分钟 / 已过期
  #expect(text(59) == chinese.countdownImminent)
  #expect(text(1) == chinese.countdownImminent)
  #expect(text(0) == chinese.countdownElapsed)
  #expect(text(-hour) == chinese.countdownElapsed)

  // 重置时间缺失或不可解析
  #expect(
    CompactCountdown.text(resetsAt: nil, now: now, strings: chinese) == chinese.countdownUnknown)
  #expect(
    CompactCountdown.text(resetsAt: "", now: now, strings: chinese) == chinese.countdownUnknown)
  #expect(
    CompactCountdown.text(resetsAt: "not-a-date", now: now, strings: chinese)
      == chinese.countdownUnknown)
  #expect(
    CompactCountdown.text(
      resetsAt: "2024-01-02T03:04:05Z",
      now: Date(timeIntervalSince1970: 1_704_164_645).addingTimeInterval(-4 * hour - 12 * minute),
      strings: chinese)
      == "4时12分")

  // VoiceOver 句子不能把这三种状态拼成病句
  #expect(CompactCountdown.spoken("4时12分", strings: chinese) == "4时12分后刷新")
  #expect(
    CompactCountdown.spoken(chinese.countdownImminent, strings: chinese) == "1 分钟内刷新")
  #expect(
    CompactCountdown.spoken(chinese.countdownUnknown, strings: chinese) == "刷新时间未知")
  #expect(
    CompactCountdown.spoken(chinese.countdownElapsed, strings: chinese)
      == chinese.countdownElapsed)
  #expect(
    CompactCountdown.text(
      to: now.addingTimeInterval(4 * hour + 12 * minute), now: now, strings: english)
      == "4h12m")
  #expect(CompactCountdown.spoken("4h12m", strings: english) == "Refreshes in 4h12m")

  // 概览的短文案不得反向改动"全部"模式沿用的 UsageFormat.resetText 文案
  #expect(UsageFormat.resetText(to: now, now: now, strings: chinese) == "已重置")
  #expect(
    UsageFormat.resetText(to: now.addingTimeInterval(59), now: now, strings: chinese)
      == "1 分钟内重置")
  #expect(
    UsageFormat.resetText(to: now.addingTimeInterval(hour), now: now, strings: chinese)
      .hasSuffix("后重置"))
}

@MainActor
@Test("Overview promotes the current Codex provider and the Claude official one to the first row")
func compactOfficialOrdering() {
  func usage(_ id: String, app: AppKind, isCurrent: Bool) -> ProviderUsage {
    ProviderUsage(
      provider: ProviderDescriptor(
        id: id, name: id, app: app, kind: .officialSubscription, isCurrent: isCurrent),
      status: .ok
    )
  }

  let providers = [
    usage("codex-a", app: .codex, isCurrent: false),
    usage("codex-b", app: .codex, isCurrent: true),
    usage("codex-c", app: .codex, isCurrent: false),
    usage("claude", app: .claude, isCurrent: false),
  ]
  let ordered = CompactSummaryView.officialOrder(providers)
  #expect(ordered.map(\.provider.id) == ["codex-b", "claude", "codex-a", "codex-c"])
  #expect(
    CompactSummaryView.gridRows(ordered).map { $0.map(\.provider.id) }
      == [["codex-b", "claude"], ["codex-a", "codex-c"]])

  // 幂等：已排好的结果再排一次不变
  #expect(
    CompactSummaryView.officialOrder(ordered).map(\.provider.id) == ordered.map(\.provider.id))

  // 没有当前项时退回该 app 的第一项，其余相对顺序保持不变
  let noCurrent = [
    usage("codex-a", app: .codex, isCurrent: false),
    usage("codex-b", app: .codex, isCurrent: false),
    usage("claude", app: .claude, isCurrent: false),
  ]
  #expect(
    CompactSummaryView.officialOrder(noCurrent).map(\.provider.id)
      == ["codex-a", "claude", "codex-b"])

  // 只有一类 provider 时布局自然收缩，末行奇数项照常成行
  let codexOnly = [usage("codex-a", app: .codex, isCurrent: true)]
  #expect(CompactSummaryView.officialOrder(codexOnly).map(\.provider.id) == ["codex-a"])
  #expect(CompactSummaryView.gridRows(codexOnly).map(\.count) == [1])
  #expect(CompactSummaryView.gridRows(providers + codexOnly).map(\.count) == [2, 2, 1])
  #expect(CompactSummaryView.gridRows([]).isEmpty)
}

@MainActor
@Test("Overview brand cells keep a fixed footprint regardless of percent digits or countdown")
func compactBrandCellFixedFootprint() {
  // 420pt 弹窗下两列品牌单元正好填满，没有任何水平 inset
  #expect(SummaryWindowLayout.width == 420)
  #expect(CompactLayout.officialColumns == 2)
  #expect(CompactLayout.officialCell == 210)
  #expect(CompactLayout.officialCell * 2 == SummaryWindowLayout.width)
  // 官方第一列色块与 Sub2API 色块必须是同一个 34pt 宽度、同一个 x=0 起点
  #expect(CompactLayout.brandBlockWidth == 34)
  #expect(
    CompactLayout.brandBlockWidth + CompactLayout.officialDetailWidth
      == CompactLayout.officialCell)
  #expect(
    CompactLayout.brandBlockWidth + CompactLayout.dailyBarWidth + CompactLayout.dailyValueWidth
      < SummaryWindowLayout.width)
  // 分段圆环固定 40×40，内部 31pt 圆配 4pt 描边，18 段
  #expect(CompactLayout.gaugeDiameter == 40)
  #expect(CompactLayout.segmentCount == 18)
  #expect(
    CompactLayout.gaugeRingDiameter + CompactLayout.gaugeLineWidth <= CompactLayout.gaugeDiameter)
  #expect(
    CompactLayout.headRowHeight + CompactLayout.stationRowHeight
      <= CompactLayout.officialRowHeight)

  // 圆心用的是整数百分比，不会因为小数位撑宽
  #expect(UsageFormat.compactPercent(42.4) == "42%")
  #expect(UsageFormat.compactPercent(99.5) == "100%")

  let now = Date(timeIntervalSince1970: 2_000_000_000)
  let iso = ISO8601DateFormatter()
  iso.formatOptions = [.withInternetDateTime]

  func cell(_ utilization: Double?, after seconds: TimeInterval?, name: String) -> OfficialBrandCell
  {
    let provider = ProviderDescriptor(
      id: "p", name: name, app: .codex, kind: .officialSubscription, isCurrent: true)
    let reset = seconds.map { iso.string(from: now.addingTimeInterval($0)) }
    let windows = utilization.map {
      [
        UsageWindow(name: "five_hour", utilization: $0, resetsAt: reset),
        UsageWindow(name: "seven_day", utilization: $0, resetsAt: reset),
      ]
    }
    return OfficialBrandCell(
      usage: ProviderUsage(provider: provider, status: .ok, windows: windows ?? []),
      staleError: nil,
      now: now
    )
  }

  var sizes: Set<String> = []
  var cases: [(Double?, TimeInterval?, String)] = []
  cases.append((nil, nil, "P"))  // 缺失窗口：显示 — 但仍保留空槽
  cases.append((0, 30, "Codex Primary"))  // 1分内
  cases.append((7, 15_120, "Claude Official"))  // 4 时 12 分
  cases.append((42.4, nil, "很长很长的 provider 名称占位"))  // 时间未知
  cases.append((99.5, 461_520, "Codex Secondary"))  // 5 天 8 时 12 分
  cases.append((140, -60, "X"))  // 等待刷新，且百分比被 clamp
  for (utilization, seconds, name) in cases {
    let size = NSHostingView(rootView: cell(utilization, after: seconds, name: name)).fittingSize
    #expect(size.width == CompactLayout.officialCell)
    #expect(size.height <= CompactLayout.officialRowHeight)
    sizes.insert("\(size.width)x\(size.height)")
  }
  #expect(sizes.count == 1, "percent digits or countdown length must not move the cell layout")
}

@MainActor
@Test("Segmented gauge fills a deterministic number of segments at every boundary")
func compactGaugeSegmentBoundaries() {
  let total = CompactLayout.segmentCount
  #expect(total == 18)

  // 边界分配：<=0 空环、0<p<99 至少一段、>=99 满环
  #expect(SegmentedGaugeModel.filledSegmentCount(nil) == 0)
  #expect(SegmentedGaugeModel.filledSegmentCount(-5) == 0)
  #expect(SegmentedGaugeModel.filledSegmentCount(0) == 0)
  #expect(SegmentedGaugeModel.filledSegmentCount(0.1) == 1)
  #expect(SegmentedGaugeModel.filledSegmentCount(2) == 1)
  #expect(SegmentedGaugeModel.filledSegmentCount(5.5) == 1)
  #expect(SegmentedGaugeModel.filledSegmentCount(6) == 2)
  #expect(SegmentedGaugeModel.filledSegmentCount(50) == 9)
  #expect(SegmentedGaugeModel.filledSegmentCount(98.9) == 18)
  #expect(SegmentedGaugeModel.filledSegmentCount(99) == total)
  #expect(SegmentedGaugeModel.filledSegmentCount(100) == total)
  #expect(SegmentedGaugeModel.filledSegmentCount(140) == total)

  // 单调不减，且永远落在 0...18
  var previous = 0
  for step in 0...200 {
    let count = SegmentedGaugeModel.filledSegmentCount(Double(step) / 2)
    #expect(count >= previous, "percent \(Double(step) / 2) went backwards")
    #expect(count >= 0 && count <= total)
    previous = count
  }

  // 中心是精确整数百分比，缺失窗口保留 nil 让 UI 画 "—"
  #expect(SegmentedGaugeModel.clampedPercent(nil) == nil)
  #expect(SegmentedGaugeModel.clampedPercent(42.4) == 42)
  #expect(SegmentedGaugeModel.clampedPercent(99.5) == 100)
  #expect(SegmentedGaugeModel.clampedPercent(140) == 100)
  #expect(SegmentedGaugeModel.clampedPercent(-5) == 0)

  // 每段之间必须留真实间隙，不能连成一条线
  #expect(CompactLayout.segmentDashFraction > 0)
  for index in 0..<total {
    let start = SegmentedGaugeModel.segmentStart(index)
    #expect(start + CompactLayout.segmentDashFraction < SegmentedGaugeModel.segmentStart(index + 1))
  }
  #expect(SegmentedGaugeModel.segmentStart(0) == 0)
  #expect(
    SegmentedGaugeModel.segmentStart(total) + CompactLayout.segmentDashFraction
      > 1)
}

@MainActor
@Test("Frosted material is an opt-out preference that also yields to reduced transparency")
func summaryFrostedMaterialPreference() {
  #expect(SummaryPreferences.glassEffectKey == "AIUsageMonitor.glassEffectEnabled")
  #expect(SummaryPreferences.glassEffectDefault == true)

  // 未写入过偏好时读到 nil，@AppStorage 用声明的默认值，也就是开启
  let fixture = IsolatedUserDefaults()
  #expect(fixture.defaults.object(forKey: SummaryPreferences.glassEffectKey) == nil)
  fixture.defaults.set(false, forKey: SummaryPreferences.glassEffectKey)
  #expect(fixture.defaults.bool(forKey: SummaryPreferences.glassEffectKey) == false)

  // 关掉开关或系统减弱透明度，一律退回不透明
  #expect(
    SummaryPreferences.usesFrostedMaterial(preferenceEnabled: true, reduceTransparency: false))
  #expect(
    !SummaryPreferences.usesFrostedMaterial(preferenceEnabled: true, reduceTransparency: true))
  #expect(
    !SummaryPreferences.usesFrostedMaterial(preferenceEnabled: false, reduceTransparency: false))
  #expect(
    !SummaryPreferences.usesFrostedMaterial(preferenceEnabled: false, reduceTransparency: true))

  // 磨砂层只能是静态系统 Material：原生 glassEffect 会在 MenuBarExtra 上持续合成，
  // 关闭 popover 后仍吃 9–25% CPU，因此生产源码里一处都不允许出现。
  let source = try? String(
    contentsOf: repositoryRoot().appendingPathComponent(
      "Sources/UsageMonitorApp/UI/SummaryView.swift"), encoding: .utf8)
  #expect(source?.contains("glassEffect(") == false)
  #expect(source?.contains("ultraThinMaterial") == true)
  #expect(source?.contains("#available(macOS 26") == false)
}

/// 概览高度反馈环用的固定数据：officialCount 个官方订阅 + dailyCount 个 Sub2API。
@MainActor
private func summaryFixture(officialCount: Int, dailyCount: Int) -> UsageSnapshot {
  let base = Date()
  let iso = ISO8601DateFormatter()
  iso.formatOptions = [.withInternetDateTime]
  let reset = iso.string(from: base.addingTimeInterval(461_550))

  var providers: [ProviderUsage] = []
  for index in 0..<officialCount {
    // 第一行固定是 Codex 当前项 + Claude Official
    let app: AppKind = index == 1 ? .claude : .codex
    let name: String
    if index == 0 {
      name = "Codex Primary"
    } else if index == 1 {
      name = "Claude Official"
    } else {
      name = "Codex Secondary \(index)"
    }
    providers.append(
      ProviderUsage(
        provider: ProviderDescriptor(
          id: "official-\(index)", name: name, app: app,
          kind: .officialSubscription, isCurrent: index == 0),
        status: .ok,
        windows: [
          UsageWindow(name: "five_hour", utilization: 42, resetsAt: reset),
          UsageWindow(name: "seven_day", utilization: 8, resetsAt: reset),
        ]))
  }
  for index in 0..<dailyCount {
    providers.append(
      ProviderUsage(
        provider: ProviderDescriptor(
          id: "relay-\(index)", name: "Sub2API \(index)", app: .codex,
          kind: .sub2api, isCurrent: false),
        status: .ok,
        sub2api: sub2APIDetails(
          subscription: SubscriptionLimits(
            dailyUsageUSD: 3.42, dailyLimitUSD: 10,
            weeklyUsageUSD: nil, weeklyLimitUSD: nil,
            monthlyUsageUSD: nil, monthlyLimitUSD: nil,
            weeklyWindowStart: nil, expiresAt: nil))))
  }
  return UsageSnapshot(generatedAt: base, providers: providers)
}

@MainActor
private func summaryFixtureStore(
  _ snapshot: UsageSnapshot, in directory: TemporaryDirectory, defaults: UserDefaults
) throws -> UsageStore {
  defaults.set([], forKey: disabledProviderIDsKey)
  let cacheURL = directory.url.appendingPathComponent("snapshot-\(UUID().uuidString).json")
  try SnapshotCache(fileURL: cacheURL).save(snapshot)
  let store = UsageStore(
    monitor: monitorAtMissingTemporaryDatabase(in: directory),
    cache: SnapshotCache(fileURL: cacheURL),
    userDefaults: defaults
  )
  store.start()
  return store
}

@MainActor
@Test("Overview window height is content-fit for three official rows plus Sub2API")
func summaryOverviewDefaultHeight() throws {
  let directory = try TemporaryDirectory()
  let fixture = IsolatedUserDefaults()
  fixture.defaults.set(SummaryMode.overview.rawValue, forKey: "AIUsageMonitor.summaryMode")
  let store = try summaryFixtureStore(
    summaryFixture(officialCount: 3, dailyCount: 2), in: directory, defaults: fixture.defaults)
  #expect(store.displayedProviders.count == 5)

  let content = NSHostingView(rootView: CompactSummaryView(store: store)).fittingSize
  let chrome = SummaryWindowLayout.chromeHeight(hasSourceWarning: false)
  let preferred = SummaryWindowLayout.preferredHeight(
    mode: .overview, officialCount: 3, dailyCount: 2, hasSourceWarning: false)

  // 贴着实测内容定尺：窗口 = 装饰 + 自然内容，没有任何额外空白
  #expect(content.height == 296, "compact content measured \(content.height)")
  #expect(preferred == chrome + content.height)
  #expect(preferred == 376)
  #expect(chrome == 80)
  #expect(SummaryWindowLayout.width == 420)

  // MenuBarExtra(.window) 只认明确高度：系统提议再大或再小都不能改写根视图高度。
  // 仅有 idealHeight/maxHeight 时这两次会分别塌成 620 与提议值，正是真实弹窗只有 317pt 的原因。
  // 离屏 host 的绝对像素值带固定噪声，不能代表 live CGWindow，所以这里只断言"不随提议变化"。
  let launchAtLoginService = FakeLaunchAtLoginService(status: .notRegistered)
  let launchAtLogin = LaunchAtLoginModel(service: launchAtLoginService)
  let controller = NSHostingController(
    rootView: SummaryView(store: store, launchAtLogin: launchAtLogin)
      .defaultAppStorage(fixture.defaults))
  let small = controller.sizeThatFits(in: NSSize(width: 420, height: 200)).height
  let large = controller.sizeThatFits(in: NSSize(width: 420, height: 900)).height
  #expect(small == large, "root height follows the proposal: \(small) vs \(large)")
  #expect(controller.sizeThatFits(in: NSSize(width: 420, height: 900)).width == 420)
  #expect(launchAtLoginService.statusReadCount == 1)
  #expect(launchAtLoginService.registerCallCount == 0)
  #expect(launchAtLoginService.unregisterCallCount == 0)
}

@MainActor
@Test("Overview height estimate never falls short of the real compact content")
func summaryOverviewHeightEstimateCoversContent() throws {
  let directory = try TemporaryDirectory()
  for (officialCount, dailyCount) in [(1, 0), (3, 2), (3, 3), (5, 0), (6, 3), (8, 4)] {
    let fixture = IsolatedUserDefaults()
    let store = try summaryFixtureStore(
      summaryFixture(officialCount: officialCount, dailyCount: dailyCount),
      in: directory, defaults: fixture.defaults)
    let measured = NSHostingView(rootView: CompactSummaryView(store: store)).fittingSize.height
    let estimate = SummaryWindowLayout.overviewContentHeight(
      officialCount: officialCount, dailyCount: dailyCount)
    #expect(
      estimate >= measured,
      "estimate \(estimate) < measured \(measured) for \(officialCount)/\(dailyCount)")
  }
}

@MainActor
@Test("Preferred window height grows with rows, clamps at 620, and content-fits the all mode")
func summaryWindowLayoutBounds() {
  func overview(_ officialCount: Int, _ dailyCount: Int, warning: Bool = false) -> CGFloat {
    SummaryWindowLayout.preferredHeight(
      mode: .overview, officialCount: officialCount, dailyCount: dailyCount,
      hasSourceWarning: warning)
  }

  // 每两个官方订阅一行
  #expect(SummaryWindowLayout.officialRows(0) == 0)
  #expect(SummaryWindowLayout.officialRows(1) == 1)
  #expect(SummaryWindowLayout.officialRows(2) == 1)
  #expect(SummaryWindowLayout.officialRows(3) == 2)
  #expect(SummaryWindowLayout.officialRows(4) == 2)

  // content-fit：没有任何最小高度兜底，窗口一路贴着自然内容走
  #expect(overview(3, 2) == 376)
  #expect(overview(3, 3) == 412)
  // 内容少就更矮，不被抬到某个下限
  #expect(overview(1, 0) == 192)
  #expect(overview(1, 0) < overview(3, 0))
  #expect(overview(3, 0) < overview(3, 2))

  // 随官方网格行数与 Sub2API 行数单调增长
  var previousByOfficial = overview(1, 2)
  for officialCount in 2...12 {
    let height = overview(officialCount, 2)
    #expect(height >= previousByOfficial, "official \(officialCount) shrank the window")
    previousByOfficial = height
  }
  var previousByDaily = overview(3, 0)
  for dailyCount in 1...12 {
    let height = overview(3, dailyCount)
    #expect(height >= previousByDaily, "daily \(dailyCount) shrank the window")
    previousByDaily = height
  }
  // 中段确实在长高，而不是一路顶着下限
  #expect(overview(9, 4) > overview(3, 2))

  // 只要没顶到 620 上限，窗口高度就精确等于装饰 + 内容，没有富余空白；
  // 顶到上限之后只会更矮（差额交给内容 ScrollView 滚动），绝不会多出空白。
  for (officialCount, dailyCount) in [(1, 0), (3, 0), (3, 2), (3, 3), (5, 0), (6, 3), (8, 4)] {
    let height = overview(officialCount, dailyCount)
    let content = SummaryWindowLayout.overviewContentHeight(
      officialCount: officialCount, dailyCount: dailyCount)
    let blank = height - SummaryWindowLayout.chromeHeight(hasSourceWarning: false) - content
    if height < SummaryWindowLayout.maximumHeight {
      #expect(blank == 0, "\(officialCount)/\(dailyCount) blank \(blank)")
    } else {
      #expect(blank <= 0, "\(officialCount)/\(dailyCount) blank \(blank)")
    }
  }

  // 超量时 clamp 到 620，并由内容 ScrollView 接管滚动
  #expect(overview(20, 10) == SummaryWindowLayout.maximumHeight)
  #expect(overview(20, 10) == 620)
  let huge = SummaryWindowLayout.overviewContentHeight(officialCount: 20, dailyCount: 10)
  let cap = SummaryWindowLayout.maximumContentHeight(hasSourceWarning: false)
  #expect(huge > cap, "content must overflow the cap so the ScrollView actually scrolls")
  #expect(cap == 620 - SummaryWindowLayout.chromeHeight(hasSourceWarning: false))
  #expect(cap == 540, "content cap must track the 620 clamp minus chrome")

  // 来源警告占掉一条，可用内容高度相应减少，窗口上限不变
  #expect(
    SummaryWindowLayout.maximumContentHeight(hasSourceWarning: true)
      < SummaryWindowLayout.maximumContentHeight(hasSourceWarning: false))
  #expect(overview(20, 10, warning: true) == SummaryWindowLayout.maximumHeight)

  // "全部"模式同样 content-fit：窗口 = 装饰 + 实际轨道内容，超量才 clamp
  func allMode(_ content: CGFloat) -> CGFloat {
    SummaryWindowLayout.preferredHeight(
      mode: .all, officialCount: 3, dailyCount: 2, hasSourceWarning: false,
      allContentHeight: content)
  }
  #expect(allMode(490) == 570)
  #expect(allMode(0) == SummaryWindowLayout.chromeHeight(hasSourceWarning: false))
  #expect(allMode(2000) == SummaryWindowLayout.maximumHeight)
  #expect(allMode(490) <= SummaryWindowLayout.maximumHeight)

  // 空状态按自身自然高度，不撑成大窗口
  #expect(
    overview(0, 0)
      == SummaryWindowLayout.chromeHeight(hasSourceWarning: false)
      + SummaryWindowLayout.emptyStateHeight)
  #expect(overview(0, 0) == 204)
  #expect(overview(0, 0) < overview(3, 2))
}

/// 字段最全的一个 provider：多窗口 + plan + balance + 日/周/月订阅额度 + 额外用量 + 积分。
/// 用来证明"全部"模式的布局路径没有把任何一类指标吞掉。
@MainActor
private func richUsageFixture(now: Date) -> ProviderUsage {
  let iso = ISO8601DateFormatter()
  iso.formatOptions = [.withInternetDateTime]
  let reset = iso.string(from: now.addingTimeInterval(9_000))
  return ProviderUsage(
    provider: ProviderDescriptor(
      id: "rich", name: "Rich Provider", app: .claude,
      kind: .officialSubscription, isCurrent: true),
    status: .ok,
    planName: "Max 20x",
    windows: [
      UsageWindow(name: "five_hour", utilization: 42, resetsAt: reset),
      UsageWindow(name: "seven_day", utilization: 8, resetsAt: reset),
      UsageWindow(name: "seven_day_opus", utilization: 71, resetsAt: reset),
      UsageWindow(name: "30_day", utilization: 95, resetsAt: nil),
    ],
    balance: Balance(total: 100, used: 40, remaining: 60, unit: "USD"),
    extraUsage: ExtraUsage(
      isEnabled: true, monthlyLimit: 50, usedCredits: 12.5, utilization: 25, currency: "USD"),
    official: OfficialDetails(
      planType: "max_20x", allowed: true, limitReached: false,
      creditBalance: "$8.00", hasCredits: true, unlimitedCredits: false,
      resetCreditsAvailable: nil),
    sub2api: sub2APIDetails(
      subscription: SubscriptionLimits(
        dailyUsageUSD: 3.42, dailyLimitUSD: 10,
        weeklyUsageUSD: 21.4, weeklyLimitUSD: 60,
        monthlyUsageUSD: 88.1, monthlyLimitUSD: 200,
        weeklyWindowStart: nil, expiresAt: nil)))
}

@MainActor
@Test("All-mode rails keep every displayable field: windows, plan, balance, limits, extra, credits")
func railMetricRowsPreserveEveryField() throws {
  let chinese = AppStrings(language: .chinese)
  let english = AppStrings(language: .english)
  let now = Date(timeIntervalSince1970: 2_000_000_000)
  let usage = richUsageFixture(now: now)
  let rows = RailMetricModel.rows(for: usage, now: now, strings: chinese)

  // 四个窗口 + 余额 + 今日/本周/本月 + 额外用量 + 积分 = 10 条，一条都不能少
  #expect(rows.count == 10, "rail rows: \(rows.map(\.id))")
  let ids = rows.map(\.id)
  #expect(ids.prefix(4).allSatisfy { $0.hasPrefix("window-") })
  #expect(ids.contains("balance"))
  #expect(ids.contains("sub2api-daily"))
  #expect(ids.contains("sub2api-weekly"))
  #expect(ids.contains("sub2api-monthly"))
  #expect(ids.contains("extra"))
  #expect(ids.contains("credits"))

  // 每个窗口都保留自己的重置文案与完整窗口名（短码只出现在 26pt 列里）
  #expect(rows[0].code == "5H" && rows[0].help.contains("5 小时"))
  #expect(rows[1].code == "7D" && rows[1].help.contains("7 天"))
  #expect(rows[2].code == "7D·O" && rows[2].help.contains("Opus"))
  #expect(rows[3].code == "30D" && rows[3].caption == "重置时间未知")
  #expect(rows[0].caption.hasSuffix("后重置"))
  #expect(rows[0].percentText == "42%")
  #expect(rows[1].percentText == "8.0%")

  // 金额类指标保留 used / limit 原文
  // 余额条：caption 是剩余 / 总额，右侧百分比与 segments 同源，都是已用比例
  let balanceRow = try #require(rows.first { $0.id == "balance" })
  #expect(balanceRow.caption == "$60.00 / $100.00")
  #expect(balanceRow.fraction == UsageFormat.balanceFraction(try #require(usage.balance)))
  #expect(balanceRow.fraction == 0.4)
  #expect(balanceRow.percentText == "40%")
  #expect(balanceRow.help == "余额（剩余 / 总额）：$60.00 / $100.00，已用 40%")
  #expect(RailMetricModel.filledSegments(balanceRow.fraction, of: 10) == 4)

  // 没有分母就没有百分比：积分继续显示 —
  let creditsRow = try #require(rows.first { $0.id == "credits" })
  #expect(creditsRow.fraction == nil)
  #expect(creditsRow.percentText == nil)

  // 只有剩余额度、没有总额时同样退回 —，不编造分母
  let partial = ProviderUsage(
    provider: usage.provider, status: .ok,
    balance: Balance(total: nil, used: nil, remaining: 60, unit: "USD"))
  let partialRow = try #require(
    RailMetricModel.rows(for: partial, now: now, strings: chinese).first { $0.id == "balance" })
  #expect(partialRow.caption == "$60.00")
  #expect(partialRow.percentText == nil)
  #expect(partialRow.help == "余额（剩余 / 总额）：$60.00")
  #expect(rows.first { $0.id == "sub2api-daily" }?.caption == "$3.42 / $10.00")
  #expect(rows.first { $0.id == "sub2api-weekly" }?.caption == "$21.40 / $60.00")
  #expect(rows.first { $0.id == "sub2api-monthly" }?.caption == "$88.10 / $200.00")
  #expect(rows.first { $0.id == "extra" }?.caption == "$12.50 / $50.00")
  #expect(rows.first { $0.id == "credits" }?.caption == "$8.00")

  let englishRows = RailMetricModel.rows(for: usage, now: now, strings: english)
  let expectedCodes = [
    "balance": "BAL", "sub2api-daily": "DAY", "sub2api-weekly": "WK",
    "sub2api-monthly": "MO", "extra": "XTRA", "credits": "CRED",
  ]
  for localizedRows in [rows, englishRows] {
    #expect(localizedRows[0].code == "5H")
    #expect(localizedRows[1].code == "7D")
    #expect(localizedRows[3].code == "30D")
    for (id, code) in expectedCodes {
      #expect(localizedRows.first { $0.id == id }?.code == code, "Unexpected code for \(id)")
    }
  }
  #expect(
    englishRows.first { $0.id == "balance" }?.help
      == "Balance (remaining / total): $60.00 / $100.00, 40% used")
  #expect(englishRows.first { $0.id == "sub2api-daily" }?.help == "Today: $3.42 / $10.00")
  #expect(englishRows.first { $0.id == "sub2api-weekly" }?.help == "This week: $21.40 / $60.00")
  #expect(
    englishRows.first { $0.id == "sub2api-monthly" }?.help == "This month: $88.10 / $200.00")
  #expect(englishRows.first { $0.id == "extra" }?.help == "Extra usage: $12.50 / $50.00")
  #expect(englishRows.first { $0.id == "credits" }?.help == "Credits: $8.00")

  let codeFont = NSFont.monospacedSystemFont(ofSize: 8, weight: .heavy)
  for code in Set(rows.map(\.code) + englishRows.map(\.code)) {
    let width = (code as NSString).size(withAttributes: [.font: codeFont]).width
    #expect(
      width <= RailLayout.codeWidth, "Rail code exceeds 26pt without scaling: \(code), \(width)pt")
  }
  let source = try String(
    contentsOf: repositoryRoot().appendingPathComponent(
      "Sources/UsageMonitorApp/UI/UsageRow.swift"),
    encoding: .utf8)
  let codeStart = try #require(source.range(of: "Text(row.code)"))
  let codeEnd = try #require(
    source.range(
      of: ".frame(width: RailLayout.codeWidth", range: codeStart.lowerBound..<source.endIndex))
  #expect(!source[codeStart.lowerBound..<codeEnd.upperBound].contains("minimumScaleFactor"))

  // plan 优先用 official.planType，仍然可见
  #expect(RailMetricModel.planText(for: usage) == "max_20x")

  // 阈值语义沿用旧规则：<70 品牌色、<90 橙、其余红
  #expect(rows[1].tint == ProviderTheme.color(for: .claude))
  #expect(rows[2].tint == Color.orange)
  #expect(rows[3].tint == Color.red)

  // 错误状态不画指标轨，但仍会追加一条固定高度提示
  let failed = ProviderUsage(
    provider: usage.provider, status: .error,
    error: UsageError(code: "boom", message: "失败", transient: false))
  #expect(RailMetricModel.rows(for: failed, now: now).isEmpty)
  #expect(RailMetricModel.metrics(for: failed, staleError: nil).hasAlert)
  #expect(
    RailMetricModel.metrics(for: failed, staleError: nil).height
      == RailLayout.providerMinHeight + RailLayout.alertHeight)

  // 离散分段：空数据留全部空槽，任意正值至少点亮一格，满值点满
  #expect(RailMetricModel.filledSegments(nil, of: 10) == 0)
  #expect(RailMetricModel.filledSegments(0, of: 10) == 0)
  #expect(RailMetricModel.filledSegments(0.001, of: 10) == 1)
  #expect(RailMetricModel.filledSegments(0.42, of: 10) == 5)
  #expect(RailMetricModel.filledSegments(1, of: 10) == 10)
  #expect(RailMetricModel.filledSegments(9, of: 10) == 10)
}

@MainActor
@Test("All mode splits Codex and Claude rails and content-fits the rendered height")
func summaryAllModeStructureAndHeight() throws {
  let directory = try TemporaryDirectory()
  let fixture = IsolatedUserDefaults()
  fixture.defaults.set(SummaryMode.all.rawValue, forKey: "AIUsageMonitor.summaryMode")
  let store = try summaryFixtureStore(
    summaryFixture(officialCount: 3, dailyCount: 2), in: directory, defaults: fixture.defaults)
  let providers = store.displayedProviders

  // Claude Official 只能出现在 Claude 组；Sub2API 留在 Codex 组并排在官方订阅之后
  let codex = SummaryWindowLayout.codexRail(providers)
  let claude = SummaryWindowLayout.claudeRail(providers)
  #expect(codex.map(\.provider.id) == ["official-0", "official-2", "relay-0", "relay-1"])
  #expect(claude.map(\.provider.id) == ["official-1"])
  #expect(!codex.contains { $0.provider.app == .claude })
  #expect(codex.filter { $0.provider.kind == .sub2api }.count == 2)
  #expect(codex.count + claude.count == providers.count)

  // 每行的形状：官方 2 条指标轨 99pt，Sub2API 无额外指标 62pt
  let codexMetrics = codex.map { RailMetricModel.metrics(for: $0, staleError: nil) }
  let claudeMetrics = claude.map { RailMetricModel.metrics(for: $0, staleError: nil) }
  #expect(codexMetrics.map(\.height) == [99, 99, 62, 62])
  #expect(claudeMetrics.map(\.height) == [99])

  let content = SummaryWindowLayout.allContentHeight(codex: codexMetrics, claude: claudeMetrics)
  #expect(content == 490, "all content \(content)")
  let preferred = SummaryWindowLayout.preferredHeight(
    mode: .all, officialCount: 3, dailyCount: 2, hasSourceWarning: false,
    allContentHeight: content)
  #expect(preferred == 570)
  #expect(preferred <= SummaryWindowLayout.maximumHeight)

  // 估算必须覆盖真实渲染高度，绝不能靠裁切达标
  let now = Date(timeIntervalSince1970: 2_000_000_000)
  let measured = NSHostingView(
    rootView: VStack(alignment: .leading, spacing: 0) {
      CompactSectionHeader(
        title: "CODEX BRAND RAILS", trailing: "OFFICIAL + RELAY", app: .codex,
        height: RailLayout.sectionHeaderHeight)
      ForEach(codex, id: \.provider.id) { UsageRow(usage: $0, staleError: nil, now: now) }
      SummarySurface.raised.frame(height: RailLayout.groupGap)
      CompactSectionHeader(
        title: "CLAUDE BRAND RAILS", trailing: "CC SWITCH", app: .claude,
        height: RailLayout.sectionHeaderHeight)
      ForEach(claude, id: \.provider.id) { UsageRow(usage: $0, staleError: nil, now: now) }
    }
  ).fittingSize.height
  #expect(content >= measured, "estimate \(content) < measured \(measured)")

  // 指标越多行越高，不靠隐藏字段压高度
  let rich = RailMetricModel.metrics(for: richUsageFixture(now: Date()), staleError: nil)
  #expect(rich.metricRows == 10)
  #expect(rich.height == RailLayout.providerHeight(metricRows: 10, hasAlert: false))
  #expect(rich.height > RailLayout.providerMinHeight)
  let expected: CGFloat =
    RailLayout.bodyTopPadding + RailLayout.headHeight + RailLayout.headBottomSpacing
    + 10 * RailLayout.windowHeight + RailLayout.bodyBottomPadding
  #expect(rich.height == expected)
  #expect(expected == 323)
}

@MainActor
@Test("Each summary mode owns exactly one shared minute clock")
func summaryTimelineSources() throws {
  func occurrences(_ relativePath: String) throws -> Int {
    let url = repositoryRoot().appendingPathComponent(relativePath)
    let source = try String(contentsOf: url, encoding: .utf8)
    return source.components(separatedBy: "TimelineView(.periodic").count - 1
  }

  // "全部"模式的分钟时钟只在 SummaryView 建立一次，UsageRow 只接受传下来的 now
  #expect(try occurrences("Sources/UsageMonitorApp/UI/UsageRow.swift") == 0)
  // 概览一个分钟钟 + 全部一个分钟钟 + footer 一个 30 秒钟
  #expect(try occurrences("Sources/UsageMonitorApp/UI/CompactSummaryView.swift") == 1)
  #expect(try occurrences("Sources/UsageMonitorApp/UI/SummaryView.swift") == 2)
  // 菜单栏标签仍然没有任何时间源
  #expect(try occurrences("Sources/UsageMonitorApp/UI/MenuBarLabel.swift") == 0)

  // 同一个 now 传给不同 provider，重置文案完全一致，不会各自漂移
  let now = Date(timeIntervalSince1970: 2_000_000_000)
  let rows = RailMetricModel.rows(for: richUsageFixture(now: now), now: now)
  let resets = Set(rows.prefix(3).map(\.caption))
  #expect(resets.count == 1, "shared clock must yield one countdown text: \(resets)")
}

// MARK: - 菜单栏收敛修订稿：低压绿 + 隔离层 + 形状语义

/// 离屏光栅 + 极坐标采样。angle 以 12 点为 0°、顺时针为正，radius 单位为 pt。
@MainActor
private struct MenuBarRaster {
  let pixels: [UInt8]
  let width: Int
  let height: Int
  let scale: CGFloat

  /// 一律按菜单栏真实画布 24x22pt 渲染，隔离层外扩的 0.35pt 才不会被裁掉。
  static func render(
    _ ring: MenuBarUsageRing, scheme: ColorScheme, scale: CGFloat = 16
  ) throws -> MenuBarRaster {
    let content = ZStack { ring }
      .frame(width: MenuBarLabel.totalWidth, height: MenuBarLabel.totalHeight)
      .environment(\.colorScheme, scheme)
    let renderer = ImageRenderer(content: content)
    renderer.scale = scale
    let image = try #require(renderer.cgImage)

    var pixels = [UInt8](repeating: 0, count: image.width * image.height * 4)
    let context = try #require(
      CGContext(
        data: &pixels, width: image.width, height: image.height, bitsPerComponent: 8,
        bytesPerRow: image.width * 4, space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
    context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    return MenuBarRaster(
      pixels: pixels, width: image.width, height: image.height, scale: scale)
  }

  struct Sample {
    let red: Double
    let green: Double
    let blue: Double
    let alpha: Double

    /// 纯红 tint 的判定：足够不透明且红通道压倒性领先，底槽的中性灰绝不会命中。
    var isTint: Bool { alpha > 0.5 && red > 0.55 && green < 0.35 && blue < 0.35 }
    var isPainted: Bool { alpha > 0.1 }
  }

  func sample(angle: Double, radius: Double) -> Sample {
    let radians = angle * .pi / 180
    let x = Double(MenuBarLabel.totalWidth) / 2 + radius * sin(radians)
    let y = Double(MenuBarLabel.totalHeight) / 2 - radius * cos(radians)
    let column = Int((x * Double(scale)).rounded(.down))
    let row = Int((y * Double(scale)).rounded(.down))
    guard column >= 0, column < width, row >= 0, row < height else {
      return Sample(red: 0, green: 0, blue: 0, alpha: 0)
    }
    let offset = (row * width + column) * 4
    let alpha = Double(pixels[offset + 3]) / 255
    guard alpha > 0 else { return Sample(red: 0, green: 0, blue: 0, alpha: 0) }
    // 缓冲区是 premultipliedLast，先还原成直通色再比较
    return Sample(
      red: Double(pixels[offset]) / 255 / alpha,
      green: Double(pixels[offset + 1]) / 255 / alpha,
      blue: Double(pixels[offset + 2]) / 255 / alpha,
      alpha: alpha)
  }

  /// 沿某个角度由外向内扫描，返回最外侧仍被绘制的半径。
  func outerRadius(angle: Double, from start: Double = 11) -> Double {
    var radius = start
    while radius > 0 {
      if sample(angle: angle, radius: radius).isPainted { return radius }
      radius -= 0.02
    }
    return 0
  }
}

@MainActor
private func ringState(
  _ utilization: Double?, status: QueryStatus = .ok, isStale: Bool = false, app: AppKind = .codex
) -> MenuBarProviderState {
  MenuBarProviderState(
    id: "codex-1", name: "Codex Primary", app: app, kind: .officialSubscription,
    ordinal: 1, status: status, utilization: utilization, isStale: isStale)
}

@MainActor
@Test("Menu bar low-usage green is a menu-bar-only, appearance-specific tint")
func menuBarLowUsageGreen() throws {
  func rgb(_ color: Color) throws -> [Int] {
    let resolved = try #require(NSColor(color).usingColorSpace(.sRGB))
    return [resolved.redComponent, resolved.greenComponent, resolved.blueComponent]
      .map { Int(($0 * 255).rounded()) }
  }

  // 深色菜单栏 #2FDCA8 / 浅色菜单栏 #0B8560，来自 focused Canvas 的收敛值
  #expect(try rgb(MenuBarRingPalette.lowUsageGreenDark) == [47, 220, 168])
  #expect(try rgb(MenuBarRingPalette.lowUsageGreenLight) == [11, 133, 96])

  for utilization in [nil, 0, 12, 33, 55, 69.9] as [Double?] {
    #expect(
      MenuBarRingPalette.progressColor(app: .codex, utilization: utilization, colorScheme: .dark)
        == MenuBarRingPalette.lowUsageGreenDark)
    #expect(
      MenuBarRingPalette.progressColor(app: .codex, utilization: utilization, colorScheme: .light)
        == MenuBarRingPalette.lowUsageGreenLight)
    // Claude 低压仍用它自己的品牌珊瑚色，且不随外观改变
    #expect(
      MenuBarRingPalette.progressColor(app: .claude, utilization: utilization, colorScheme: .dark)
        == ProviderTheme.color(for: .claude))
    #expect(
      MenuBarRingPalette.progressColor(app: .claude, utilization: utilization, colorScheme: .light)
        == ProviderTheme.color(for: .claude))
  }

  // 弹窗/列表的 ProviderTheme 一个像素都不许受影响
  #expect(try rgb(ProviderTheme.color(for: .codex)) == [16, 163, 127])
  #expect(try rgb(ProviderTheme.color(for: .claude)) == [217, 119, 87])
}

@MainActor
@Test("Menu bar keeps the 70/90 threshold colors untouched")
func menuBarThresholdColorsUnchanged() {
  for scheme in [ColorScheme.dark, .light] {
    for app in [AppKind.codex, .claude] {
      for utilization in [70.0, 80, 89.9] {
        #expect(
          MenuBarRingPalette.progressColor(
            app: app, utilization: utilization, colorScheme: scheme) == .orange)
      }
      for utilization in [90.0, 100, 137.5] {
        #expect(
          MenuBarRingPalette.progressColor(
            app: app, utilization: utilization, colorScheme: scheme) == .red)
      }
      // 与弹窗共用同一套阈值语义
      #expect(
        MenuBarRingPalette.progressColor(app: app, utilization: 85, colorScheme: scheme)
          == ProviderTheme.metricColor(for: app, percent: 85))
    }
  }
  #expect(MenuBarRingPalette.lowUsageThreshold == 70)
}

@MainActor
@Test("Neutral isolation under-stroke is 3.2pt at 0.60 and follows the menu bar appearance")
func menuBarIsolationUnderStroke() throws {
  #expect(MenuBarUsageRing.isolationInset == 0.35)
  #expect(MenuBarUsageRing.isolationOpacity == 0.6)
  #expect(MenuBarUsageRing.isolationLineWidth() == 3.2)
  #expect(MenuBarUsageRing.isolationLineWidth() == MenuBarLabel.ringLineWidth + 2 * 0.35)
  // 隔离层只往描边两侧各扩 0.35pt，环外径 20 -> 20.7，仍远小于 24pt 的 item 宽度
  #expect(
    MenuBarLabel.ringDiameter + 2 * MenuBarUsageRing.isolationInset < MenuBarLabel.totalWidth)

  #expect(MenuBarUsageRing.isolationColor(for: .dark) == .black)
  #expect(MenuBarUsageRing.isolationColor(for: .light) == .white)

  func outerEdge(isolation: Color?, scheme: ColorScheme) throws -> Double {
    let raster = try MenuBarRaster.render(
      MenuBarUsageRing(
        fraction: 0, tint: .clear, progress: .none, isolation: isolation),
      scheme: scheme)
    return (raster.outerRadius(angle: 0) + raster.outerRadius(angle: 180)) / 2
  }

  let bare = try outerEdge(isolation: nil, scheme: .dark)
  let padded = try outerEdge(isolation: .black, scheme: .dark)
  #expect(abs(bare - MenuBarLabel.ringDiameter / 2) < 0.1, "bare ring outer edge \(bare)")
  #expect(
    abs(padded - bare - MenuBarUsageRing.isolationInset) < 0.1,
    "isolation must widen the ring by exactly 0.35pt (\(bare) -> \(padded))")

  // 深色外观垫黑、浅色外观垫白：取环外那圈只有隔离层的像素
  let haloRadius = Double(MenuBarLabel.ringDiameter) / 2 + 0.2
  let dark = try MenuBarRaster.render(
    MenuBarUsageRing(fraction: 0, tint: .clear, progress: .none, isolation: .black), scheme: .dark)
  let light = try MenuBarRaster.render(
    MenuBarUsageRing(fraction: 0, tint: .clear, progress: .none, isolation: .white), scheme: .light)
  let darkHalo = dark.sample(angle: 180, radius: haloRadius)
  let lightHalo = light.sample(angle: 180, radius: haloRadius)
  #expect(darkHalo.isPainted && darkHalo.red < 0.2 && darkHalo.green < 0.2)
  #expect(lightHalo.isPainted && lightHalo.red > 0.8 && lightHalo.green > 0.8)
  #expect(abs(darkHalo.alpha - MenuBarUsageRing.isolationOpacity) < 0.05)
}

@MainActor
@Test("Zero percent draws a start tick at twelve o'clock and nothing else")
func menuBarZeroPercentStartTick() throws {
  #expect(MenuBarUsageRing.startTickWidth == 1.3)
  let raster = try MenuBarRaster.render(
    MenuBarUsageRing(
      fraction: 0, tint: Color(red: 1, green: 0, blue: 0), progress: .startTick,
      isolation: .black),
    scheme: .dark)

  let centerline = (Double(MenuBarLabel.ringDiameter) - Double(MenuBarLabel.ringLineWidth)) / 2
  #expect(raster.sample(angle: 0, radius: centerline).isTint, "12 点必须有起点刻度")
  // 刻度跨满描边厚度，但不越过隔离层外沿
  #expect(raster.sample(angle: 0, radius: centerline + 1).isTint)
  #expect(raster.sample(angle: 0, radius: centerline - 1).isTint)
  for angle in [10.0, 45, 90, 180, 270, 350] {
    #expect(
      !raster.sample(angle: angle, radius: centerline).isTint,
      "0% 不得在 \(angle)° 出现进度色")
  }
}

@MainActor
@Test("Full ring is a clean closed stroke with no top cap or bulge")
func menuBarFullRingHasNoCap() throws {
  let raster = try MenuBarRaster.render(
    MenuBarUsageRing(
      fraction: 1, tint: Color(red: 1, green: 0, blue: 0), isolation: .black),
    scheme: .dark)

  let centerline = (Double(MenuBarLabel.ringDiameter) - Double(MenuBarLabel.ringLineWidth)) / 2
  var edges: [Double] = []
  for angle in stride(from: 0.0, to: 360.0, by: 15) {
    #expect(raster.sample(angle: angle, radius: centerline).isTint, "满环在 \(angle)° 断了")
    // 逐角度量进度色的最外沿：任何顶帽/外凸都会让 12 点附近明显更宽
    var radius = 11.0
    while radius > 0, !raster.sample(angle: angle, radius: radius).isTint {
      radius -= 0.02
    }
    edges.append(radius)
  }
  let maximum = try #require(edges.max())
  let minimum = try #require(edges.min())
  #expect(maximum - minimum < 0.15, "满环外沿不均匀，疑似顶帽/尖点：\(minimum)...\(maximum)")
  // 外沿就是 2.5pt 描边本身，不允许比 lineWidth 更粗的第二层
  #expect(abs(maximum - Double(MenuBarLabel.ringDiameter) / 2) < 0.12)
}

@MainActor
@Test("Error ring keeps a notch at twelve o'clock")
func menuBarErrorGapRing() throws {
  #expect(MenuBarUsageRing.errorGapFraction == 0.16)
  let raster = try MenuBarRaster.render(
    MenuBarUsageRing(
      fraction: 1, tint: Color(red: 1, green: 0, blue: 0), progress: .gapRing,
      isolation: .black),
    scheme: .dark)

  let centerline = (Double(MenuBarLabel.ringDiameter) - Double(MenuBarLabel.ringLineWidth)) / 2
  // 缺口占 16% 即 ±28.8°，留出边界余量后断言
  for angle in [0.0, 10, 350] {
    #expect(!raster.sample(angle: angle, radius: centerline).isTint, "\(angle)° 应落在缺口内")
  }
  for angle in [40.0, 90, 180, 270, 320] {
    #expect(raster.sample(angle: angle, radius: centerline).isTint, "\(angle)° 应有环身")
  }
}

@MainActor
@Test("Stale track is dashed and the kept arc is dimmed, no-data is a split double half ring")
func menuBarTrackShapeSemantics() throws {
  #expect(MenuBarRingPlan.staleProgressOpacity == 0.6)
  #expect(MenuBarUsageRing.staleDashFraction == 0.03)
  #expect(MenuBarUsageRing.halvesGapFraction == 0.08)

  let centerline = (Double(MenuBarLabel.ringDiameter) - Double(MenuBarLabel.ringLineWidth)) / 2
  func paintedRatio(_ raster: MenuBarRaster) -> Double {
    var painted = 0
    let samples = 180
    for step in 0..<samples {
      let angle = Double(step) / Double(samples) * 360
      if raster.sample(angle: angle, radius: centerline).isPainted { painted += 1 }
    }
    return Double(painted) / Double(samples)
  }

  // 实线底槽整圈连续
  let solid = try MenuBarRaster.render(
    MenuBarUsageRing(fraction: 0, tint: .clear, progress: .none), scheme: .dark)
  #expect(paintedRatio(solid) > 0.98)

  // 陈旧：3% 实线 + 3% 空隙，整圈大约一半被画到
  let dashed = try MenuBarRaster.render(
    MenuBarUsageRing(fraction: 0, tint: .clear, track: .dashed, progress: .none), scheme: .dark)
  let ratio = paintedRatio(dashed)
  #expect(ratio > 0.3 && ratio < 0.7, "陈旧底槽应是虚线，实测覆盖率 \(ratio)")

  // 无数据：3 点 / 9 点断开的双半环
  let halves = try MenuBarRaster.render(
    MenuBarUsageRing(fraction: 0, tint: .clear, track: .halves, progress: .none), scheme: .dark)
  for angle in [90.0, 270.0] {
    #expect(!halves.sample(angle: angle, radius: centerline).isPainted, "\(angle)° 应是开口")
  }
  for angle in [0.0, 45, 135, 180, 225, 315] {
    #expect(halves.sample(angle: angle, radius: centerline).isPainted, "\(angle)° 应有环身")
  }
}

@MainActor
@Test("Ring plan maps every provider state to its own shape")
func menuBarRingPlanStateMatrix() {
  // 无 provider / 无数据：双半环、无进度、弱化图标、不画隔离层
  for plan in [
    MenuBarRingPlan.make(for: nil), MenuBarRingPlan.make(for: ringState(nil)),
  ] {
    #expect(plan.track == .halves)
    #expect(plan.progress == .none)
    #expect(plan.showsIsolation == false)
    #expect(plan.iconTone == .muted)
  }

  let zero = MenuBarRingPlan.make(for: ringState(0))
  #expect(zero.track == .solid)
  #expect(zero.progress == .startTick)
  #expect(zero.showsIsolation)
  #expect(zero.iconTone == .normal)

  let normal = MenuBarRingPlan.make(for: ringState(33))
  #expect(normal.track == .solid)
  #expect(normal.progress == .arc)
  #expect(abs(normal.fraction - 0.33) < 0.0001)
  #expect(normal.progressOpacity == 1)

  // 100% 与 100%+ 都只是干净的满环，没有额外形状
  for utilization in [100.0, 137.5] {
    let full = MenuBarRingPlan.make(for: ringState(utilization))
    #expect(full.progress == .arc)
    #expect(full.fraction == 1)
    #expect(full.track == .solid)
  }

  let failed = MenuBarRingPlan.make(for: ringState(nil, status: .error))
  #expect(failed.progress == .gapRing)
  #expect(failed.track == .solid)
  #expect(failed.iconTone == .warning)
  #expect(failed.showsIsolation)

  // 陈旧：保留旧百分比，只换底槽形态并压暗
  let stale = MenuBarRingPlan.make(for: ringState(33, isStale: true))
  #expect(stale.track == .dashed)
  #expect(stale.progress == .arc)
  #expect(abs(stale.fraction - 0.33) < 0.0001)
  #expect(stale.progressOpacity == MenuBarRingPlan.staleProgressOpacity)
  #expect(stale.iconTone == .normal)
  #expect(stale.showsIsolation)
  // 陈旧的 0% 仍然是起点刻度，不会退化成空环
  #expect(MenuBarRingPlan.make(for: ringState(0, isStale: true)).progress == .startTick)
}

@MainActor
@Test("Stale flag comes from the store's transient-failure fallback and reaches the cache key")
func menuBarStaleDerivedFromStore() async throws {
  let temporaryDirectory = try TemporaryDirectory()
  let database = try ProviderDatabase(
    directory: temporaryDirectory,
    providers: [
      .init(id: "healthy", name: "Healthy", accountID: "healthy-account"),
      .init(id: "transient", name: "Transient", accountID: "transient-account"),
    ]
  )
  let defaultsFixture = IsolatedUserDefaults()
  defaultsFixture.defaults.set([], forKey: disabledProviderIDsKey)
  let transientError = UsageError(
    code: "network_error", message: "temporary failure", transient: true)
  let http = ScriptedHTTPClient(scripts: [
    "healthy-account": [
      .success(codexResponse(utilization: 44)), .success(codexResponse(utilization: 44)),
    ],
    // 第二轮是可重试失败：必须回落成「旧值 + 陈旧」，而不是错误缺口环
    "transient-account": [
      .success(codexResponse(utilization: 33)), .failure(transientError),
    ],
  ])
  let store = UsageStore(
    monitor: UsageMonitor(
      repository: CCSwitchRepository(databaseURL: database.url),
      http: http,
      claudeCredentialStore: UnexpectedClaudeCredentialStore()
    ),
    cache: SnapshotCache(fileURL: temporaryDirectory.url.appendingPathComponent("stale.json")),
    userDefaults: defaultsFixture.defaults
  )

  await store.refresh(force: true)
  let fresh = try #require(store.menuBarProviders.first { $0.id == "transient" })
  #expect(fresh.isStale == false)
  #expect(fresh.status == .ok)
  #expect(fresh.utilization == 33)

  await store.refresh(force: true)
  let stale = try #require(store.menuBarProviders.first { $0.id == "transient" })
  #expect(stale.isStale, "瞬时失败必须留在陈旧态，而不是错误态")
  #expect(stale.status == .ok)
  #expect(stale.utilization == 33)
  #expect(store.staleError(for: "transient") == transientError)
  // 同轮成功的另一个 provider 不受牵连
  #expect(store.menuBarProviders.first { $0.id == "healthy" }?.isStale == false)

  // 陈旧必须进 renderer key，否则会命中「新鲜」的旧位图
  let freshKey = MenuBarLabelRenderer.key(for: fresh, colorScheme: .dark)
  let staleKey = MenuBarLabelRenderer.key(for: stale, colorScheme: .dark)
  #expect(freshKey != staleKey)
  #expect(staleKey != MenuBarLabelRenderer.key(for: stale, colorScheme: .light))
  // 陈旧展示的是旧值，形状必须换成虚线底槽 + 压暗的弧
  #expect(MenuBarRingPlan.make(for: stale).track == .dashed)
  #expect(MenuBarRingPlan.make(for: fresh).track == .solid)

  // tooltip / 无障碍必须说清楚三种异常
  let chinese = AppStrings(language: .chinese)
  let english = AppStrings(language: .english)
  #expect(MenuBarLabel.description(for: nil, strings: chinese) == "QuotaRosette")
  #expect(MenuBarLabel.description(for: stale, strings: chinese).contains("数据陈旧"))
  #expect(MenuBarLabel.description(for: fresh, strings: chinese) == "\(fresh.name) · 33%")
  #expect(
    MenuBarLabel.description(for: ringState(nil, status: .error), strings: chinese)
      .contains("查询失败"))
  #expect(MenuBarLabel.description(for: ringState(nil), strings: chinese).contains("暂无用量"))
  #expect(MenuBarLabel.description(for: stale, strings: english).contains("Stale data"))
  #expect(
    MenuBarLabel.description(for: ringState(nil, status: .error), strings: english)
      .contains("Query failed"))
}

@MainActor
@Test("Revised states still composite into a real, non-empty 24x22 bitmap")
func menuBarRevisedStatesRenderRealBitmaps() throws {
  let states: [(String, MenuBarProviderState?)] = [
    ("0%", ringState(0)),
    ("33%", ringState(33)),
    ("100%", ringState(100)),
    ("error", ringState(nil, status: .error)),
    ("stale", ringState(33, isStale: true)),
    ("nodata", ringState(nil)),
    ("empty", nil),
  ]

  for scheme in [ColorScheme.dark, .light] {
    for (name, provider) in states {
      let image = MenuBarLabelRenderer.render(provider: provider, colorScheme: scheme)
      #expect(image.size.width == MenuBarLabel.totalWidth)
      #expect(image.size.height == MenuBarLabel.totalHeight)
      #expect(image.isTemplate == false)
      let rep = try #require(image.representations.first as? NSBitmapImageRep)
      #expect(rep.pixelsWide == Int(MenuBarLabel.totalWidth * MenuBarLabelRenderer.renderScale))
      #expect(rep.pixelsHigh == Int(MenuBarLabel.totalHeight * MenuBarLabelRenderer.renderScale))

      var painted = 0
      for y in stride(from: 0, to: rep.pixelsHigh, by: 2) {
        for x in stride(from: 0, to: rep.pixelsWide, by: 2) {
          if let color = rep.colorAt(x: x, y: y), color.alphaComponent > 0.1 { painted += 1 }
        }
      }
      #expect(painted > 200, "\(name)/\(scheme) 合成位图几乎是空的（\(painted)）")
    }
  }
}

@MainActor
@Test("Revised label keeps the ring, brand icon and badge from occluding each other")
func menuBarRevisedLayeringStaysClear() throws {
  let scale = MenuBarLabelRenderer.renderScale
  for category in [
    MenuBarProviderCategory(app: .codex, kind: .officialSubscription),
    MenuBarProviderCategory(app: .codex, kind: .sub2api),
    MenuBarProviderCategory(app: .claude, kind: .officialSubscription),
  ] {
    let provider = MenuBarProviderState(
      id: "p", name: "P", app: category.app, kind: category.kind, ordinal: 2, status: .ok,
      utilization: 33)
    let image = MenuBarLabelRenderer.render(provider: provider, colorScheme: .dark)
    let rep = try #require(image.representations.first as? NSBitmapImageRep)

    // 角标恒定落在右下角那 9pt 圆里，绝不侵入左上象限
    let badgeLeft = Int((MenuBarLabel.totalWidth - 0.5 - MenuBarLabel.badgeMinDiameter) * scale)
    let badgeTop = Int((MenuBarLabel.totalHeight - 1 - MenuBarLabel.badgeMinDiameter) * scale)
    #expect(badgeLeft > 0 && badgeTop > 0)
    var solidOutsideBadge = 0
    for y in 0..<badgeTop {
      for x in badgeLeft..<rep.pixelsWide {
        if let color = rep.colorAt(x: x, y: y), color.alphaComponent > 0.95 {
          solidOutsideBadge += 1
        }
      }
    }
    // 右上角只可能有环身，不该出现角标那种整片实心底衬
    #expect(solidOutsideBadge < (rep.pixelsWide - badgeLeft) * badgeTop / 3)

    // 中心 14pt 图标区域必须真的有品牌像素
    var iconPixels = 0
    let inset = Int((MenuBarLabel.totalWidth - MenuBarLabel.iconSize) / 2 * scale)
    for y in inset..<(rep.pixelsHigh - inset) {
      for x in inset..<(rep.pixelsWide - inset) {
        if let color = rep.colorAt(x: x, y: y), color.alphaComponent > 0.5 { iconPixels += 1 }
      }
    }
    #expect(iconPixels > 100, "\(category) 的中心品牌图没画出来")
  }
}

@MainActor
@Test("Menu bar label stays event-driven with no animation or timer")
func menuBarLabelHasNoContinuousRendering() throws {
  let source = try String(
    contentsOf: repositoryRoot().appendingPathComponent(
      "Sources/UsageMonitorApp/UI/MenuBarLabel.swift"), encoding: .utf8)
  // 注释里会写「没有任何 TimelineView / Timer / 动画」，只检查真实代码行
  let code = source.split(separator: "\n", omittingEmptySubsequences: false)
    .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
    .joined(separator: "\n")
  for banned in ["TimelineView", "Timer", "withAnimation", ".animation(", "repeatForever"] {
    #expect(!code.contains(banned), "菜单栏标签不允许出现 \(banned)")
  }
}

@Test("GUI copy is centralized outside views and known errors never show raw core messages")
func guiCopyIsCentralized() throws {
  let root = repositoryRoot().appendingPathComponent("Sources/UsageMonitorApp")
  let allowedDirectCopy = [
    "Text(\"QuotaRosette\")", "Section(\"Codex\")", "Section(\"Claude\")",
  ]
  let directCopyPatterns = try [
    #"\b(?:Text|Label|Button|Menu|Section|Toggle|Picker|MenuBarExtra)\s*\(\s*(?:verbatim\s*:\s*)?\x22"#,
    #"\.(?:help|accessibilityLabel|accessibilityHint|accessibilityValue|navigationTitle|confirmationDialog)\s*\(\s*\x22"#,
  ].map {
    try NSRegularExpression(pattern: $0)
  }
  let messageAccess = try NSRegularExpression(pattern: #"\?\s*\.\s*message\b|\.\s*message\b"#)

  for example in ["staleError.message", "usage.error?.message", "self.error.message"] {
    let range = NSRange(example.startIndex..., in: example)
    #expect(messageAccess.firstMatch(in: example, range: range) != nil)
  }
  let commentFixture = """
    let value = "English" // 中文：注释，忽略。
    /* 中文（块注释） */
    """
  #expect(!containsLocalizedCJKCopy(strippingSwiftComments(commentFixture)))
  #expect(containsLocalizedCJKCopy(strippingSwiftComments("let value = \"中文：保留\"")))

  let enumerator = try #require(
    FileManager.default.enumerator(
      at: root, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles]))
  var files: [URL] = []
  while let url = enumerator.nextObject() as? URL {
    guard url.pathExtension == "swift", !url.path.contains("/Localization/") else { continue }
    files.append(url)
  }
  #expect(!files.isEmpty)

  for file in files.sorted(by: { $0.path < $1.path }) {
    let relativePath = file.path.replacingOccurrences(of: root.path + "/", with: "")
    var source = strippingSwiftComments(
      try String(contentsOf: file, encoding: .utf8))
    #expect(
      !containsLocalizedCJKCopy(source),
      "\(relativePath) contains localized CJK copy outside Localization")
    for allowed in allowedDirectCopy {
      source = source.replacingOccurrences(of: allowed, with: "")
    }
    let sourceRange = NSRange(source.startIndex..., in: source)
    for pattern in directCopyPatterns {
      #expect(
        pattern.firstMatch(in: source, range: sourceRange) == nil,
        "\(relativePath) contains direct GUI copy")
    }
    #expect(
      messageAccess.firstMatch(in: source, range: sourceRange) == nil,
      "\(relativePath) directly accesses a .message member")
    #expect(!source.contains("Locale.preferredLanguages"), "\(relativePath) selects a language")
    #expect(!source.contains("AppLanguage.resolve"), "\(relativePath) selects a language")
  }
}

private func strippingSwiftComments(_ source: String) -> String {
  enum State {
    case code
    case lineComment
    case blockComment
    case string
    case multilineString
  }

  let characters = Array(source)
  var result = ""
  var state = State.code
  var blockDepth = 0
  var index = 0

  func matches(_ token: [Character], at index: Int) -> Bool {
    guard index + token.count <= characters.count else { return false }
    return Array(characters[index..<(index + token.count)]) == token
  }

  let lineComment: [Character] = ["/", "/"]
  let blockComment: [Character] = ["/", "*"]
  let blockCommentEnd: [Character] = ["*", "/"]
  let multilineQuote: [Character] = ["\"", "\"", "\""]

  while index < characters.count {
    switch state {
    case .code:
      if matches(lineComment, at: index) {
        state = .lineComment
        index += lineComment.count
      } else if matches(blockComment, at: index) {
        state = .blockComment
        blockDepth = 1
        index += blockComment.count
      } else if matches(multilineQuote, at: index) {
        result.append(contentsOf: multilineQuote)
        state = .multilineString
        index += multilineQuote.count
      } else {
        let character = characters[index]
        result.append(character)
        if character == "\"" { state = .string }
        index += 1
      }
    case .lineComment:
      if characters[index].isNewline {
        result.append(characters[index])
        state = .code
      }
      index += 1
    case .blockComment:
      if matches(blockComment, at: index) {
        blockDepth += 1
        index += blockComment.count
      } else if matches(blockCommentEnd, at: index) {
        blockDepth -= 1
        index += blockCommentEnd.count
        if blockDepth == 0 { state = .code }
      } else {
        if characters[index].isNewline { result.append(characters[index]) }
        index += 1
      }
    case .string:
      let character = characters[index]
      result.append(character)
      index += 1
      if character == "\\", index < characters.count {
        result.append(characters[index])
        index += 1
      } else if character == "\"" {
        state = .code
      }
    case .multilineString:
      if matches(multilineQuote, at: index) {
        result.append(contentsOf: multilineQuote)
        state = .code
        index += multilineQuote.count
      } else {
        result.append(characters[index])
        index += 1
      }
    }
  }

  return result
}

// MARK: - 菜单栏口径与品牌 bay 的一致性

/// 直接构造快照并读回 menuBarProviders，避免依赖网络客户端。
@MainActor
private func ringValues(_ providers: [ProviderUsage]) throws -> [String: Double?] {
  let temporaryDirectory = try TemporaryDirectory()
  let defaultsFixture = IsolatedUserDefaults()
  defaultsFixture.defaults.set([], forKey: disabledProviderIDsKey)
  let cacheURL = temporaryDirectory.url.appendingPathComponent("ring.json")
  try SnapshotCache(fileURL: cacheURL).save(UsageSnapshot(providers: providers))
  let store = UsageStore(
    monitor: monitorAtMissingTemporaryDatabase(in: temporaryDirectory),
    cache: SnapshotCache(fileURL: cacheURL),
    userDefaults: defaultsFixture.defaults
  )
  store.start()
  return Dictionary(uniqueKeysWithValues: store.menuBarProviders.map { ($0.id, $0.utilization) })
}

@MainActor
private func relaySubscription(
  daily: Double?, dailyLimit: Double?, weekly: Double? = nil, weeklyLimit: Double? = nil,
  monthly: Double? = nil, monthlyLimit: Double? = nil
) -> SubscriptionLimits {
  SubscriptionLimits(
    dailyUsageUSD: daily, dailyLimitUSD: dailyLimit,
    weeklyUsageUSD: weekly, weeklyLimitUSD: weeklyLimit,
    monthlyUsageUSD: monthly, monthlyLimitUSD: monthlyLimit,
    weeklyWindowStart: nil, expiresAt: nil)
}

@MainActor
@Test("Official ring shows only the five hour window and never falls back to another one")
func menuBarOfficialUsesFiveHourWindowOnly() throws {
  #expect(UsageStore.menuBarWindowName == "five_hour")

  let values = try ringValues([
    // 合同示例：five_hour = 6、seven_day = 88，菜单栏必须是 6
    ProviderUsage(
      provider: descriptor(id: "codex", name: "Codex Primary"), status: .ok,
      windows: [
        UsageWindow(name: "five_hour", utilization: 6, resetsAt: nil),
        UsageWindow(name: "seven_day", utilization: 88, resetsAt: nil),
      ]),
    // Claude 走同一条规范名，模型窗口同样不参与
    ProviderUsage(
      provider: descriptor(id: "claude", name: "Claude Official", app: .claude), status: .ok,
      windows: [
        UsageWindow(name: "five_hour", utilization: 6, resetsAt: nil),
        UsageWindow(name: "seven_day", utilization: 88, resetsAt: nil),
        UsageWindow(name: "seven_day_opus", utilization: 97, resetsAt: nil),
      ]),
    // 只有 7 天：菜单栏为 nil，不回退
    ProviderUsage(
      provider: descriptor(id: "weekly-only", name: "Weekly Only"), status: .ok,
      windows: [UsageWindow(name: "seven_day", utilization: 88, resetsAt: nil)]),
    // 完全没有窗口
    ProviderUsage(provider: descriptor(id: "empty", name: "Empty"), status: .ok),
    // 官方账户的 credits 余额也不再顶替 5 小时窗口
    ProviderUsage(
      provider: descriptor(id: "balance-only", name: "Balance Only"), status: .ok,
      balance: Balance(total: 100, used: 80)),
  ])

  #expect(values["codex"] == 6)
  #expect(values["claude"] == 6)
  #expect(values["weekly-only"] == .some(nil))
  #expect(values["empty"] == .some(nil))
  #expect(values["balance-only"] == .some(nil))
}

@MainActor
@Test("Sub2API ring tracks only today's amount, matching the money row")
func menuBarRelayUsesDailyAmountOnly() throws {
  let values = try ringValues([
    // 合同示例：Backend 式今日 0、本周 23、本月 14，菜单栏必须是 0
    ProviderUsage(
      provider: descriptor(id: "backend", name: "Backend", kind: .sub2api), status: .ok,
      sub2api: sub2APIDetails(
        subscription: relaySubscription(
          daily: 0, dailyLimit: 200, weekly: 231.06, weeklyLimit: 1000,
          monthly: 554.56, monthlyLimit: 4000))),
    // 今日金额缺失：nil，不偷偷回退周/月
    ProviderUsage(
      provider: descriptor(id: "no-daily", name: "No Daily", kind: .sub2api), status: .ok,
      sub2api: sub2APIDetails(
        subscription: relaySubscription(
          daily: nil, dailyLimit: 200, weekly: 231.06, weeklyLimit: 1000))),
    // 今日额度无效（0）：同样 nil
    ProviderUsage(
      provider: descriptor(id: "no-limit", name: "No Limit", kind: .sub2api), status: .ok,
      sub2api: sub2APIDetails(
        subscription: relaySubscription(
          daily: 61.03, dailyLimit: 0, weekly: 231.06, weeklyLimit: 1000))),
    // 整个 subscription 缺失
    ProviderUsage(
      provider: descriptor(id: "bare", name: "Bare", kind: .sub2api), status: .ok),
    // 正常一天
    ProviderUsage(
      provider: descriptor(id: "laien", name: "Laien", kind: .sub2api), status: .ok,
      sub2api: sub2APIDetails(subscription: relaySubscription(daily: 32, dailyLimit: 100))),
  ])

  #expect(values["backend"] == 0)
  #expect(values["no-daily"] == .some(nil))
  #expect(values["no-limit"] == .some(nil))
  #expect(values["bare"] == .some(nil))
  #expect(values["laien"] == 32)

  // 菜单栏取的值必须和概览今日金额轨用的是同一口径
  let subscription = relaySubscription(daily: 0, dailyLimit: 200, weekly: 231.06, weeklyLimit: 1000)
  let railFraction = UsageFormat.fraction(
    used: subscription.dailyUsageUSD, limit: subscription.dailyLimitUSD)
  #expect(railFraction.map { $0 * 100 } == values["backend"] ?? nil)
}

@MainActor
@Test("Both rail rows share one 30pt brand bay so logo and caption line up")
func railBrandBayUsesOneIconSize() {
  #expect(RailLayout.brandIconSize == 30)
  #expect(RailLayout.bayWidth == 55)

  func bay(_ provider: ProviderDescriptor) -> NSSize {
    NSHostingView(rootView: RailBrandBay(provider: provider)).fittingSize
  }

  // 用户报的就是这两条 row 路径：官方轨曾传 30、Sub2API 轨曾传 22
  let official = bay(descriptor(id: "codex", name: "Codex Primary"))
  let relay = bay(descriptor(id: "relay", name: "Backend", kind: .sub2api))
  #expect(official == relay, "官方轨与 Sub2API 轨的品牌 bay 必须完全同尺寸：\(official) / \(relay)")

  // 尺寸真的由 brandIconSize 决定：换回 22pt 会立刻变矮，测试不是空转
  func rawBay(iconSize: CGFloat) -> NSSize {
    NSHostingView(
      rootView: ProviderBrandBay(
        provider: descriptor(id: "codex", name: "Codex Primary"), iconSize: iconSize,
        caption: "OPENAI")
    ).fittingSize
  }
  #expect(rawBay(iconSize: RailLayout.brandIconSize).height > rawBay(iconSize: 22).height)
  #expect(official.height == rawBay(iconSize: RailLayout.brandIconSize).height)

  // Claude 走同一个 RailBrandBay；swift test 下取不到 bundle 图会回退 SF Symbol，
  // 其固有高度与 Blossom 不同，因此只锁宽度与不溢出，图标尺寸由上面的常量断言保证。
  for provider in [
    descriptor(id: "codex", name: "Codex Primary"),
    descriptor(id: "claude", name: "Claude Official", app: .claude),
    descriptor(id: "relay", name: "Backend", kind: .sub2api),
  ] {
    let size = bay(provider)
    #expect(size.width == RailLayout.bayWidth)
    // 图标 + 间距 + 短码必须塞进最矮的 62pt money 轨，且确实比图标本身高（短码没被吃掉）
    #expect(size.height > RailLayout.brandIconSize)
    #expect(
      size.height <= RailLayout.moneyMinHeight,
      "\(provider.id) 的 30pt bay 撑破了 \(RailLayout.moneyMinHeight)pt money 轨：\(size.height)")
  }
  // 官方轨更高，自然也容得下
  #expect(RailLayout.moneyMinHeight <= RailLayout.providerMinHeight)
}

// MARK: - "全部"视图的滚动提示与宽度

/// 把视图放进指定宽度的容器里真实渲染，返回最右一列是否被铺满。
/// 行如果仍硬编码 420，在更宽的容器里右侧就会留下没画到的空带。
@MainActor
private func fillsTrailingEdge<V: View>(_ view: V, width: CGFloat) throws -> Bool {
  let renderer = ImageRenderer(content: view.frame(width: width, alignment: .leading))
  renderer.scale = 1
  let image = try #require(renderer.cgImage)
  #expect(image.width == Int(width))

  var pixels = [UInt8](repeating: 0, count: image.width * image.height * 4)
  let context = try #require(
    CGContext(
      data: &pixels, width: image.width, height: image.height, bitsPerComponent: 8,
      bytesPerRow: image.width * 4, space: CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
  context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))

  // 阈值取 10/255：alert 行的底色是 orange@0.08，本来就不是实色，
  // 但只要行铺到了右边缘就一定有可见像素；真正被裁掉的区域 alpha 恒为 0。
  let column = image.width - 1
  var painted = 0
  for row in 0..<image.height where pixels[(row * image.width + column) * 4 + 3] > 10 {
    painted += 1
  }
  // 整列都该被行背景铺满，允许极少数抗锯齿边缘像素
  return painted >= image.height - 2
}

@MainActor
private func railFixture(kind: ProviderKind, hasAlert: Bool = false) -> ProviderUsage {
  let provider = descriptor(id: "rail", name: "Codex Primary", kind: kind)
  let error = UsageError(code: "network_error", message: "temporary failure", transient: true)
  if kind == .sub2api {
    return ProviderUsage(
      provider: provider, status: hasAlert ? .error : .ok,
      sub2api: sub2APIDetails(subscription: relaySubscription(daily: 32, dailyLimit: 100)),
      error: hasAlert ? error : nil)
  }
  return ProviderUsage(
    provider: provider, status: hasAlert ? .error : .ok,
    windows: [
      UsageWindow(name: "five_hour", utilization: 42, resetsAt: nil),
      UsageWindow(name: "seven_day", utilization: 8, resetsAt: nil),
    ],
    error: hasAlert ? error : nil)
}

@MainActor
@Test("All-mode rails follow the scroll viewport instead of a hardcoded 420pt width")
func railRowsFollowViewportWidth() throws {
  let now = Date(timeIntervalSince1970: 2_000_000_000)
  let rows: [(String, AnyView)] = [
    (
      "provider",
      AnyView(
        RailProviderRow(
          usage: railFixture(kind: .officialSubscription), staleError: nil, now: now))
    ),
    ("money", AnyView(RailMoneyRow(usage: railFixture(kind: .sub2api), staleError: nil, now: now))),
    (
      "alert",
      AnyView(
        RailAlertLine(
          usage: railFixture(kind: .officialSubscription, hasAlert: true), staleError: nil))
    ),
    (
      "sectionHeader",
      AnyView(
        CompactSectionHeader(
          title: "CODEX BRAND RAILS", trailing: "OFFICIAL + RELAY", app: .codex,
          height: RailLayout.sectionHeaderHeight))
    ),
  ]

  for (name, row) in rows {
    // 理想宽度不得再钉死在 420：钉死时 fittingSize 恒为 420，与容器无关
    let ideal = NSHostingView(rootView: row).fittingSize.width
    #expect(ideal != SummaryWindowLayout.width, "\(name) 仍把自身理想宽度钉在 420")

    // 比 420 更宽、更窄的容器都必须被完整铺满，不留裁切边
    for width in [360.0, SummaryWindowLayout.width, 460.0] {
      #expect(
        try fillsTrailingEdge(row, width: width),
        "\(name) 在 \(width)pt 容器里没有铺到右边缘，会出现横向裁切")
    }
  }
}

@MainActor
@Test("Overview keeps its own 420pt geometry and never gets scroll hints")
func overviewGeometryUnaffected() {
  // 概览不加箭头、不加提示带高度，无论内容多高
  for height in [0.0, 100, 10_000] {
    #expect(
      SummaryWindowLayout.showsScrollHints(
        mode: .overview, allContentHeight: height, hasSourceWarning: false) == false)
    #expect(
      SummaryWindowLayout.showsScrollHints(
        mode: .overview, allContentHeight: height, hasSourceWarning: true) == false)
  }

  // 概览的高度方程与窗口宽度合同保持原样
  #expect(SummaryWindowLayout.width == 420)
  #expect(SummaryWindowLayout.maximumHeight == 620)
  #expect(
    SummaryWindowLayout.preferredHeight(
      mode: .overview, officialCount: 2, dailyCount: 1, hasSourceWarning: false)
      == SummaryWindowLayout.chromeHeight(hasSourceWarning: false)
      + SummaryWindowLayout.overviewContentHeight(officialCount: 2, dailyCount: 1))
}

@MainActor
@Test("Scroll hint overlays only appear once the all-mode content really overflows")
func scrollHintOverlayPlacement() throws {
  #expect(SummaryWindowLayout.scrollHintSize == CGSize(width: 20, height: 11))
  let limit = SummaryWindowLayout.maximumContentHeight(hasSourceWarning: false)

  // 未溢出：不显示箭头，也不改变内容区布局
  #expect(
    SummaryWindowLayout.showsScrollHints(
      mode: .all, allContentHeight: limit - 1, hasSourceWarning: false) == false)
  #expect(
    SummaryWindowLayout.showsScrollHints(
      mode: .all, allContentHeight: limit, hasSourceWarning: false) == false)
  // 真正超过最大内容高度（窗口已 clamp 到 620）才启用 overlay
  #expect(
    SummaryWindowLayout.showsScrollHints(
      mode: .all, allContentHeight: limit + 1, hasSourceWarning: false))

  // 有来源警告时可用高度更小，阈值随之下移
  let warned = SummaryWindowLayout.maximumContentHeight(hasSourceWarning: true)
  #expect(warned < limit)
  #expect(
    SummaryWindowLayout.showsScrollHints(
      mode: .all, allContentHeight: warned + 1, hasSourceWarning: true))
  #expect(
    SummaryWindowLayout.showsScrollHints(
      mode: .all, allContentHeight: warned + 1, hasSourceWarning: false) == false)

  // 箭头是固定的小 footprint；active 只改 opacity，不插入 420pt 宽的提示容器。
  let sizes = Set(
    [true, false].flatMap { active in
      [VerticalEdge.top, .bottom].map { edge in
        let size = NSHostingView(rootView: SummaryScrollHint(edge: edge, isActive: active))
          .fittingSize
        return "\(size.width)x\(size.height)"
      }
    })
  #expect(
    sizes == [
      "\(SummaryWindowLayout.scrollHintSize.width)x\(SummaryWindowLayout.scrollHintSize.height)"
    ])

  // MenuBarExtra 实窗要求使用初始化器关闭 indicator；modifier 在该宿主里会失效。
  let source = try String(
    contentsOf: repositoryRoot().appendingPathComponent(
      "Sources/UsageMonitorApp/UI/SummaryView.swift"), encoding: .utf8)
  #expect(source.contains("ScrollView(.vertical, showsIndicators: false)"))
  #expect(source.contains(".onScrollGeometryChange("))
  #expect(source.contains(".overlay(alignment: .top)"))
  #expect(source.contains(".overlay(alignment: .bottom)"))
  #expect(source.contains("SummaryScrollHintBar") == false)
  #expect(source.contains(".scrollIndicators(") == false)
}

@MainActor
@Test("Scroll direction hints follow the current offset with a stable epsilon")
func scrollDirectionHintLogic() {
  func metrics(offset: CGFloat, content: CGFloat = 900, viewport: CGFloat = 500)
    -> SummaryScrollMetrics
  {
    SummaryScrollMetrics(offset: offset, contentHeight: content, viewportHeight: viewport)
  }

  // 顶部：只能向下
  let top = metrics(offset: 0)
  #expect(top.overflows)
  #expect(top.scrollableDistance == 400)
  #expect(top.canScrollUp == false)
  #expect(top.canScrollDown)

  // 中间：两个方向都有
  let middle = metrics(offset: 200)
  #expect(middle.canScrollUp)
  #expect(middle.canScrollDown)

  // 底部：只能向上
  let bottom = metrics(offset: 400)
  #expect(bottom.canScrollUp)
  #expect(bottom.canScrollDown == false)

  // 内容不超高：两个方向都没有
  let short = metrics(offset: 0, content: 300, viewport: 500)
  #expect(short.overflows == false)
  #expect(short.scrollableDistance == 0)
  #expect(short.canScrollUp == false)
  #expect(short.canScrollDown == false)
  // 恰好等高同样不算溢出
  let exact = metrics(offset: 0, content: 500, viewport: 500)
  #expect(exact.overflows == false)
  #expect(exact.canScrollDown == false)

  // epsilon：亚像素抖动与橡皮筋回弹都不该让箭头闪烁
  #expect(SummaryScrollMetrics.epsilon == 0.5)
  #expect(metrics(offset: 0.3).canScrollUp == false)
  #expect(metrics(offset: 399.7).canScrollDown == false)
  #expect(metrics(offset: -12).canScrollUp == false, "橡皮筋越过顶部仍不显示向上箭头")
  #expect(metrics(offset: 412).canScrollDown == false, "橡皮筋越过底部仍不显示向下箭头")
  #expect(metrics(offset: 0.9).canScrollUp)
}
