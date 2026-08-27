import Foundation
import SwiftUI
import UsageCore

/// "全部"模式的一行 provider。官方订阅走 precision rail，Sub2API 走 money rail，
/// 两者共用左侧 55pt 品牌 bay，行高按指标条数自然增长。
/// now 由"全部"视图唯一的分钟级 TimelineView 传下来，这里不再自建时间源。
@MainActor struct UsageRow: View {
  let usage: ProviderUsage
  let staleError: UsageError?
  let now: Date

  @ViewBuilder var body: some View {
    if usage.provider.kind == .sub2api {
      RailMoneyRow(usage: usage, staleError: staleError, now: now)
    } else {
      RailProviderRow(usage: usage, staleError: staleError, now: now)
    }
  }
}

/// 官方订阅轨道：品牌 bay + 紧凑 header + 每个指标一条 28pt 分段轨。
@MainActor struct RailProviderRow: View {
  let usage: ProviderUsage
  let staleError: UsageError?
  let now: Date

  var body: some View {
    let rows = RailMetricModel.rows(for: usage, now: now)
    VStack(spacing: 0) {
      HStack(spacing: 0) {
        RailBrandBay(provider: usage.provider)
        VStack(alignment: .leading, spacing: 0) {
          RailHead(usage: usage, staleError: staleError)
            .frame(height: RailLayout.headHeight)
            .padding(.bottom, RailLayout.headBottomSpacing)
          if rows.isEmpty {
            RailPlaceholder()
          } else {
            ForEach(rows) { row in
              RailWindowRow(row: row)
            }
          }
        }
        .padding(.top, RailLayout.bodyTopPadding)
        .padding(.bottom, RailLayout.bodyBottomPadding)
        .padding(.horizontal, RailLayout.bodyHorizontalPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      // 宽度跟随 ScrollView 的实际 viewport：硬编码 420 会比 viewport 宽，
      // 左右边缘被裁掉，触摸板横向弹性时才露出来。
      .frame(maxWidth: .infinity, alignment: .leading)
      .frame(minHeight: RailLayout.providerMinHeight)
      .background(SummarySurface.opaque)
      .overlay(alignment: .bottom) { CompactHairline() }
      RailAlertLine(usage: usage, staleError: staleError)
    }
  }
}

/// Sub2API 轨道：头部是名称 + 今日分段条 + 金额/余额，之后按需追加本周、本月等指标轨。
@MainActor struct RailMoneyRow: View {
  let usage: ProviderUsage
  let staleError: UsageError?
  let now: Date

  var body: some View {
    let subscription = usage.sub2api?.subscription
    let daily = UsageFormat.fraction(
      used: subscription?.dailyUsageUSD, limit: subscription?.dailyLimitUSD)
    let amount = UsageFormat.moneyPair(
      used: subscription?.dailyUsageUSD, limit: subscription?.dailyLimitUSD, unit: "USD")
    let extraRows = RailMetricModel.moneyExtraRows(for: usage, now: now)

    VStack(spacing: 0) {
      HStack(spacing: 0) {
        RailBrandBay(provider: usage.provider)
        VStack(alignment: .leading, spacing: 0) {
          HStack(alignment: .center, spacing: RailLayout.moneyColumnSpacing) {
            VStack(alignment: .leading, spacing: 6) {
              RailHead(usage: usage, staleError: staleError)
              RailSegments(
                fraction: daily,
                tint: ProviderTheme.metricColor(
                  for: usage.provider.app, percent: daily.map { $0 * 100 }))
            }
            VStack(alignment: .trailing, spacing: 3) {
              Text(amount ?? "—")
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundStyle(amount == nil ? Color.secondary : Color.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
              if let caption = moneyCaption {
                Text(caption)
                  .font(.system(size: 8, weight: .medium, design: .monospaced))
                  .foregroundStyle(.tertiary)
                  .lineLimit(1)
                  .minimumScaleFactor(0.7)
              }
            }
            .frame(width: RailLayout.moneyValueWidth, alignment: .trailing)
          }
          .frame(minHeight: RailLayout.moneyBodyHeight)
          ForEach(extraRows) { row in
            RailWindowRow(row: row)
          }
        }
        .padding(.vertical, RailLayout.bodyTopPadding)
        .padding(.horizontal, RailLayout.bodyHorizontalPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .frame(minHeight: RailLayout.moneyMinHeight)
      .background(SummarySurface.opaque)
      .overlay(alignment: .bottom) { CompactHairline() }
      RailAlertLine(usage: usage, staleError: staleError)
    }
  }

  /// 金额下方那行：优先显示余额，其次显示计划名，两者都没有就不占位。
  private var moneyCaption: String? {
    if let balance = usage.balance, let text = UsageFormat.balanceText(balance) {
      return "\(AppStrings.current.balance) \(text)"
    }
    if let plan = RailMetricModel.planText(for: usage) { return plan }
    return nil
  }
}

/// 单条指标轨：26pt 短码 + 10 格离散矩形 + 说明文案 + 38pt 百分比。
@MainActor struct RailWindowRow: View {
  let row: RailMetricRow

  var body: some View {
    HStack(spacing: RailLayout.columnSpacing) {
      Text(row.code)
        .font(.system(size: 8, weight: .heavy, design: .monospaced))
        .foregroundStyle(.tertiary)
        .lineLimit(1)
        .frame(width: RailLayout.codeWidth, alignment: .leading)
      VStack(alignment: .leading, spacing: 4) {
        RailSegments(fraction: row.fraction, tint: row.tint)
        Text(row.caption)
          .font(.system(size: 8, weight: .medium, design: .monospaced))
          .foregroundStyle(.secondary)
          .lineLimit(1)
          .truncationMode(.tail)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      Text(row.percentText ?? "—")
        .font(.system(size: 14, weight: .semibold, design: .monospaced))
        .foregroundStyle(row.percentText == nil ? Color.secondary : row.tint)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .frame(width: RailLayout.percentWidth, alignment: .trailing)
    }
    .frame(height: RailLayout.windowHeight)
    .help(row.help)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text(row.help))
  }
}

/// 指标缺失时也占满一条轨道高度，行高保持可预测。
struct RailPlaceholder: View {
  var body: some View {
    Text(AppStrings.current.noDisplayableUsage)
      .font(.system(size: 9))
      .foregroundStyle(.tertiary)
      .frame(maxWidth: .infinity, alignment: .leading)
      .frame(height: RailLayout.windowHeight)
  }
}

/// 10 格离散矩形进度；缺失数据时保留全部空槽。
struct RailSegments: View {
  let fraction: Double?
  let tint: Color
  var segmentCount = RailLayout.segmentCount

  var body: some View {
    let filled = RailMetricModel.filledSegments(fraction, of: segmentCount)
    HStack(spacing: RailLayout.segmentSpacing) {
      ForEach(0..<segmentCount, id: \.self) { index in
        Rectangle()
          .fill(index < filled ? tint : Color.primary.opacity(0.14))
      }
    }
    .frame(height: RailLayout.segmentHeight)
    .accessibilityHidden(true)
  }
}

/// 紧凑 provider header：状态点 + 名称 + 当前/缓存 chip + 计划名。
@MainActor struct RailHead: View {
  let usage: ProviderUsage
  let staleError: UsageError?

  var body: some View {
    HStack(spacing: 7) {
      StatusDot(isCurrent: usage.provider.isCurrent, app: usage.provider.app)
      Text(usage.provider.name)
        .font(.system(size: 11, weight: .semibold))
        .lineLimit(1)
        .truncationMode(.middle)
        .help(usage.provider.name)
      if usage.provider.isCurrent {
        RailChip(
          title: AppStrings.current.current, tint: ProviderTheme.color(for: usage.provider.app))
      }
      if let staleError {
        RailChip(title: AppStrings.current.cached, tint: .orange)
          .help(AppStrings.current.errorMessage(for: staleError))
      }
      Spacer(minLength: 6)
      if let plan = RailMetricModel.planText(for: usage) {
        Text(plan)
          .font(.system(size: 8, weight: .medium, design: .monospaced))
          .foregroundStyle(.tertiary)
          .lineLimit(1)
          .help(AppStrings.current.plan(plan))
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }
}

struct RailChip: View {
  let title: String
  let tint: Color

  var body: some View {
    Text(title)
      .font(.system(size: 8, weight: .semibold))
      .foregroundStyle(tint)
      .padding(.horizontal, 4)
      .frame(height: 14)
      .overlay(Rectangle().stroke(tint.opacity(0.5), lineWidth: 1))
      .fixedSize()
  }
}

/// 贯穿高度的 55pt 品牌 bay：真实 bundled 品牌图 + 来源短码。
@MainActor struct RailBrandBay: View {
  let provider: ProviderDescriptor

  var body: some View {
    // 官方轨与 Sub2API 轨曾各自传 30 / 22，同一列里的 logo 大小对不上；统一由 RailLayout 定尺。
    ProviderBrandBay(provider: provider, iconSize: RailLayout.brandIconSize, caption: caption)
      .frame(width: RailLayout.bayWidth)
      .overlay(alignment: .trailing) { CompactHairline(vertical: true) }
  }

  private var caption: String {
    if provider.kind == .sub2api { return "RELAY" }
    return provider.app == .claude ? "CLAUDE" : "OPENAI"
  }
}

/// 刷新失败或使用缓存时追加的一条固定高度提示，高度可预测便于窗口定尺。
@MainActor struct RailAlertLine: View {
  let usage: ProviderUsage
  let staleError: UsageError?

  @ViewBuilder var body: some View {
    if usage.status == .error, let error = usage.error {
      ProviderErrorLine(error: error)
        .padding(.horizontal, RailLayout.bodyHorizontalPadding)
        .frame(height: RailLayout.alertHeight)
        .frame(maxWidth: .infinity)
        .background(Color.orange.opacity(0.08))
        .overlay(alignment: .bottom) { CompactHairline() }
    } else if let staleError {
      ProviderStaleLine(error: staleError)
        .padding(.horizontal, RailLayout.bodyHorizontalPadding)
        .frame(height: RailLayout.alertHeight)
        .frame(maxWidth: .infinity)
        .background(Color.orange.opacity(0.08))
        .overlay(alignment: .bottom) { CompactHairline() }
    }
  }
}

/// "全部"模式的几何常量，与原型 E 的 rail-provider / rail-money 一一对应。
@MainActor enum RailLayout {
  static let bayWidth: CGFloat = 55
  /// bay 内品牌图尺寸，官方轨与 Sub2API 轨共用同一个值。
  static let brandIconSize: CGFloat = 30
  static let providerMinHeight: CGFloat = 99
  static let moneyMinHeight: CGFloat = 62
  static let moneyBodyHeight: CGFloat = 46
  static let moneyValueWidth: CGFloat = 132
  static let moneyColumnSpacing: CGFloat = 10

  static let bodyTopPadding: CGFloat = 8
  static let bodyBottomPadding: CGFloat = 9
  static let bodyHorizontalPadding: CGFloat = 10
  static let headHeight: CGFloat = 20
  static let headBottomSpacing: CGFloat = 6

  static let windowHeight: CGFloat = 28
  static let codeWidth: CGFloat = 26
  static let percentWidth: CGFloat = 38
  static let columnSpacing: CGFloat = 7

  static let segmentCount = 10
  static let segmentHeight: CGFloat = 6
  static let segmentSpacing: CGFloat = 2

  static let alertHeight: CGFloat = 29
  static let sectionHeaderHeight: CGFloat = 30
  static let groupGap: CGFloat = 7

  /// 官方轨道高度：内容不足时保持 99pt 下限，指标多则自然增高。
  static func providerHeight(metricRows: Int, hasAlert: Bool) -> CGFloat {
    let content =
      bodyTopPadding + headHeight + headBottomSpacing
      + CGFloat(max(metricRows, 1)) * windowHeight + bodyBottomPadding
    return max(providerMinHeight, content) + (hasAlert ? alertHeight : 0)
  }

  /// Sub2API 轨道高度：头部固定，额外指标每条 28pt。
  static func moneyHeight(extraRows: Int, hasAlert: Bool) -> CGFloat {
    let content =
      bodyTopPadding + moneyBodyHeight + CGFloat(extraRows) * windowHeight + bodyTopPadding
    return max(moneyMinHeight, content) + (hasAlert ? alertHeight : 0)
  }
}

/// 一行 provider 轨道的可测量形状，供窗口定尺使用。
struct RailRowMetrics: Equatable {
  let metricRows: Int
  let hasAlert: Bool
  let isMoney: Bool

  @MainActor var height: CGFloat {
    isMoney
      ? RailLayout.moneyHeight(extraRows: metricRows, hasAlert: hasAlert)
      : RailLayout.providerHeight(metricRows: metricRows, hasAlert: hasAlert)
  }
}

/// 一条指标轨道的数据。UI 与窗口高度计算共用它，保证估算与实际渲染不会漂移。
struct RailMetricRow: Identifiable {
  let id: String
  /// 26pt 短码，完整语义放在 help 里，不因缩写丢信息。
  let code: String
  let fraction: Double?
  let percentText: String?
  let caption: String
  let tint: Color
  let help: String
}

/// 把 ProviderUsage 上所有可显示的指标摊平成同一套 rail 行，一个字段都不丢。
@MainActor enum RailMetricModel {
  static func filledSegments(_ fraction: Double?, of total: Int) -> Int {
    guard let fraction, fraction > 0 else { return 0 }
    return min(total, max(1, Int(ceil(min(fraction, 1) * Double(total)))))
  }

  static func planText(for usage: ProviderUsage) -> String? {
    if let type = usage.official?.planType, !type.isEmpty { return type }
    guard let plan = usage.planName, !plan.isEmpty, plan != usage.provider.name,
      plan != "Claude Official"
    else { return nil }
    return plan
  }

  /// 26pt 列的窗口短码；完整窗口名保留在 help 文案里。
  static func windowCode(_ raw: String, strings: AppStrings = .current) -> String {
    strings.windowCode(raw)
  }

  static func rows(
    for usage: ProviderUsage, now: Date, strings: AppStrings = .current
  ) -> [RailMetricRow] {
    guard usage.status != .error else { return [] }
    var rows: [RailMetricRow] = []
    let app = usage.provider.app

    for (index, window) in usage.windows.enumerated() {
      let name = UsageFormat.windowName(window.name, strings: strings)
      let reset = UsageFormat.date(window.resetsAt).map {
        UsageFormat.resetText(to: $0, now: now, strings: strings)
      }
      let percent = UsageFormat.percent(window.utilization)
      rows.append(
        RailMetricRow(
          id: "window-\(index)-\(window.name)",
          code: windowCode(window.name, strings: strings),
          fraction: UsageFormat.fraction(window.utilization),
          percentText: percent,
          caption: reset ?? strings.resetUnknown,
          tint: ProviderTheme.metricColor(for: app, percent: window.utilization),
          help: strings.windowHelp(
            name: name, percent: percent, reset: reset ?? strings.resetUnknown)
        ))
    }

    if let balance = usage.balance, let text = UsageFormat.balanceText(balance, strings: strings) {
      // fraction 与右侧百分比同源，都是"已用"比例；caption 仍是剩余 / 总额。
      let usedFraction = UsageFormat.balanceFraction(balance)
      let usedPercent = usedFraction.map { $0 * 100 }
      rows.append(
        RailMetricRow(
          id: "balance", code: strings.railBalanceCode,
          fraction: usedFraction,
          percentText: usedPercent.map(UsageFormat.percent), caption: text,
          tint: ProviderTheme.metricColor(for: app, percent: usedPercent),
          help: balanceHelp(text: text, usedPercent: usedPercent, strings: strings)))
    }

    if let subscription = usage.sub2api?.subscription {
      rows.append(
        contentsOf: [
          (
            "sub2api-daily", strings.railDailyCode, strings.today,
            subscription.dailyUsageUSD, subscription.dailyLimitUSD
          ),
          (
            "sub2api-weekly", strings.railWeeklyCode, strings.thisWeek,
            subscription.weeklyUsageUSD,
            subscription.weeklyLimitUSD
          ),
          (
            "sub2api-monthly", strings.railMonthlyCode, strings.thisMonth,
            subscription.monthlyUsageUSD,
            subscription.monthlyLimitUSD
          ),
        ].compactMap { id, code, label, used, limit in
          moneyRow(
            id: id, code: code, label: label, used: used, limit: limit, unit: "USD", app: app,
            strings: strings)
        })
    }

    if let extra = usage.extraUsage, extra.isEnabled {
      let fraction = extra.utilization.map(UsageFormat.fraction)
      let text = UsageFormat.moneyPair(
        used: extra.usedCredits, limit: extra.monthlyLimit, unit: extra.currency)
      rows.append(
        RailMetricRow(
          id: "extra", code: strings.railExtraCode, fraction: fraction,
          percentText: extra.utilization.map(UsageFormat.percent),
          caption: text ?? strings.enabled,
          tint: ProviderTheme.metricColor(for: app, percent: extra.utilization),
          help: strings.extraUsage(text ?? strings.enabled)))
    }

    if let credits = creditsText(for: usage, strings: strings) {
      rows.append(
        RailMetricRow(
          id: "credits", code: strings.railCreditsCode, fraction: nil, percentText: nil,
          caption: credits, tint: ProviderTheme.color(for: app),
          help: strings.credits(credits)))
    }

    return rows
  }

  /// Sub2API 头部已经展示了今日金额与余额，这里只保留其余指标。
  static func moneyExtraRows(
    for usage: ProviderUsage, now: Date, strings: AppStrings = .current
  ) -> [RailMetricRow] {
    rows(for: usage, now: now, strings: strings).filter {
      $0.id != "sub2api-daily" && $0.id != "balance"
    }
  }

  private static func moneyRow(
    id: String, code: String, label: String, used: Double?, limit: Double?, unit: String?,
    app: AppKind, strings: AppStrings
  ) -> RailMetricRow? {
    guard let text = UsageFormat.moneyPair(used: used, limit: limit, unit: unit) else { return nil }
    let fraction = UsageFormat.fraction(used: used, limit: limit)
    let percent = fraction.map { $0 * 100 }
    return RailMetricRow(
      id: id, code: code, fraction: fraction,
      percentText: percent.map(UsageFormat.percent),
      caption: text,
      tint: ProviderTheme.metricColor(for: app, percent: percent),
      help: strings.metricValue(label: label, value: text))
  }

  /// 指标条数与时间无关（重置文案会变，行数不会），窗口定尺可以放心复用。
  static func metricRowCount(for usage: ProviderUsage) -> Int {
    rows(for: usage, now: Date(timeIntervalSince1970: 0)).count
  }

  static func metrics(for usage: ProviderUsage, staleError: UsageError?) -> RailRowMetrics {
    let isMoney = usage.provider.kind == .sub2api
    let count = metricRowCount(for: usage)
    return RailRowMetrics(
      metricRows: isMoney ? max(0, moneyExtraRowCount(for: usage, total: count)) : count,
      hasAlert: usage.status == .error || staleError != nil,
      isMoney: isMoney)
  }

  private static func moneyExtraRowCount(for usage: ProviderUsage, total: Int) -> Int {
    let headline = rows(for: usage, now: Date(timeIntervalSince1970: 0))
      .filter { $0.id == "sub2api-daily" || $0.id == "balance" }
      .count
    return total - headline
  }

  /// 余额条上 caption 是剩余 / 总额，右侧百分比是已用，help 里把两个语义都写清楚。
  private static func balanceHelp(
    text: String, usedPercent: Double?, strings: AppStrings
  ) -> String {
    strings.balanceHelp(
      value: text, usedPercent: usedPercent.map(UsageFormat.percent))
  }

  private static func creditsText(for usage: ProviderUsage, strings: AppStrings) -> String? {
    guard let official = usage.official else { return nil }
    if official.unlimitedCredits == true { return strings.unlimited }
    guard let balance = official.creditBalance, !balance.isEmpty else { return nil }
    return balance
  }
}

struct ProviderStaleLine: View {
  let error: UsageError

  var body: some View {
    Label(AppStrings.current.cachedRefreshFailure, systemImage: "clock.arrow.circlepath")
      .font(.system(size: 9))
      .foregroundStyle(.orange)
      .lineLimit(1)
      .frame(maxWidth: .infinity, alignment: .leading)
      .help(AppStrings.current.errorMessage(for: error))
  }
}

struct ProviderErrorLine: View {
  let error: UsageError

  var body: some View {
    HStack(spacing: 6) {
      Image(systemName: symbol)
        .font(.system(size: 10))
      Text(text)
        .font(.system(size: 9))
        .lineLimit(1)
        .truncationMode(.tail)
      Spacer(minLength: 0)
    }
    .foregroundStyle(tint)
    .help(text)
  }

  private enum Kind { case auth, config, transient, generic }

  private var kind: Kind {
    if Self.isAuthenticationError(error) { return .auth }
    let code = error.code.lowercased()
    if code.hasPrefix("ccswitch_") { return .config }
    return error.transient ? .transient : .generic
  }

  private static func isAuthenticationError(_ error: UsageError) -> Bool {
    let code = error.code.lowercased()
    return code.contains("credential") || code.contains("keychain")
      || code.contains("unauthorized")
  }

  private var symbol: String {
    switch kind {
    case .auth: return "person.crop.circle.badge.exclamationmark"
    case .config: return "exclamationmark.triangle"
    case .transient: return "arrow.clockwise"
    case .generic: return "exclamationmark.circle"
    }
  }

  private var text: String {
    Self.displayText(for: error)
  }

  static func displayText(for error: UsageError, strings: AppStrings = .current) -> String {
    isAuthenticationError(error) ? strings.reAuthenticate : strings.errorMessage(for: error)
  }

  private var tint: Color {
    kind == .transient ? .secondary : .orange
  }
}

struct StatusDot: View {
  let isCurrent: Bool
  let app: AppKind

  var body: some View {
    Group {
      if isCurrent {
        Circle().fill(ProviderTheme.color(for: app))
      } else {
        Circle().strokeBorder(ProviderTheme.color(for: app).opacity(0.75), lineWidth: 1.2)
      }
    }
    .frame(width: 7, height: 7)
  }
}

@MainActor enum ProviderTheme {
  static func color(for app: AppKind) -> Color {
    switch app {
    case .codex:
      return Color(red: 16 / 255, green: 163 / 255, blue: 127 / 255)
    case .claude:
      return Color(red: 217 / 255, green: 119 / 255, blue: 87 / 255)
    }
  }

  static func metricColor(for app: AppKind, percent: Double?) -> Color {
    guard let percent else { return color(for: app) }
    switch percent {
    case ..<70: return color(for: app)
    case ..<90: return .orange
    default: return .red
    }
  }
}

// UsageCore 以 0–100 的百分数提供 utilization（Codex used_percent / Claude oauth usage）。
@MainActor enum UsageFormat {
  static func compactPercent(_ value: Double) -> String {
    "\(Int(max(0, value).rounded()))%"
  }

  static func percent(_ value: Double) -> String {
    let clamped = max(0, value)
    return clamped > 0 && clamped < 10
      ? String(format: "%.1f%%", clamped) : "\(Int(clamped.rounded()))%"
  }

  static func fraction(_ value: Double) -> Double {
    min(max(value / 100, 0), 1)
  }

  static func fraction(used: Double?, limit: Double?) -> Double? {
    guard let used, let limit, limit > 0 else { return nil }
    return min(max(used / limit, 0), 1)
  }

  static func tint(percent value: Double?) -> Color {
    guard let value else { return .secondary }
    switch value {
    case ..<70: return .secondary
    case ..<90: return .orange
    default: return .red
    }
  }

  static func windowName(_ raw: String, strings: AppStrings = .current) -> String {
    strings.windowName(raw)
  }

  static func money(_ value: Double, unit: String?) -> String {
    let symbol = (unit ?? "USD").uppercased()
    if symbol == "USD" { return String(format: "$%.2f", value) }
    if symbol.isEmpty { return String(format: "%.2f", value) }
    return String(format: "%.2f %@", value, symbol)
  }

  static func moneyPair(used: Double?, limit: Double?, unit: String?) -> String? {
    switch (used, limit) {
    case (let used?, let limit?): return "\(money(used, unit: unit)) / \(money(limit, unit: unit))"
    case (let used?, nil): return money(used, unit: unit)
    case (nil, let limit?): return "— / \(money(limit, unit: unit))"
    default: return nil
    }
  }

  static func balanceText(_ balance: Balance, strings: AppStrings = .current) -> String? {
    if let remaining = balance.remaining, let total = balance.total {
      return "\(money(remaining, unit: balance.unit)) / \(money(total, unit: balance.unit))"
    }
    if let remaining = balance.remaining { return money(remaining, unit: balance.unit) }
    if let used = balance.used { return strings.used(money(used, unit: balance.unit)) }
    return nil
  }

  static func balanceFraction(_ balance: Balance) -> Double? {
    guard let total = balance.total, total > 0 else { return nil }
    if let used = balance.used { return min(max(used / total, 0), 1) }
    if let remaining = balance.remaining { return min(max(1 - remaining / total, 0), 1) }
    return nil
  }

  private static let isoWithFractionalSeconds: ISO8601DateFormatter = {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    return formatter
  }()

  private static let iso: ISO8601DateFormatter = {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime]
    return formatter
  }()

  static func date(_ raw: String?) -> Date? {
    guard let raw, !raw.isEmpty else { return nil }
    return isoWithFractionalSeconds.date(from: raw) ?? iso.date(from: raw)
  }

  static func resetText(to date: Date, now: Date, strings: AppStrings = .current) -> String {
    let interval = date.timeIntervalSince(now)
    if interval <= 0 { return strings.reset }
    if interval < 60 { return strings.resetsWithinMinute }
    guard let duration = strings.shortDuration(interval) else { return "" }
    return strings.resetText(duration: duration)
  }

  static func updatedText(_ date: Date?, now: Date, strings: AppStrings = .current) -> String {
    guard let date else { return strings.neverUpdated }
    let interval = now.timeIntervalSince(date)
    if interval < 60 { return strings.justUpdated }
    guard let duration = strings.shortDuration(interval) else { return strings.updated }
    return strings.updatedText(duration: duration)
  }
}
