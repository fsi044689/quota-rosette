import AppKit
import SwiftUI
import UsageCore

/// 品牌图标缺失时的回退符号。全部为 macOS 13 之前即存在的 SF Symbols：
/// terminal.fill / arrow.triangle.branch 自 macOS 11，staroflife.fill 自 macOS 10.15。
@MainActor enum MenuBarProviderSymbol {
  static let placeholder = "gauge"

  static func name(for category: MenuBarProviderCategory) -> String {
    switch (category.app, category.kind) {
    case (.codex, .officialSubscription): return "terminal.fill"
    case (.claude, .officialSubscription): return "staroflife.fill"
    case (_, .sub2api): return "arrow.triangle.branch"
    }
  }
}

/// 菜单栏中心的真实品牌图标，从 app bundle 的 Icons/ 子目录按需加载。
///
/// 资源是纯 alpha 的 template mask，isTemplate = true 后由 SwiftUI 的
/// foregroundStyle 统一着色，因此正常态跟随 provider 状态色、错误态跟随橙色。
/// swift test 下 Bundle.main 是 xctest runner，取不到资源时返回 nil 并回退 SF Symbols。
@MainActor enum MenuBarBrandIcon {
  /// 四个尺寸共同构成一张 16pt 的多分辨率图：16 = @1x，20 = @1.25x，32 = @2x，64 = @4x。
  /// 64px 是给 renderScale = 4 的离屏合成用的，避免把 32px 硬放大导致线条发虚。
  static let pixelSizes = [16, 20, 32, 64]
  static let pointSize: CGFloat = 16
  static let subdirectory = "Icons"

  /// 官方 provider 使用识别资产；Sub2API 使用项目自有的中立 relay 标记。
  static func resourceName(for category: MenuBarProviderCategory) -> String {
    switch (category.app, category.kind) {
    case (.codex, .officialSubscription): return "openai-blossom-template"
    case (.claude, .officialSubscription): return "claude-template"
    case (_, .sub2api): return "relay-template"
    }
  }

  static func fileNames(for category: MenuBarProviderCategory) -> [String] {
    let name = resourceName(for: category)
    return pixelSizes.map { "\(name)-\($0).png" }
  }

  private static var cache: [String: NSImage?] = [:]

  static func image(for category: MenuBarProviderCategory, in bundle: Bundle = .main) -> NSImage? {
    let name = resourceName(for: category)
    let key = "\(ObjectIdentifier(bundle).hashValue)/\(name)"
    if let cached = cache[key] { return cached }
    let image = load(name, from: bundle)
    cache[key] = image
    return image
  }

  private static func load(_ name: String, from bundle: Bundle) -> NSImage? {
    let reps = pixelSizes.compactMap { pixels -> NSImageRep? in
      guard
        let url = bundle.url(
          forResource: "\(name)-\(pixels)", withExtension: "png", subdirectory: subdirectory),
        let rep = NSImageRep(contentsOf: url)
      else { return nil }
      // 统一按 16pt 标定，让 AppKit 依据当前 backing scale 自行挑选最合适的 rep。
      rep.size = NSSize(width: pointSize, height: pointSize)
      return rep
    }
    guard !reps.isEmpty else { return nil }

    let image = NSImage(size: NSSize(width: pointSize, height: pointSize))
    image.addRepresentations(reps)
    image.isTemplate = true
    return image
  }
}

/// 菜单栏专用的进度弧配色。
///
/// 品牌绿 #10A37F 在透明菜单栏叠绿色壁纸时几乎与背景同化，因此菜单栏单独换一档明度：
/// 深色菜单栏提亮到 #2FDCA8，浅色菜单栏反向压深到 #0B8560。
/// 只作用于菜单栏圆环 —— ProviderTheme 与弹窗内的所有配色一概不动。
@MainActor enum MenuBarRingPalette {
  static let lowUsageGreenDark = Color(red: 47 / 255, green: 220 / 255, blue: 168 / 255)
  static let lowUsageGreenLight = Color(red: 11 / 255, green: 133 / 255, blue: 96 / 255)
  /// 阈值语义与 ProviderTheme.metricColor 完全一致：<70 品牌色、<90 橙、>=90 红。
  static let lowUsageThreshold: Double = 70

  static func progressColor(app: AppKind, utilization: Double?, colorScheme: ColorScheme) -> Color {
    let base = ProviderTheme.metricColor(for: app, percent: utilization)
    // 只替换 Codex 的低压品牌绿；Claude 低压仍用它自己的珊瑚色，橙/红阈值段一律沿用。
    guard app == .codex else { return base }
    if let utilization, utilization >= lowUsageThreshold { return base }
    return colorScheme == .dark ? lowUsageGreenDark : lowUsageGreenLight
  }
}

@MainActor enum MenuBarOrdinalFormatter {
  static func text(for ordinal: Int?) -> String {
    guard let ordinal else { return "" }
    return String(ordinal)
  }
}

/// 底槽形态。三者互斥，用来在不依赖颜色的前提下区分状态。
enum MenuBarRingTrack: Equatable {
  case solid
  /// 陈旧：虚线底槽。
  case dashed
  /// 无数据：3 点 / 9 点各断开一段的双半环。
  case halves
}

/// 进度层形态。满环就是干净的一整圈，没有任何顶帽、外凸或尖点。
enum MenuBarRingProgressStyle: Equatable {
  case none
  /// 0%：只在 12 点方向留一段起点刻度。
  case startTick
  case arc
  /// 错误：12 点方向开口的缺口环。
  case gapRing
}

/// 中心品牌图的着色档位。
enum MenuBarIconTone: Equatable {
  case normal
  case warning
  case muted
}

/// provider 状态 → 环的形状方案。纯值计算，便于单测逐状态锁定。
struct MenuBarRingPlan: Equatable {
  var track: MenuBarRingTrack
  var progress: MenuBarRingProgressStyle
  var fraction: Double
  var progressOpacity: Double
  var showsIsolation: Bool
  var iconTone: MenuBarIconTone

  /// 陈旧态保留上一次的百分比，只把底槽改成虚线并压暗进度弧。
  static let staleProgressOpacity: Double = 0.6

  /// 无数据：双半环 + 无进度 + 弱化图标；隔离层在这里不画，避免把「没有数据」画得像有数据。
  static let noData = MenuBarRingPlan(
    track: .halves, progress: .none, fraction: 0, progressOpacity: 1,
    showsIsolation: false, iconTone: .muted)

  /// 可重试的失败已由 UsageStore 兜底成「旧值 + isStale」，因此这里的 error 一定是非瞬时错误。
  @MainActor static func make(for provider: MenuBarProviderState?) -> MenuBarRingPlan {
    guard let provider else { return noData }
    guard provider.status == .ok else {
      return MenuBarRingPlan(
        track: .solid, progress: .gapRing, fraction: 1, progressOpacity: 1,
        showsIsolation: true, iconTone: .warning)
    }
    guard let utilization = provider.utilization else { return noData }

    let fraction = MenuBarUsageRing.clamp(utilization)
    return MenuBarRingPlan(
      track: provider.isStale ? .dashed : .solid,
      progress: fraction <= 0 ? .startTick : .arc,
      fraction: fraction,
      progressOpacity: provider.isStale ? staleProgressOpacity : 1,
      showsIsolation: true,
      iconTone: .normal)
  }
}

/// 用量圆环：底槽 + 中性隔离底描边 + 从 12 点顺时针推进的进度层。
/// lineCap 用 butt，保证 fraction 为 0 时不会留下端点圆点。
@MainActor struct MenuBarUsageRing: View {
  let fraction: Double
  let tint: Color
  var track: MenuBarRingTrack = .solid
  var progress: MenuBarRingProgressStyle = .arc
  var progressOpacity: Double = 1
  /// 中性隔离底描边的颜色；nil 表示不画。深色菜单栏用黑、浅色菜单栏用白。
  var isolation: Color?
  var diameter: CGFloat = MenuBarLabel.ringDiameter
  var lineWidth: CGFloat = MenuBarLabel.ringLineWidth

  /// 底槽不透明度。0.22 在真实菜单栏背景下几乎看不见，抬到 0.35 才能稳定分辨出环的存在。
  static let trackOpacity: Double = 0.35
  /// 陈旧底槽压暗一档，无数据底槽反而抬亮一点，让两种虚线形态自身也能分开。
  static let staleTrackScale: Double = 0.85
  static let noDataTrackScale: Double = 1.1
  /// 陈旧底槽虚线：沿环周各占 3%。
  static let staleDashFraction: Double = 0.03
  /// 无数据双半环：3 点 / 9 点各留 8% 开口。
  static let halvesGapFraction: Double = 0.08
  /// 错误缺口环：12 点方向留 16% 开口。
  static let errorGapFraction: Double = 0.16
  /// 0% 起点刻度：跨满描边厚度的一小段径向刻度。
  static let startTickWidth: CGFloat = 1.3
  static let startTickOpacity: Double = 0.95
  /// 隔离底描边：整圈垫在底槽与进度层之间，向外各扩 0.35pt，与壁纸无关。
  static let isolationInset: CGFloat = 0.35
  static let isolationOpacity: Double = 0.6

  static func isolationLineWidth(_ lineWidth: CGFloat = MenuBarLabel.ringLineWidth) -> CGFloat {
    lineWidth + 2 * isolationInset
  }

  /// 深色菜单栏垫黑、浅色菜单栏垫白：不猜壁纸，只跟随系统外观。
  static func isolationColor(for colorScheme: ColorScheme) -> Color {
    colorScheme == .dark ? .black : .white
  }

  /// utilization 语义为 0...100；缺值按 0 处理，越界一律 clamp 到 0...1。
  static func clamp(_ utilization: Double?) -> Double {
    guard let utilization else { return 0 }
    return min(max(utilization / 100, 0), 1)
  }

  /// 描边中心线周长，用来把「按比例」的虚线换算成点值。
  private var circumference: CGFloat { .pi * (diameter - lineWidth) }

  var body: some View {
    ZStack {
      trackLayer
      if let isolation {
        Circle()
          .stroke(
            isolation.opacity(Self.isolationOpacity),
            lineWidth: Self.isolationLineWidth(lineWidth))
      }
      progressLayer
    }
    .padding(lineWidth / 2)
    .frame(width: diameter, height: diameter)
  }

  @ViewBuilder
  private var trackLayer: some View {
    switch track {
    case .solid:
      Circle().stroke(Color.primary.opacity(Self.trackOpacity), lineWidth: lineWidth)
    case .dashed:
      let dash = circumference * Self.staleDashFraction
      Circle()
        .stroke(
          Color.primary.opacity(Self.trackOpacity * Self.staleTrackScale),
          style: StrokeStyle(lineWidth: lineWidth, dash: [dash, dash]))
    case .halves:
      // 同一段圆弧转 180° 复用一次，两个开口正好落在 3 点与 9 点。
      let inset = Self.halvesGapFraction / 2
      ForEach([-90.0, 90.0], id: \.self) { rotation in
        Circle()
          .trim(from: 0.25 + inset, to: 0.75 - inset)
          .stroke(
            Color.primary.opacity(Self.trackOpacity * Self.noDataTrackScale),
            style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt)
          )
          .rotationEffect(.degrees(rotation))
      }
    }
  }

  @ViewBuilder
  private var progressLayer: some View {
    switch progress {
    case .none:
      EmptyView()
    case .startTick:
      Rectangle()
        .fill(tint.opacity(Self.startTickOpacity))
        .frame(width: Self.startTickWidth, height: lineWidth)
        .offset(y: -(diameter - lineWidth) / 2)
    case .arc:
      arc(from: 0, to: fraction)
    case .gapRing:
      arc(from: Self.errorGapFraction / 2, to: 1 - Self.errorGapFraction / 2)
    }
  }

  private func arc(from start: Double, to end: Double) -> some View {
    Circle()
      .trim(from: start, to: end)
      .stroke(
        tint.opacity(progressOpacity),
        style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt)
      )
      .rotationEffect(.degrees(-90))
  }
}

/// 叠在圆环右下角的同类编号角标：固定 7x7pt 圆形，底衬 + 描边保证深浅背景都可读。
///
/// 外框尺寸恒定，两位数靠 minimumScaleFactor 缩进同一个圆里，绝不撑大角标；
/// 它始终以 overlay 形式挂在右下角，不参与 MenuBarLabel 的布局计算。
@MainActor struct MenuBarOrdinalBadge: View {
  let text: String

  var body: some View {
    Text(text)
      .font(.system(size: 8, weight: .semibold).monospacedDigit())
      .foregroundStyle(.primary)
      .lineLimit(1)
      .minimumScaleFactor(0.5)
      .frame(
        width: MenuBarLabel.badgeMinDiameter,
        height: MenuBarLabel.badgeMinDiameter
      )
      .background(
        Circle()
          .fill(Color(nsColor: .windowBackgroundColor))
          .overlay(Circle().stroke(Color.primary.opacity(0.45), lineWidth: 0.5))
      )
  }
}

/// 菜单栏 item 的完整视觉：底槽圆环 + 进度弧 + 中心品牌图标 + 右下角编号角标。
///
/// 单独抽出来是因为它必须能被 ImageRenderer 离屏合成 —— MenuBarExtra 的 label
/// 只保留 Image/Text 叶子节点，ZStack / Shape / overlay / frame 全部会被丢弃。
@MainActor struct MenuBarLabelContent: View {
  let provider: MenuBarProviderState?
  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    let ordinal = MenuBarOrdinalFormatter.text(for: provider?.ordinal)
    let plan = MenuBarRingPlan.make(for: provider)

    return ZStack {
      MenuBarUsageRing(
        fraction: plan.fraction,
        tint: ringTint,
        track: plan.track,
        progress: plan.progress,
        progressOpacity: plan.progressOpacity,
        isolation: plan.showsIsolation
          ? MenuBarUsageRing.isolationColor(for: colorScheme) : nil)
      centerIcon
        .foregroundStyle(symbolColor(for: plan.iconTone))
    }
    .frame(width: MenuBarLabel.totalWidth, height: MenuBarLabel.totalHeight)
    .overlay(alignment: .bottomTrailing) {
      if !ordinal.isEmpty {
        MenuBarOrdinalBadge(text: ordinal)
          .padding(.trailing, MenuBarLabel.badgeTrailingInset)
          .padding(.bottom, MenuBarLabel.badgeBottomInset)
      }
    }
  }

  @ViewBuilder
  private var centerIcon: some View {
    if let provider, let brand = MenuBarBrandIcon.image(for: provider.category) {
      Image(nsImage: brand)
        .renderingMode(.template)
        .resizable()
        .interpolation(.high)
        .aspectRatio(contentMode: .fit)
        .frame(width: MenuBarLabel.iconSize, height: MenuBarLabel.iconSize)
    } else {
      Image(systemName: symbolName)
        .font(.system(size: 9, weight: .medium))
        .frame(width: MenuBarLabel.iconSize, height: MenuBarLabel.iconSize)
    }
  }

  private var symbolName: String {
    guard let provider else { return MenuBarProviderSymbol.placeholder }
    return MenuBarProviderSymbol.name(for: provider.category)
  }

  /// 中心品牌图沿用菜单栏 template 的黑/白高对比视觉；
  /// provider 主题色与百分比阈值色全部交给外圈圆环表达，避免小图上的低对比彩色。
  private func symbolColor(for tone: MenuBarIconTone) -> Color {
    switch tone {
    case .normal: return .primary
    case .warning: return .orange
    case .muted: return .secondary
    }
  }

  private var ringTint: Color {
    guard let provider else { return .secondary }
    guard provider.status == .ok else { return .orange }
    guard provider.utilization != nil else { return .secondary }
    return MenuBarRingPalette.progressColor(
      app: provider.app, utilization: provider.utilization, colorScheme: colorScheme)
  }
}

/// 把 MenuBarLabelContent 离屏合成为一张固定尺寸位图。
///
/// MenuBarExtra 只会渲染 label 里的 Image/Text 叶子节点：直接交给它一个 ZStack
/// 会退化成「品牌图标 + 裸编号文字」横向排列，圆环和角标底衬全部消失。
/// 合成为单个 Image 后，菜单栏拿到的就是一个不可再拆的叶子节点。
///
/// 渲染是纯事件驱动的：只有 store 推出新的 provider 状态或外观切换才会重算，
/// 没有任何 TimelineView / Timer / 动画。
@MainActor enum MenuBarLabelRenderer {
  /// 位图按 @4x 光栅化（96x88px），再以 24x22pt 标定。
  /// 小图先在高分辨率下合成、再交给系统缩放显示，比直接放大 32px 资源清晰得多。
  static let renderScale: CGFloat = 4

  struct Key: Hashable {
    let id: String?
    let status: QueryStatus?
    let utilization: Int?
    let ordinal: Int?
    /// 陈旧态换的是底槽形态与进度弧不透明度，必须参与 key，否则会复用到「新鲜」的旧位图。
    let isStale: Bool
    let isDark: Bool
  }

  static func key(for provider: MenuBarProviderState?, colorScheme: ColorScheme) -> Key {
    Key(
      id: provider?.id,
      status: provider?.status,
      // 百分比只影响弧长，取整到 1% 即可，避免浮点抖动导致重复渲染
      utilization: provider?.utilization.map { Int(min(max($0, 0), 100).rounded()) },
      ordinal: provider?.ordinal,
      isStale: provider?.isStale ?? false,
      isDark: colorScheme == .dark
    )
  }

  /// 菜单栏始终跟随系统外观，因此以 NSApp.effectiveAppearance 为准；
  /// SwiftUI 的 colorScheme 环境值只用来在外观切换时触发一次重算。
  static func effectiveColorScheme(fallback: ColorScheme) -> ColorScheme {
    guard
      let match = NSApplication.shared.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua])
    else { return fallback }
    return match == .darkAqua ? .dark : .light
  }

  /// 状态维度从「状态 x 外观」扩到「状态 x 陈旧 x 外观」后上限相应放宽，
  /// 避免轮播叠加外观切换时频繁整清缓存。仍是有界的一次性清空，不引入 LRU 与常驻开销。
  static let cacheLimit = 48

  private static var cache: [Key: NSImage] = [:]

  static func image(for provider: MenuBarProviderState?, colorScheme: ColorScheme) -> NSImage {
    let key = key(for: provider, colorScheme: colorScheme)
    if let cached = cache[key] { return cached }
    let image = render(provider: provider, colorScheme: colorScheme)
    // 轮播只在少量 provider 之间循环，缓存超出上限直接清空即可，无需 LRU。
    if cache.count >= cacheLimit { cache.removeAll() }
    cache[key] = image
    return image
  }

  static func render(provider: MenuBarProviderState?, colorScheme: ColorScheme) -> NSImage {
    let size = NSSize(width: MenuBarLabel.totalWidth, height: MenuBarLabel.totalHeight)
    let renderer = ImageRenderer(
      content: MenuBarLabelContent(provider: provider)
        .environment(\.colorScheme, colorScheme)
    )
    renderer.scale = renderScale

    let image = NSImage(size: size)
    guard let cgImage = renderer.cgImage else { return image }
    let rep = NSBitmapImageRep(cgImage: cgImage)
    rep.size = size
    image.addRepresentation(rep)
    // 必须保持非 template：状态色（绿/橙/红）本身就是信息，不能被菜单栏抹成单色。
    image.isTemplate = false
    return image
  }
}

@MainActor struct MenuBarLabel: View {
  @ObservedObject var store: UsageStore
  @Environment(\.colorScheme) private var colorScheme

  static let ringDiameter: CGFloat = 20
  static let ringLineWidth: CGFloat = 2.5
  /// 环内直径为 20 - 2.5 = 17.5pt，14pt 图标两侧各留约 1.75pt 余量，不压住圆环。
  static let iconSize: CGFloat = 14
  /// 角标外框直径，固定值：一位/两位数都必须落在这个圆内。
  static let badgeMinDiameter: CGFloat = 9
  static let badgeTrailingInset: CGFloat = 0.5
  static let badgeBottomInset: CGFloat = 1

  /// 菜单栏 item 固定尺寸：角标是 overlay，不参与布局，因此轮播切换时宽度恒定。
  static let totalWidth: CGFloat = 24
  static let totalHeight: CGFloat = 22

  var body: some View {
    // MenuBarExtra labels must stay event-driven; self-updating time views cause continuous relayout.
    let provider = store.currentMenuBarProvider
    let text = Self.description(for: provider)

    let scheme = MenuBarLabelRenderer.effectiveColorScheme(fallback: colorScheme)

    return Image(nsImage: MenuBarLabelRenderer.image(for: provider, colorScheme: scheme))
      .help(text)
      .accessibilityLabel(Text(text))
      .onAppear { store.start() }
  }

  static func description(
    for provider: MenuBarProviderState?, strings: AppStrings = .current
  ) -> String {
    guard let provider else { return "QuotaRosette" }
    guard provider.status == .ok else {
      return strings.menuBarDescription(provider: provider.name, state: strings.queryFailed)
    }
    guard let utilization = provider.utilization else {
      return strings.menuBarDescription(provider: provider.name, state: strings.noUsage)
    }
    let percent = UsageFormat.percent(utilization)
    // 陈旧态展示的是上一次成功的旧值，必须在 tooltip 与无障碍朗读里说清楚。
    guard provider.isStale else { return "\(provider.name) · \(percent)" }
    return "\(provider.name) · \(percent) · \(strings.staleData)"
  }
}
