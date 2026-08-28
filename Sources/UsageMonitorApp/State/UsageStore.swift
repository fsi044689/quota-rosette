import AppKit
import Combine
import Foundation
import UsageCore

private final class NotificationCancellables: @unchecked Sendable {
  private var values: [AnyCancellable] = []

  func store(_ cancellable: AnyCancellable) {
    values.append(cancellable)
  }

  func cancel() {
    for value in values {
      value.cancel()
    }
    values.removeAll()
  }

  deinit {
    cancel()
  }
}

struct MenuBarProviderCategory: Hashable {
  let app: AppKind
  let kind: ProviderKind
}

struct MenuBarProviderState: Identifiable, Equatable {
  let id: String
  let name: String
  let app: AppKind
  let kind: ProviderKind
  /// 同类 provider 的显示编号，从 1 起；该类只有一个时为 nil。
  let ordinal: Int?
  let status: QueryStatus
  let utilization: Double?
  /// 展示的是上一次成功的旧值：本轮查询以可重试错误失败，被 UsageStore 兜底成 staleErrors。
  /// 默认 false，让既有构造点保持原语义。
  var isStale: Bool = false

  var category: MenuBarProviderCategory {
    MenuBarProviderCategory(app: app, kind: kind)
  }
}

@MainActor
final class UsageStore: ObservableObject {
  @Published private(set) var snapshot: UsageSnapshot?
  @Published private(set) var descriptors: [ProviderDescriptor]
  @Published private(set) var isRefreshing: Bool
  @Published private(set) var lastUpdated: Date?
  @Published private(set) var sourceError: UsageError?
  @Published private(set) var menuBarRotationSeconds: Int
  @Published private var menuBarProviderIndex: Int

  var displayedProviders: [ProviderUsage] {
    snapshot?.providers.filter { isProviderEnabled($0.provider.id) } ?? []
  }

  var menuBarProviders: [MenuBarProviderState] {
    let providers = displayedProviders
    var totals: [MenuBarProviderCategory: Int] = [:]
    for usage in providers {
      totals[Self.category(of: usage), default: 0] += 1
    }

    var assigned: [MenuBarProviderCategory: Int] = [:]
    return providers.map { usage in
      let category = Self.category(of: usage)
      let position = (assigned[category] ?? 0) + 1
      assigned[category] = position
      return MenuBarProviderState(
        id: usage.provider.id,
        name: usage.provider.name,
        app: usage.provider.app,
        kind: usage.provider.kind,
        ordinal: (totals[category] ?? 0) > 1 ? position : nil,
        status: usage.status,
        utilization: usage.status == .ok ? Self.ringUtilization(for: usage) : nil,
        isStale: staleErrors[usage.provider.id] != nil
      )
    }
  }

  var currentMenuBarProvider: MenuBarProviderState? {
    let providers = menuBarProviders
    guard !providers.isEmpty else { return nil }
    return providers[menuBarProviderIndex % providers.count]
  }

  var menuBarUtilization: Double? {
    menuBarProviders.compactMap(\.utilization).max()
  }

  /// 官方订阅在菜单栏只展示这一个窗口，避免菜单栏与面板主指标对不上。
  static let menuBarWindowName = "five_hour"

  private static let disabledProviderIDsKey = "AIUsageMonitor.disabledProviderIDs"
  private static let menuBarRotationSecondsKey = "AIUsageMonitor.menuBarRotationSeconds"
  private static let staleTTL: TimeInterval = 30
  private static let pollingInterval: Duration = .seconds(120)

  private let monitor: UsageMonitor
  private let cache: SnapshotCache
  private let userDefaults: UserDefaults
  private let wakeNotificationCenter: NotificationCenter
  private let calendarNotificationCenter: NotificationCenter
  private let menuBarSleep: @Sendable (Duration) async throws -> Void
  private let notificationCancellables = NotificationCancellables()

  @Published private var disabledProviderIDs: Set<String>
  private var staleErrors: [String: UsageError]
  private var pollingTask: Task<Void, Never>?
  private var menuBarRotationTask: Task<Void, Never>?
  private var menuBarRotationGeneration = 0
  private var hasStarted = false
  private var forceRefreshQueued = false
  private let hasStoredProviderPreferences: Bool

  init(
    monitor: UsageMonitor = UsageMonitor(),
    cache: SnapshotCache = SnapshotCache(),
    userDefaults: UserDefaults = .standard,
    wakeNotificationCenter: NotificationCenter = NSWorkspace.shared.notificationCenter,
    calendarNotificationCenter: NotificationCenter = .default,
    menuBarSleep: @escaping @Sendable (Duration) async throws -> Void = { duration in
      try await Task.sleep(for: duration)
    }
  ) {
    self.monitor = monitor
    self.cache = cache
    self.userDefaults = userDefaults
    self.wakeNotificationCenter = wakeNotificationCenter
    self.calendarNotificationCenter = calendarNotificationCenter
    self.menuBarSleep = menuBarSleep
    self.snapshot = nil
    self.descriptors = []
    self.isRefreshing = false
    self.lastUpdated = nil
    self.sourceError = nil
    let storedRotationSeconds = userDefaults.integer(forKey: Self.menuBarRotationSecondsKey)
    self.menuBarRotationSeconds =
      [3, 5].contains(storedRotationSeconds) ? storedRotationSeconds : 5
    self.menuBarProviderIndex = 0
    self.disabledProviderIDs = Set(
      userDefaults.stringArray(forKey: Self.disabledProviderIDsKey) ?? [])
    self.staleErrors = [:]
    self.hasStoredProviderPreferences =
      userDefaults.object(forKey: Self.disabledProviderIDsKey) != nil
  }

  deinit {
    pollingTask?.cancel()
    menuBarRotationTask?.cancel()
    notificationCancellables.cancel()
  }

  func start() {
    guard !hasStarted else { return }
    hasStarted = true

    do {
      descriptors = try monitor.providers()
      sourceError = nil
    } catch let error as UsageError {
      sourceError = error
    } catch {
      sourceError = Self.providerSourceError
    }
    if !hasStoredProviderPreferences {
      disabledProviderIDs = []
      userDefaults.set([], forKey: Self.disabledProviderIDsKey)
    }
    if let cachedSnapshot = cache.load() {
      snapshot = cachedSnapshot
      lastUpdated = cachedSnapshot.generatedAt
    }

    subscribeToForcedRefresh(
      NSWorkspace.didWakeNotification, notificationCenter: wakeNotificationCenter)
    subscribeToForcedRefresh(
      .NSCalendarDayChanged, notificationCenter: calendarNotificationCenter)

    startMenuBarRotation()
    Task { [weak self] in
      await self?.refresh(force: false)
    }
    pollingTask = Task { [weak self] in
      while !Task.isCancelled {
        do {
          try await Task.sleep(for: Self.pollingInterval)
        } catch {
          return
        }
        guard let self else { return }
        await self.refresh(force: false)
      }
    }
  }

  func refresh(force: Bool) async {
    if isRefreshing {
      forceRefreshQueued = forceRefreshQueued || force
      return
    }
    if !force, let lastUpdated,
      Date().timeIntervalSince(lastUpdated) < Self.staleTTL
    {
      return
    }

    isRefreshing = true
    defer {
      isRefreshing = false
      if forceRefreshQueued {
        forceRefreshQueued = false
        Task { [weak self] in
          await self?.refresh(force: true)
        }
      }
    }

    do {
      descriptors = try monitor.providers()
      sourceError = nil
    } catch let error as UsageError {
      sourceError = error
      return
    } catch {
      sourceError = Self.providerSourceError
      return
    }
    let enabledDescriptors = descriptors.filter { isProviderEnabled($0.id) }
    let previousByID = Dictionary(
      uniqueKeysWithValues: (snapshot?.providers ?? []).map { ($0.provider.id, $0) })
    let monitor = monitor

    let queriedProviders = await withTaskGroup(
      of: ProviderUsage.self,
      returning: [ProviderUsage].self
    ) { group in
      for descriptor in enabledDescriptors {
        group.addTask {
          do {
            let result = try await monitor.query(providerID: descriptor.id)
            return result.providers.first { $0.provider.id == descriptor.id }
              ?? .failure(
                provider: descriptor,
                error: UsageError(
                  code: "provider_result_missing",
                  message: "The provider query returned no matching result.",
                  transient: true
                )
              )
          } catch let error as UsageError {
            return .failure(provider: descriptor, error: error)
          } catch {
            return .failure(
              provider: descriptor,
              error: UsageError(
                code: "provider_query_failed",
                message: "The provider query failed unexpectedly.",
                transient: true
              )
            )
          }
        }
      }

      var values: [ProviderUsage] = []
      for await value in group {
        values.append(value)
      }
      return values
    }

    var mergedByID: [String: ProviderUsage] = [:]
    for provider in queriedProviders {
      let providerID = provider.provider.id
      if provider.status == .error,
        let error = provider.error,
        error.transient,
        let previous = previousByID[providerID],
        previous.status == .ok
      {
        mergedByID[providerID] = previous
        staleErrors[providerID] = error
      } else {
        mergedByID[providerID] = provider
        staleErrors.removeValue(forKey: providerID)
      }
    }

    let orderedProviders = enabledDescriptors.compactMap { mergedByID[$0.id] }
    let refreshedSnapshot = UsageSnapshot(providers: orderedProviders)
    snapshot = refreshedSnapshot
    lastUpdated = refreshedSnapshot.generatedAt
    staleErrors = staleErrors.filter { mergedByID[$0.key] != nil }
    try? cache.save(refreshedSnapshot)
  }

  func isProviderEnabled(_ id: String) -> Bool {
    !disabledProviderIDs.contains(id)
  }

  func setProviderEnabled(_ id: String, enabled: Bool) {
    let changed: Bool
    if enabled {
      changed = disabledProviderIDs.remove(id) != nil
    } else {
      changed = disabledProviderIDs.insert(id).inserted
      staleErrors.removeValue(forKey: id)
    }
    guard changed else { return }

    userDefaults.set(Array(disabledProviderIDs).sorted(), forKey: Self.disabledProviderIDsKey)
    Task { [weak self] in
      await self?.refresh(force: true)
    }
  }

  func setMenuBarRotationSeconds(_ seconds: Int) {
    guard [3, 5].contains(seconds), seconds != menuBarRotationSeconds else { return }
    menuBarRotationSeconds = seconds
    userDefaults.set(seconds, forKey: Self.menuBarRotationSecondsKey)
    if hasStarted {
      startMenuBarRotation()
    }
  }

  func staleError(for id: String) -> UsageError? {
    staleErrors[id]
  }

  private func subscribeToForcedRefresh(
    _ name: Notification.Name,
    notificationCenter: NotificationCenter
  ) {
    notificationCancellables.store(
      notificationCenter.publisher(for: name)
        .receive(on: DispatchQueue.main)
        .sink { [weak self] _ in
          self?.refreshAfterSystemNotification()
        })
  }

  private func refreshAfterSystemNotification() {
    Task { [weak self] in
      await self?.refresh(force: true)
    }
  }

  private func startMenuBarRotation() {
    menuBarRotationTask?.cancel()
    menuBarRotationGeneration &+= 1
    let generation = menuBarRotationGeneration
    let sleep = menuBarSleep
    menuBarRotationTask = Task { [weak self] in
      while !Task.isCancelled {
        guard let rotationSeconds = self?.menuBarRotationSeconds else { return }
        do {
          try await sleep(.seconds(rotationSeconds))
        } catch {
          return
        }
        guard !Task.isCancelled, let self, generation == self.menuBarRotationGeneration else {
          return
        }
        let providerCount = self.menuBarProviders.count
        guard providerCount > 1 else { continue }
        self.menuBarProviderIndex = (self.menuBarProviderIndex + 1) % providerCount
      }
    }
  }

  private static var providerSourceError: UsageError {
    UsageError(
      code: "ccswitch_read_failed",
      message: "Could not read the CC Switch provider configuration.",
      transient: true
    )
  }

  private static func category(of usage: ProviderUsage) -> MenuBarProviderCategory {
    MenuBarProviderCategory(app: usage.provider.app, kind: usage.provider.kind)
  }

  /// 菜单栏圆环取的就是面板里的主指标，两边必须是同一个数：
  /// 官方订阅只看 5 小时窗口，Sub2API 只看今日金额轨。其余周期只在面板里展示。
  private static func ringUtilization(for usage: ProviderUsage) -> Double? {
    let raw: Double?
    switch usage.provider.kind {
    case .officialSubscription:
      // five_hour 是 Codex tierName(18_000) 与 Claude 响应键共用的规范名，直接按名取。
      raw = usage.windows.first { $0.name == menuBarWindowName }?.utilization
    case .sub2api:
      let subscription = usage.sub2api?.subscription
      raw = utilization(usage: subscription?.dailyUsageUSD, limit: subscription?.dailyLimitUSD)
    }
    // 缺失即 nil：既不回退 7 天/模型窗口，也不回退周/月金额口径。
    guard let raw, raw.isFinite else { return nil }
    return min(100, max(0, raw))
  }

  private static func utilization(usage: Double?, limit: Double?) -> Double? {
    guard let usage, let limit, limit > 0 else { return nil }
    return usage / limit * 100
  }
}
