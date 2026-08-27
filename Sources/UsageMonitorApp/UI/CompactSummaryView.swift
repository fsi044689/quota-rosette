import Foundation
import SwiftUI
import UsageCore

enum SummaryMode: String, CaseIterable {
  case overview
  case all

  func title(strings: AppStrings = .current) -> String {
    switch self {
    case .overview: return strings.overview
    case .all: return strings.all
    }
  }
}

/// 概览是一张贯通到边的品牌色块网格：34pt 纯色块统一左边界，右侧是两个互不连接的分段圆环。
/// 数据层始终不透明，毛玻璃只作用在外壳，保证读数在任一外观下都清晰。
@MainActor struct CompactSummaryView: View {
  @ObservedObject var store: UsageStore
  private let strings = AppStrings.current

  var body: some View {
    let providers = store.displayedProviders
    VStack(alignment: .leading, spacing: 0) {
      officialSection(
        providers: Self.officialOrder(
          providers.filter { $0.provider.kind == .officialSubscription })
      )
      dailySection(providers: providers.filter { $0.provider.kind == .sub2api })
    }
    .frame(width: SummaryWindowLayout.width, alignment: .leading)
    .background(SummarySurface.opaque)
  }

  /// 每个 app 各提一个代表到最前（优先当前项），其余保持原始相对顺序，
  /// 使 Codex 当前项与 Claude 官方项落在第一行。
  static func officialOrder(_ providers: [ProviderUsage]) -> [ProviderUsage] {
    var promoted: [ProviderUsage] = []
    var promotedIDs: Set<String> = []
    for app in [AppKind.codex, .claude] {
      let candidates = providers.filter { $0.provider.app == app }
      guard let pick = candidates.first(where: { $0.provider.isCurrent }) ?? candidates.first
      else { continue }
      promoted.append(pick)
      promotedIDs.insert(pick.provider.id)
    }
    return promoted + providers.filter { !promotedIDs.contains($0.provider.id) }
  }

  /// 每行固定两个；末行不足时原样返回，由布局左对齐。
  static func gridRows(_ providers: [ProviderUsage]) -> [[ProviderUsage]] {
    let columns = CompactLayout.officialColumns
    return stride(from: 0, to: providers.count, by: columns).map { start in
      Array(providers[start..<min(start + columns, providers.count)])
    }
  }

  @ViewBuilder private func officialSection(providers: [ProviderUsage]) -> some View {
    if !providers.isEmpty {
      CompactSectionHeader(
        title: strings.officialGrid, trailing: strings.fiveHourAndSevenDay, app: nil)
      // 概览官方区只有这一个分钟级时钟；每个圆环不再单独建立 TimelineView。
      TimelineView(.periodic(from: .now, by: 60)) { context in
        VStack(alignment: .leading, spacing: 0) {
          ForEach(Array(Self.gridRows(providers).enumerated()), id: \.offset) { _, row in
            HStack(spacing: 0) {
              ForEach(Array(row.enumerated()), id: \.element.provider.id) { column, usage in
                OfficialBrandCell(
                  usage: usage,
                  staleError: store.staleError(for: usage.provider.id),
                  now: context.date,
                  // 列分隔线画在单元内部，两列合计仍然正好 420pt
                  showsColumnDivider: column < CompactLayout.officialColumns - 1
                )
              }
              // 末行奇数项左对齐：剩余列留空，不拉伸已有单元
              if row.count < CompactLayout.officialColumns {
                Spacer(minLength: 0)
              }
            }
            .frame(height: CompactLayout.officialRowHeight)
          }
        }
        .padding(.bottom, CompactLayout.officialGridBottomPadding)
      }
    }
  }

  @ViewBuilder private func dailySection(providers: [ProviderUsage]) -> some View {
    if !providers.isEmpty {
      CompactSectionHeader(
        title: strings.sub2APIBlocks, trailing: strings.spendAndLimit, app: .codex)
      ForEach(providers, id: \.provider.id) { usage in
        Sub2APIBrandRow(usage: usage, staleError: store.staleError(for: usage.provider.id))
          .frame(height: CompactLayout.dailyRowHeight)
      }
    }
  }
}

/// E3 概览的几何常量。每个 row 高度都把自己底部的 1pt hairline 包含在内，
/// 因此 SummaryWindowLayout 的高度方程可以直接按行数累加。
@MainActor enum CompactLayout {
  static let officialColumns = 2
  static let hairline: CGFloat = 1
  static let brandBlockWidth: CGFloat = 34

  static let sectionHeaderHeight: CGFloat = 25
  static let officialRowHeight: CGFloat = 86
  static let officialGridBottomPadding: CGFloat = 0
  static let dailyRowHeight: CGFloat = 36

  static var officialCell: CGFloat { SummaryWindowLayout.width / CGFloat(officialColumns) }
  static var officialDetailWidth: CGFloat { officialCell - brandBlockWidth }

  // 官方单元内部：27pt 名称行 + 55pt 圆环行
  static let headRowHeight: CGFloat = 27
  static let stationRowHeight: CGFloat = 55
  static let headHorizontalPadding: CGFloat = 6
  static let stationHorizontalPadding: CGFloat = 3
  static let stationLabelHeight: CGFloat = 7
  static let stationResetHeight: CGFloat = 8

  // 分段圆环：40pt 占位，内部 31pt 圆（半径 15.5）配 4pt 描边，外径 35pt
  static let gaugeDiameter: CGFloat = 40
  static let gaugeRingDiameter: CGFloat = 31
  static let gaugeLineWidth: CGFloat = 4
  static let segmentCount = 18
  /// 每段占整圈的比例（原型 pathLength 18 上的 0.72），其余留作真实间隙。
  static let segmentDashFraction = 0.04

  // Sub2API 行：34 | 名称 | 78 | 112
  static let dailyBarWidth: CGFloat = 78
  static let dailyValueWidth: CGFloat = 112
  static let dailyBarSegments = 12
  static let dailyHorizontalPadding: CGFloat = 8
}

/// 分段圆环的填充分配，纯逻辑便于离线测试。
@MainActor enum SegmentedGaugeModel {
  /// 中心显示的精确整数百分比；缺失窗口返回 nil。
  static func clampedPercent(_ utilization: Double?) -> Int? {
    utilization.map { Int(min(max($0, 0), 100).rounded()) }
  }

  static func filledSegmentCount(_ utilization: Double?) -> Int {
    guard let utilization else { return 0 }
    let percent = min(max(utilization, 0), 100)
    if percent <= 0 { return 0 }
    if percent >= 99 { return CompactLayout.segmentCount }
    return max(1, Int(ceil(percent * Double(CompactLayout.segmentCount) / 100)))
  }

  /// 第 index 段在整圈上的起点比例；从正上方开始顺时针。
  static func segmentStart(_ index: Int) -> Double {
    Double(index) / Double(CompactLayout.segmentCount)
  }
}

/// 官方订阅单元：左侧 34pt 贯穿高度品牌色块 + 右侧名称行与两个独立圆环。
@MainActor struct OfficialBrandCell: View {
  let usage: ProviderUsage
  let staleError: UsageError?
  let now: Date
  var showsColumnDivider = false

  var body: some View {
    HStack(spacing: 0) {
      ProviderBrandBay(provider: usage.provider, iconSize: 21)
        .frame(width: CompactLayout.brandBlockWidth)
        .overlay(alignment: .trailing) { CompactHairline(vertical: true) }
      VStack(spacing: 0) {
        CompactProviderHeader(usage: usage, staleError: staleError)
          .padding(.horizontal, CompactLayout.headHorizontalPadding)
          .frame(height: CompactLayout.headRowHeight)
        HStack(spacing: 0) {
          SegmentedGauge(
            usage: usage, window: "five_hour", label: AppStrings.current.fiveHourShort, now: now)
          SegmentedGauge(
            usage: usage, window: "seven_day", label: AppStrings.current.sevenDayShort, now: now)
        }
        .padding(.horizontal, CompactLayout.stationHorizontalPadding)
        .frame(height: CompactLayout.stationRowHeight)
        Spacer(minLength: 0)
      }
      .frame(width: CompactLayout.officialDetailWidth)
    }
    .frame(width: CompactLayout.officialCell, alignment: .leading)
    .overlay(alignment: .bottom) { CompactHairline() }
    .overlay(alignment: .trailing) {
      if showsColumnDivider { CompactHairline(vertical: true) }
    }
    .background(SummarySurface.opaque)
  }
}

/// Sub2API 行：与官方第一列共用同一个 34pt 色块左边界，不加任何水平 inset。
@MainActor struct Sub2APIBrandRow: View {
  let usage: ProviderUsage
  let staleError: UsageError?

  var body: some View {
    let subscription = usage.sub2api?.subscription
    let fraction = UsageFormat.fraction(
      used: subscription?.dailyUsageUSD, limit: subscription?.dailyLimitUSD)
    let value = UsageFormat.moneyPair(
      used: subscription?.dailyUsageUSD, limit: subscription?.dailyLimitUSD, unit: "USD")

    return HStack(spacing: 0) {
      ProviderBrandBay(provider: usage.provider, iconSize: 16)
        .frame(width: CompactLayout.brandBlockWidth)
        .overlay(alignment: .trailing) { CompactHairline(vertical: true) }
      CompactProviderHeader(usage: usage, staleError: staleError)
        .padding(.horizontal, CompactLayout.dailyHorizontalPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
      DiscreteProgressBar(
        fraction: fraction,
        tint: ProviderTheme.metricColor(
          for: usage.provider.app, percent: fraction.map { $0 * 100 })
      )
      .frame(width: CompactLayout.dailyBarWidth)
      CompactValue(
        value ?? "—",
        tint: value == nil ? Color.secondary.opacity(0.75) : Color.primary,
        width: CompactLayout.dailyValueWidth - CompactLayout.dailyHorizontalPadding
      )
      .padding(.trailing, CompactLayout.dailyHorizontalPadding)
    }
    .frame(width: SummaryWindowLayout.width, alignment: .leading)
    .overlay(alignment: .bottom) { CompactHairline() }
    .background(SummarySurface.opaque)
    .accessibilityElement(children: .combine)
    .accessibilityLabel(
      AppStrings.current.dailyUsageAccessibility(provider: usage.provider.name, value: value))
  }
}

/// 固定 40×40pt 的分段圆环：18 段独立弧，段间保留真实间隙，没有连接线。
@MainActor struct SegmentedGauge: View {
  let usage: ProviderUsage
  let window: String
  let label: String
  let now: Date

  var body: some View {
    let metric = usage.windows.first { $0.name == window }
    let tint = ProviderTheme.metricColor(for: usage.provider.app, percent: metric?.utilization)
    let filled = SegmentedGaugeModel.filledSegmentCount(metric?.utilization)
    let percent = SegmentedGaugeModel.clampedPercent(metric?.utilization)

    return VStack(spacing: 0) {
      Text(label)
        .font(.system(size: 7, weight: .bold, design: .monospaced))
        .foregroundStyle(.tertiary)
        .lineLimit(1)
        .frame(height: CompactLayout.stationLabelHeight)
      ZStack {
        ForEach(0..<CompactLayout.segmentCount, id: \.self) { index in
          let start = SegmentedGaugeModel.segmentStart(index)
          Circle()
            .trim(from: start, to: start + CompactLayout.segmentDashFraction)
            .stroke(
              index < filled ? tint : Color.primary.opacity(0.16),
              style: StrokeStyle(lineWidth: CompactLayout.gaugeLineWidth, lineCap: .butt)
            )
            .rotationEffect(.degrees(-90))
        }
        .frame(width: CompactLayout.gaugeRingDiameter, height: CompactLayout.gaugeRingDiameter)
        Text(percent.map { "\($0)%" } ?? "—")
          .font(.system(size: 10, weight: .bold, design: .monospaced))
          .foregroundStyle(metric == nil ? Color.secondary.opacity(0.75) : tint)
          .lineLimit(1)
          .minimumScaleFactor(0.7)
          .frame(width: CompactLayout.gaugeRingDiameter - CompactLayout.gaugeLineWidth * 2)
      }
      .frame(width: CompactLayout.gaugeDiameter, height: CompactLayout.gaugeDiameter)
      Text(CompactCountdown.text(resetsAt: metric?.resetsAt, now: now))
        .font(.system(size: 7, weight: .medium, design: .monospaced))
        .foregroundStyle(.secondary)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(height: CompactLayout.stationResetHeight)
    }
    .frame(maxWidth: .infinity)
    .help(description)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text(description))
  }

  private var description: String {
    guard let metric = usage.windows.first(where: { $0.name == window }) else {
      return AppStrings.current.gaugeNoUsage(provider: usage.provider.name, label: label)
    }
    let countdown = CompactCountdown.spoken(
      CompactCountdown.text(resetsAt: metric.resetsAt, now: now))
    let percent = SegmentedGaugeModel.clampedPercent(metric.utilization) ?? 0
    return AppStrings.current.gaugeUsage(
      provider: usage.provider.name, label: label, percent: percent, countdown: countdown)
  }
}

/// 概览专用的短倒计时：只到分，不显示秒和具体时刻，零单位省略。
/// 全部模式仍用 UsageFormat.resetText，两套文案互不影响。
@MainActor enum CompactCountdown {
  static func text(resetsAt raw: String?, now: Date, strings: AppStrings = .current) -> String {
    guard let date = UsageFormat.date(raw) else { return strings.countdownUnknown }
    return text(to: date, now: now, strings: strings)
  }

  static func text(to date: Date, now: Date, strings: AppStrings = .current) -> String {
    let interval = date.timeIntervalSince(now)
    if interval <= 0 { return strings.countdownElapsed }
    if interval < 60 { return strings.countdownImminent }
    let minutes = Int(interval / 60)
    let days = minutes / (24 * 60)
    let hours = (minutes % (24 * 60)) / 60
    let remainder = minutes % 60
    return strings.compactDuration(days: days, hours: hours, minutes: remainder)
  }

  /// VoiceOver / tooltip 用的完整句子，避免把 "1分内" 读成 "1分内后刷新"。
  static func spoken(_ text: String, strings: AppStrings = .current) -> String {
    strings.countdownSpoken(text)
  }
}

@MainActor struct CompactSectionHeader: View {
  let title: String
  let trailing: String?
  /// nil 表示跨 app 的合并分区，用中性色标记条。
  let app: AppKind?
  var height: CGFloat = CompactLayout.sectionHeaderHeight

  var body: some View {
    VStack(spacing: 0) {
      caption
      CompactHairline()
    }
  }

  private var caption: some View {
    let accent = app.map { ProviderTheme.color(for: $0) } ?? Color.primary
    return HStack(spacing: 7) {
      Rectangle()
        .fill(accent)
        .frame(width: 12, height: app == nil ? 1 : 3)
      Text(title)
        .font(.system(size: 10, weight: .semibold))
        .lineLimit(1)
      Spacer(minLength: 8)
      if let trailing {
        Text(trailing)
          .font(.system(size: 8, weight: .semibold, design: .monospaced))
          .foregroundStyle(.tertiary)
          .lineLimit(1)
      }
    }
    .padding(.horizontal, 11)
    // section header 概览与"全部"共用，同样跟随 viewport，不硬编码 420
    .frame(height: height)
    .frame(maxWidth: .infinity)
    .background(SummarySurface.raised)
  }
}

/// provider 名称 + 当前/缓存/错误状态 chip。
@MainActor struct CompactProviderHeader: View {
  let usage: ProviderUsage
  let staleError: UsageError?

  var body: some View {
    HStack(spacing: 5) {
      Text(usage.provider.name)
        .font(.system(size: 10, weight: .semibold))
        .lineLimit(1)
        .truncationMode(.middle)
        .help(usage.provider.name)
      Spacer(minLength: 2)
      if let chip {
        Text(chip.title)
          .font(.system(size: 7, weight: .bold, design: .monospaced))
          .foregroundStyle(chip.tint)
          .padding(.horizontal, 3)
          .frame(height: 12)
          .overlay(Rectangle().stroke(chip.tint.opacity(0.5), lineWidth: CompactLayout.hairline))
          .help(chip.help)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  private var chip: (title: String, tint: Color, help: String)? {
    if usage.status == .error, let error = usage.error {
      return (
        AppStrings.current.error, .orange, AppStrings.current.errorMessage(for: error)
      )
    }
    if let staleError {
      return (
        AppStrings.current.cached, .orange, AppStrings.current.errorMessage(for: staleError)
      )
    }
    if usage.provider.isCurrent {
      return (
        AppStrings.current.current, ProviderTheme.color(for: usage.provider.app),
        AppStrings.current.currentProvider
      )
    }
    return nil
  }
}

struct CompactHairline: View {
  var vertical = false

  var body: some View {
    Rectangle()
      .fill(Color.primary.opacity(0.14))
      .frame(
        width: vertical ? CompactLayout.hairline : nil,
        height: vertical ? nil : CompactLayout.hairline)
  }
}

struct DiscreteProgressBar: View {
  let fraction: Double?
  let tint: Color
  var segmentCount = CompactLayout.dailyBarSegments

  var body: some View {
    let fill = fraction.map { Int(ceil(min(max($0, 0), 1) * Double(segmentCount))) } ?? 0
    HStack(spacing: 2) {
      ForEach(0..<segmentCount, id: \.self) { index in
        Rectangle()
          .fill(index < fill ? tint : Color.primary.opacity(0.14))
      }
    }
    .frame(height: 5)
    .accessibilityHidden(true)
  }
}

struct CompactValue: View {
  private let text: String
  private let tint: Color
  private let width: CGFloat

  init(_ text: String, tint: Color, width: CGFloat) {
    self.text = text
    self.tint = tint
    self.width = width
  }

  var body: some View {
    Text(text)
      .font(.system(size: 9, weight: .medium, design: .monospaced))
      .foregroundStyle(tint)
      .lineLimit(1)
      .minimumScaleFactor(0.75)
      .frame(width: width, alignment: .trailing)
  }
}

/// 贯穿高度的纯品牌色块，内嵌真实 bundled template 品牌图。
/// Sub2API 只表示 OpenAI 来源，因此使用未加中转标记的原始 Blossom，不伪造中转品牌。
@MainActor struct ProviderBrandBay: View {
  let provider: ProviderDescriptor
  var iconSize: CGFloat = 21
  /// "全部"模式的 55pt bay 在图标下再放一个来源短码；概览的 34pt 色块不放。
  var caption: String?

  var body: some View {
    ZStack {
      ProviderTheme.color(for: brandCategory.app)
      VStack(spacing: 7) {
        brandIcon
        if let caption {
          Text(caption)
            .font(.system(size: 7, weight: .heavy, design: .monospaced))
            .tracking(0.6)
            .lineLimit(1)
        }
      }
      .foregroundStyle(.white)
    }
    .accessibilityHidden(true)
  }

  @ViewBuilder private var brandIcon: some View {
    if let image = MenuBarBrandIcon.image(for: brandCategory) {
      Image(nsImage: image)
        .renderingMode(.template)
        .resizable()
        .interpolation(.high)
        .aspectRatio(contentMode: .fit)
        .frame(width: iconSize, height: iconSize)
    } else {
      Image(systemName: MenuBarProviderSymbol.name(for: brandCategory))
        .font(.system(size: iconSize * 0.7, weight: .medium))
    }
  }

  var brandCategory: MenuBarProviderCategory {
    provider.kind == .sub2api
      ? MenuBarProviderCategory(app: .codex, kind: .officialSubscription)
      : MenuBarProviderCategory(app: provider.app, kind: provider.kind)
  }
}
