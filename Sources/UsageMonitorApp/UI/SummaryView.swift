import AppKit
import SwiftUI
import UsageCore

@MainActor struct SummaryView: View {
  @ObservedObject var store: UsageStore
  @ObservedObject var launchAtLogin: LaunchAtLoginModel
  private let strings = AppStrings.current
  @AppStorage("AIUsageMonitor.summaryMode") private var summaryMode: SummaryMode = .overview
  @AppStorage(SummaryPreferences.glassEffectKey) private var glassEffectEnabled =
    SummaryPreferences.glassEffectDefault
  @State private var scrollMetrics = SummaryScrollMetrics()
  @State private var legacyScrollContent = SummaryScrollContent()
  @State private var legacyScrollViewportHeight: CGFloat = 0
  fileprivate static let scrollSpace = "AIUsageMonitor.summaryScroll"

  var body: some View {
    let providers = store.displayedProviders
    let hasSourceWarning = store.sourceError != nil
    return VStack(spacing: 0) {
      header
      if let error = store.sourceError {
        SourceWarning(error: error, hasCachedData: store.snapshot != nil)
      }
      content
      footer
    }
    // MenuBarExtra(.window) 会无视 idealHeight/maxHeight，只按明确高度定尺，
    // 所以这里给死高度；内容超出时由中间的 ScrollView 滚动，而不是让窗口长高。
    .frame(
      width: SummaryWindowLayout.width,
      height: SummaryWindowLayout.preferredHeight(
        mode: summaryMode,
        officialCount: SummaryWindowLayout.count(providers, of: .officialSubscription),
        dailyCount: SummaryWindowLayout.count(providers, of: .sub2api),
        hasSourceWarning: hasSourceWarning,
        allContentHeight: SummaryWindowLayout.allContentHeight(providers) { id in
          store.staleError(for: id)
        })
    )
    .background(SummaryShellSurface(glassEnabled: glassEffectEnabled))
    .onAppear {
      launchAtLogin.refreshStatus()
      store.start()
      Task { await store.refresh(force: false) }
    }
  }

  private var header: some View {
    HStack(spacing: 8) {
      HStack(spacing: 7) {
        AppBrandLogoView()
        Text("QuotaRosette")
          .font(.system(size: 13, weight: .bold))
          .lineLimit(1)
        Text(strings.live)
          .font(.system(size: 7, weight: .black, design: .monospaced))
          .foregroundStyle(Color.green)
          .padding(.horizontal, 3)
          .frame(height: 12)
          .overlay(Rectangle().stroke(Color.green.opacity(0.55), lineWidth: 0.5))
      }
      .fixedSize(horizontal: true, vertical: false)
      Spacer(minLength: 2)
      modePicker
      RefreshButton(isRefreshing: store.isRefreshing) {
        Task { await store.refresh(force: true) }
      }
      providerMenu
      IconButton(systemName: "power", help: strings.quit) {
        NSApplication.shared.terminate(nil)
      }
    }
    .padding(.horizontal, 10)
    .frame(height: SummaryWindowLayout.headerHeight)
    .background(SummaryShellSurface(glassEnabled: glassEffectEnabled))
    .overlay(alignment: .bottom) { CompactHairline() }
  }

  /// 自定义 tab：选中项用下划线标记，位置固定，切换时不改变控件宽度。
  private var modePicker: some View {
    HStack(spacing: 0) {
      ForEach(SummaryMode.allCases, id: \.self) { mode in
        Button {
          summaryMode = mode
        } label: {
          Text(mode.title(strings: strings))
            .font(.system(size: 11, weight: summaryMode == mode ? .semibold : .regular))
            .foregroundStyle(summaryMode == mode ? Color.primary : Color.secondary)
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            .frame(width: 54, height: 26)
            .contentShape(Rectangle())
            .overlay(alignment: .bottom) {
              Rectangle()
                .fill(summaryMode == mode ? Color.primary : Color.clear)
                .frame(height: 2)
            }
        }
        .buttonStyle(.plain)
        // 选中态由底部下划线表达，系统焦点环没有产品语义
        .focusable(false)
        .help(mode == .overview ? strings.showOverview : strings.showAll)
        .accessibilityLabel(strings.modeAccessibility(mode.title(strings: strings)))
        .accessibilityAddTraits(summaryMode == mode ? .isSelected : [])
      }
    }
    .frame(width: 108, height: 28)
  }

  private var providerMenu: some View {
    Menu {
      if store.descriptors.isEmpty {
        Text(strings.noAvailableProviders)
      } else {
        Section("Codex") {
          providerToggles(for: .codex)
        }
        Section("Claude") {
          providerToggles(for: .claude)
        }
      }
      Section(strings.menuBarRotation) {
        Picker(
          strings.rotationInterval,
          selection: Binding(
            get: { store.menuBarRotationSeconds },
            set: { store.setMenuBarRotationSeconds($0) }
          )
        ) {
          Text(strings.seconds(3)).tag(3)
          Text(strings.seconds(5)).tag(5)
        }
      }
      Section(strings.appearance) {
        Toggle(strings.frostedGlass, isOn: $glassEffectEnabled)
      }
      Section(strings.startup) {
        LaunchAtLoginMenuContent(model: launchAtLogin)
      }
    } label: {
      Image(systemName: "line.3.horizontal.decrease.circle")
        .font(.system(size: 12, weight: .medium))
        .accessibilityLabel(strings.chooseProviders)
    }
    .menuStyle(.borderlessButton)
    .menuIndicator(.hidden)
    .frame(width: 22, height: 22)
    .foregroundStyle(.secondary)
    .help(strings.chooseProviders)
  }

  @ViewBuilder private func providerToggles(for app: AppKind) -> some View {
    ForEach(store.descriptors.filter { $0.app == app }, id: \.id) { descriptor in
      Toggle(
        descriptor.name,
        isOn: Binding(
          get: { store.isProviderEnabled(descriptor.id) },
          set: { store.setProviderEnabled(descriptor.id, enabled: $0) }
        )
      )
    }
  }

  @ViewBuilder private var content: some View {
    let providers = store.displayedProviders
    if providers.isEmpty {
      emptyState
    } else {
      let showsHints = SummaryWindowLayout.showsScrollHints(
        mode: summaryMode,
        allContentHeight: SummaryWindowLayout.allContentHeight(providers) { id in
          store.staleError(for: id)
        },
        hasSourceWarning: store.sourceError != nil)
      scrollArea(providers: providers)
        .frame(
          maxHeight: SummaryWindowLayout.maximumContentHeight(
            hasSourceWarning: store.sourceError != nil)
        )
        // 数据层始终实色，毛玻璃只留给外壳
        .background(SummarySurface.opaque)
        .overlay(alignment: .top) {
          if showsHints {
            SummaryScrollHint(edge: .top, isActive: scrollMetrics.canScrollUp)
              .padding(.top, 2)
              .allowsHitTesting(false)
          }
        }
        .overlay(alignment: .bottom) {
          if showsHints {
            SummaryScrollHint(edge: .bottom, isActive: scrollMetrics.canScrollDown)
              .padding(.bottom, 2)
              .allowsHitTesting(false)
          }
        }
    }
  }

  /// macOS 15 起直接读取系统 ScrollGeometry；旧系统才使用 preference 兼容路径。
  /// 两条路径都由滚动或布局事件驱动，没有 Timer 或持续动画。
  @ViewBuilder private func scrollArea(providers: [ProviderUsage]) -> some View {
    if #available(macOS 15.0, *) {
      ScrollView(.vertical, showsIndicators: false) {
        scrollContents(providers: providers)
      }
      .onScrollGeometryChange(
        for: SummaryScrollMetrics.self,
        of: { geometry in
          SummaryScrollMetrics(
            offset: geometry.visibleRect.minY,
            contentHeight: geometry.contentSize.height,
            viewportHeight: geometry.visibleRect.height)
        },
        action: { _, value in
          MainActor.assumeIsolated { scrollMetrics = value }
        })
    } else {
      ScrollView(.vertical, showsIndicators: false) {
        scrollContents(providers: providers)
          .background(
            GeometryReader { proxy in
              Color.clear.preference(
                key: SummaryScrollContentKey.self,
                value: SummaryScrollContent(
                  offset: -proxy.frame(in: .named(Self.scrollSpace)).minY,
                  height: proxy.size.height))
            })
      }
      .coordinateSpace(name: Self.scrollSpace)
      .background(
        GeometryReader { proxy in
          Color.clear.preference(key: SummaryScrollViewportKey.self, value: proxy.size.height)
        }
      )
      .onPreferenceChange(SummaryScrollContentKey.self) { value in
        MainActor.assumeIsolated {
          legacyScrollContent = value
          scrollMetrics = SummaryScrollMetrics(
            offset: value.offset, contentHeight: value.height,
            viewportHeight: legacyScrollViewportHeight)
        }
      }
      .onPreferenceChange(SummaryScrollViewportKey.self) { value in
        MainActor.assumeIsolated {
          legacyScrollViewportHeight = value
          scrollMetrics = SummaryScrollMetrics(
            offset: legacyScrollContent.offset, contentHeight: legacyScrollContent.height,
            viewportHeight: value)
        }
      }
    }
  }

  @ViewBuilder private func scrollContents(providers: [ProviderUsage]) -> some View {
    switch summaryMode {
    case .overview:
      CompactSummaryView(store: store)
    case .all:
      // "全部"模式的唯一分钟级时间源，逐行传给 UsageRow，避免每个 provider 各建一个。
      TimelineView(.periodic(from: .now, by: 60)) { context in
        fullContent(providers: providers, now: context.date)
      }
    }
  }

  private func fullContent(providers: [ProviderUsage], now: Date) -> some View {
    // Codex 组含官方订阅与同源的 Sub2API 中转，Claude 组只放 Claude，两组之间是 7pt 抬升带。
    let codex = SummaryWindowLayout.codexRail(providers)
    let claude = SummaryWindowLayout.claudeRail(providers)
    return VStack(alignment: .leading, spacing: 0) {
      group(
        title: strings.codexRails, app: .codex, note: strings.officialAndRelay, providers: codex,
        now: now)
      if !codex.isEmpty && !claude.isEmpty {
        SummarySurface.raised.frame(height: RailLayout.groupGap)
      }
      group(
        title: strings.claudeRails, app: .claude, note: "CC Switch", providers: claude, now: now)
    }
    .background(SummarySurface.opaque)
  }

  @ViewBuilder private func group(
    title: String, app: AppKind, note: String?, providers: [ProviderUsage], now: Date
  ) -> some View {
    if !providers.isEmpty {
      VStack(alignment: .leading, spacing: 0) {
        CompactSectionHeader(
          title: title, trailing: note, app: app, height: RailLayout.sectionHeaderHeight)
        ForEach(providers, id: \.provider.id) { usage in
          UsageRow(
            usage: usage, staleError: store.staleError(for: usage.provider.id), now: now)
        }
      }
    }
  }

  @ViewBuilder private var emptyState: some View {
    if store.snapshot == nil && store.isRefreshing {
      EmptyState(
        systemName: "arrow.triangle.2.circlepath", title: strings.fetchingUsage, message: nil)
    } else if store.snapshot == nil {
      EmptyState(systemName: "gauge", title: strings.noData, message: strings.clickRefresh)
    } else {
      EmptyState(
        systemName: "line.3.horizontal.decrease.circle", title: strings.noEnabledProviders,
        message: strings.chooseFromMenu)
    }
  }

  private var footer: some View {
    HStack(spacing: 8) {
      TimelineView(.periodic(from: .now, by: 30)) { context in
        Text(UsageFormat.updatedText(store.lastUpdated, now: context.date))
          .font(.caption)
          .foregroundStyle(.tertiary)
      }
      Spacer(minLength: 0)
      if store.isRefreshing {
        Text(strings.refreshing)
          .font(.caption)
          .foregroundStyle(.tertiary)
      }
    }
    .padding(.horizontal, 12)
    .frame(height: SummaryWindowLayout.footerHeight)
    .background(SummaryShellSurface(glassEnabled: glassEffectEnabled))
    .overlay(alignment: .top) { CompactHairline() }
  }
}

@MainActor
private struct LaunchAtLoginMenuContent: View {
  @ObservedObject var model: LaunchAtLoginModel
  private let strings = AppStrings.current

  var body: some View {
    Group {
      Toggle(
        strings.launchAtLogin,
        isOn: Binding(
          get: { model.isEnabled },
          set: { model.setEnabled($0) }
        )
      )
      .disabled(!model.canToggle)

      switch model.status {
      case .requiresApproval:
        Label(strings.launchAtLoginRequiresApproval, systemImage: "exclamationmark.triangle")
      case .notFound:
        Label(strings.launchAtLoginNotFound, systemImage: "info.circle")
      case .unknown:
        Label(strings.launchAtLoginUnknown, systemImage: "questionmark.circle")
      case .notRegistered, .enabled:
        EmptyView()
      }

      if model.canOpenSystemSettings {
        Button {
          model.openSystemSettingsLoginItems()
        } label: {
          Label(strings.openLoginItemsSettings, systemImage: "gear")
        }
      }

      if let failure = model.failure {
        Label(strings.launchAtLoginError(failure), systemImage: "exclamationmark.circle")
      }
    }
    .onAppear {
      model.refreshStatus()
    }
  }
}

@MainActor enum AppBrandLogo {
  static let resourceName = "QuotaRosette"
  static let resourceExtension = "icns"
  static let current = image(in: .main)

  static func image(in bundle: Bundle) -> NSImage? {
    image(
      at: bundle.url(forResource: resourceName, withExtension: resourceExtension))
  }

  static func image(at url: URL?) -> NSImage? {
    guard let url, let image = NSImage(contentsOf: url), image.isValid else { return nil }
    return image
  }
}

@MainActor struct AppBrandLogoView: View {
  var image = AppBrandLogo.current

  var body: some View {
    Group {
      if let image {
        Image(nsImage: image)
          .resizable()
          .interpolation(.high)
          .scaledToFit()
      } else {
        Image(systemName: "gauge")
          .resizable()
          .scaledToFit()
          .padding(4)
      }
    }
    .frame(width: 25, height: 25)
    .accessibilityHidden(true)
  }
}

/// 弹窗外观偏好的纯逻辑，便于离线测试默认值与降级判定。
enum SummaryPreferences {
  static let glassEffectKey = "AIUsageMonitor.glassEffectEnabled"
  static let glassEffectDefault = true

  /// 用户关掉开关，或系统开了"减弱透明度"，都退回不透明背景。
  static func usesFrostedMaterial(preferenceEnabled: Bool, reduceTransparency: Bool) -> Bool {
    preferenceEnabled && !reduceTransparency
  }
}

/// 数据层用的实色背景。品牌块、圆环、Sub2API 行一律走这里，不参与毛玻璃。
@MainActor enum SummarySurface {
  static var opaque: Color { Color(nsColor: .windowBackgroundColor) }

  static var raised: some View {
    ZStack {
      Color(nsColor: .windowBackgroundColor)
      Color.primary.opacity(0.045)
    }
  }
}

/// 只作用于外壳与命令栏的磨砂层，用系统 Material 实现。
/// 刻意不使用 macOS 26 的原生 glassEffect：它在 MenuBarExtra 的离屏 host 上会持续合成，
/// popover 关闭后仍占用 9–25% CPU（栈命中 GlassContainerCache 与 CA transaction），
/// 而系统 Material 是静态的，常驻性能优先。
/// 关闭开关或系统开启"减弱透明度"时退回不透明窗口色。
struct SummaryShellSurface: View {
  let glassEnabled: Bool
  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

  var body: some View {
    let frosted = SummaryPreferences.usesFrostedMaterial(
      preferenceEnabled: glassEnabled, reduceTransparency: reduceTransparency)
    Group {
      if frosted {
        Rectangle().fill(.ultraThinMaterial)
      } else {
        SummarySurface.opaque
      }
    }
  }
}

/// 弹窗尺寸的纯逻辑：只依赖 provider 数量与来源警告，可离线测试。
/// 每个 row 的高度都已经把自己的 1pt hairline 算在内，因此这里直接按行数累加。
@MainActor enum SummaryWindowLayout {
  static let width: CGFloat = 420

  /// 概览没有最小高度：窗口一路贴着自然内容走，只在 620pt 封顶，
  /// 超出部分交给内容 ScrollView 滚动。
  static let maximumHeight: CGFloat = 620

  // 窗口固定装饰（header/footer 的 hairline 用 overlay 画在自身高度内）
  static let headerHeight: CGFloat = 48
  static let footerHeight: CGFloat = 32
  static let sourceWarningHeight: CGFloat = 30
  static let emptyStateHeight: CGFloat = 124

  // 概览内容，逐项对应 CompactLayout
  static let sectionHeaderHeight: CGFloat = CompactLayout.sectionHeaderHeight
  static let officialRowHeight: CGFloat = CompactLayout.officialRowHeight
  static let officialGridBottomPadding: CGFloat = CompactLayout.officialGridBottomPadding
  static let dailyRowHeight: CGFloat = CompactLayout.dailyRowHeight
  static let hairline: CGFloat = CompactLayout.hairline

  static func count(_ providers: [ProviderUsage], of kind: ProviderKind) -> Int {
    providers.filter { $0.provider.kind == kind }.count
  }

  /// Codex 组：官方订阅在前，同源的 Sub2API 中转在后。
  static func codexRail(_ providers: [ProviderUsage]) -> [ProviderUsage] {
    let codex = providers.filter { $0.provider.app == .codex }
    return codex.filter { $0.provider.kind != .sub2api }
      + codex.filter { $0.provider.kind == .sub2api }
  }

  /// Claude 组只放 Claude，Claude Official 不会落进 Codex 组。
  static func claudeRail(_ providers: [ProviderUsage]) -> [ProviderUsage] {
    providers.filter { $0.provider.app == .claude }
  }

  static func allContentHeight(
    _ providers: [ProviderUsage], staleError: (String) -> UsageError?
  ) -> CGFloat {
    allContentHeight(
      codex: codexRail(providers).map {
        RailMetricModel.metrics(for: $0, staleError: staleError($0.provider.id))
      },
      claude: claudeRail(providers).map {
        RailMetricModel.metrics(for: $0, staleError: staleError($0.provider.id))
      })
  }

  /// "全部"模式也是 content-fit：每行按自身指标条数增高，超出 620 交给内容 ScrollView。
  static func allContentHeight(codex: [RailRowMetrics], claude: [RailRowMetrics]) -> CGFloat {
    var height: CGFloat = 0
    if !codex.isEmpty {
      height += RailLayout.sectionHeaderHeight + hairline + codex.reduce(0) { $0 + $1.height }
    }
    if !claude.isEmpty {
      if height > 0 { height += RailLayout.groupGap }
      height += RailLayout.sectionHeaderHeight + hairline + claude.reduce(0) { $0 + $1.height }
    }
    return height
  }

  static func chromeHeight(hasSourceWarning: Bool) -> CGFloat {
    headerHeight + footerHeight + (hasSourceWarning ? sourceWarningHeight : 0)
  }

  /// 官方订阅每两项一行。
  static func officialRows(_ count: Int) -> Int {
    guard count > 0 else { return 0 }
    let columns = CompactLayout.officialColumns
    return (count + columns - 1) / columns
  }

  static func overviewContentHeight(officialCount: Int, dailyCount: Int) -> CGFloat {
    var height: CGFloat = 0
    let rows = officialRows(officialCount)
    if rows > 0 {
      height +=
        sectionHeaderHeight + hairline + CGFloat(rows) * officialRowHeight
        + officialGridBottomPadding
    }
    if dailyCount > 0 {
      height += sectionHeaderHeight + hairline + CGFloat(dailyCount) * dailyRowHeight
    }
    return height
  }

  static func preferredHeight(
    mode: SummaryMode, officialCount: Int, dailyCount: Int, hasSourceWarning: Bool,
    allContentHeight: CGFloat = 0
  ) -> CGFloat {
    let chrome = chromeHeight(hasSourceWarning: hasSourceWarning)
    // 没有任何 provider 时只放一个空状态，不该撑成大窗口
    guard officialCount > 0 || dailyCount > 0 else {
      return min(chrome + emptyStateHeight, maximumHeight)
    }
    guard mode == .overview else { return min(chrome + allContentHeight, maximumHeight) }
    let content = overviewContentHeight(officialCount: officialCount, dailyCount: dailyCount)
    return min(chrome + content, maximumHeight)
  }

  /// 窗口撑满 620pt 时内容区能拿到的高度，即内容 ScrollView 的上限。
  static func maximumContentHeight(hasSourceWarning: Bool) -> CGFloat {
    maximumHeight - chromeHeight(hasSourceWarning: hasSourceWarning)
  }

  /// 无背景滚动箭头的稳定 footprint；作为 overlay，不参与内容区布局。
  static let scrollHintSize = CGSize(width: 20, height: 11)

  /// 只有"全部"模式、且内容确实超过最大内容高度时才显示方向箭头。
  static func showsScrollHints(
    mode: SummaryMode, allContentHeight: CGFloat, hasSourceWarning: Bool
  ) -> Bool {
    guard mode == .all else { return false }
    return allContentHeight > maximumContentHeight(hasSourceWarning: hasSourceWarning)
  }
}

/// ScrollView 内容的位置与高度，由命名坐标空间里的 GeometryReader 回报。
struct SummaryScrollContent: Equatable {
  var offset: CGFloat = 0
  var height: CGFloat = 0
}

struct SummaryScrollContentKey: PreferenceKey {
  static let defaultValue = SummaryScrollContent()

  static func reduce(value: inout SummaryScrollContent, nextValue: () -> SummaryScrollContent) {
    value = nextValue()
  }
}

struct SummaryScrollViewportKey: PreferenceKey {
  static let defaultValue: CGFloat = 0

  static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
    value = nextValue()
  }
}

/// 滚动方向判定的纯逻辑：只看内容高度、视口高度与当前偏移，可离线测试。
struct SummaryScrollMetrics: Equatable {
  var offset: CGFloat = 0
  var contentHeight: CGFloat = 0
  var viewportHeight: CGFloat = 0

  /// 浮点容差：半点以内的差异一律当作已经贴边，避免滚动惯性结束时箭头闪烁。
  static let epsilon: CGFloat = 0.5

  /// 可滚动的总距离；内容没超高时为 0。
  var scrollableDistance: CGFloat { max(0, contentHeight - viewportHeight) }

  var overflows: Bool { scrollableDistance > Self.epsilon }

  var canScrollUp: Bool { overflows && offset > Self.epsilon }

  var canScrollDown: Bool { overflows && offset < scrollableDistance - Self.epsilon }
}

/// 无背景的小 chevron，以 overlay 贴在内容区边缘，不插入容器或遮盖整行内容。
@MainActor struct SummaryScrollHint: View {
  let edge: VerticalEdge
  let isActive: Bool

  var body: some View {
    Image(systemName: edge == .top ? "chevron.compact.up" : "chevron.compact.down")
      .font(.system(size: 9, weight: .semibold))
      .foregroundStyle(.secondary)
      .opacity(isActive ? 1 : 0)
      .frame(
        width: SummaryWindowLayout.scrollHintSize.width,
        height: SummaryWindowLayout.scrollHintSize.height
      )
      .accessibilityHidden(true)
  }
}

struct IconButton: View {
  let systemName: String
  let help: String
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      Image(systemName: systemName)
        .font(.system(size: 12, weight: .medium))
        .frame(width: 22, height: 22)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .foregroundStyle(.secondary)
    .focusable(false)
    .help(help)
    .accessibilityLabel(help)
  }
}

struct RefreshButton: View {
  let isRefreshing: Bool
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      Image(systemName: "arrow.clockwise")
        .font(.system(size: 12, weight: .medium))
        .rotationEffect(.degrees(isRefreshing ? 360 : 0))
        .animation(
          isRefreshing ? .linear(duration: 0.9).repeatForever(autoreverses: false) : .default,
          value: isRefreshing
        )
        .frame(width: 22, height: 22)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .foregroundStyle(.secondary)
    .focusable(false)
    .help(isRefreshing ? AppStrings.current.refreshingEllipsis : AppStrings.current.refresh)
    .accessibilityLabel(AppStrings.current.refresh)
  }
}

struct SourceWarning: View {
  let error: UsageError
  let hasCachedData: Bool

  var body: some View {
    Label(
      AppStrings.current.sourceWarning(hasCachedData: hasCachedData),
      systemImage: "externaldrive.badge.exclamationmark"
    )
    .font(.caption)
    .foregroundStyle(.orange)
    .lineLimit(1)
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(.horizontal, 12)
    .frame(height: SummaryWindowLayout.sourceWarningHeight)
    .background(Color.orange.opacity(0.08))
    .overlay(alignment: .bottom) { CompactHairline() }
    .help(AppStrings.current.errorMessage(for: error))
  }
}

struct EmptyState: View {
  let systemName: String
  let title: String
  let message: String?

  var body: some View {
    VStack(spacing: 6) {
      Image(systemName: systemName)
        .font(.system(size: 20, weight: .light))
      Text(title)
        .font(.callout)
      if let message {
        Text(message)
          .font(.caption)
          .multilineTextAlignment(.center)
      }
    }
    .foregroundStyle(.secondary)
    .frame(maxWidth: .infinity)
    .padding(.vertical, 30)
  }
}
