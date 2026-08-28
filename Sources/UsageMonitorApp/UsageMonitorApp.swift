import SwiftUI

/// 纯菜单栏 App：不创建任何独立窗口，弹窗完全由 MenuBarExtra 承载。
/// Info.plist 的 LSUIElement 已让进程以 accessory 身份运行，无需在代码里切换 activation policy。
@main
struct UsageMonitorMenuBarApp: App {
  @StateObject private var store = UsageStore()
  @StateObject private var launchAtLogin = LaunchAtLoginModel(
    service: SystemLaunchAtLoginService())

  var body: some Scene {
    MenuBarExtra {
      SummaryView(store: store, launchAtLogin: launchAtLogin)
    } label: {
      MenuBarLabel(store: store)
    }
    .menuBarExtraStyle(.window)
  }
}
