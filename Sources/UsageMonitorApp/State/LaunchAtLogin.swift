import Combine
import ServiceManagement

enum LaunchAtLoginStatus: Equatable, Sendable {
  case notRegistered
  case enabled
  case requiresApproval
  case notFound
  case unknown
}

enum LaunchAtLoginFailure: Equatable, Sendable {
  case registration
  case unregistration
}

@MainActor
protocol LaunchAtLoginServicing: AnyObject {
  var status: LaunchAtLoginStatus { get }

  func register() throws
  func unregister() throws
  func openSystemSettingsLoginItems()
}

@MainActor
final class SystemLaunchAtLoginService: LaunchAtLoginServicing {
  private let service: SMAppService

  init(service: SMAppService = .mainApp) {
    self.service = service
  }

  var status: LaunchAtLoginStatus {
    switch service.status {
    case .notRegistered: return .notRegistered
    case .enabled: return .enabled
    case .requiresApproval: return .requiresApproval
    case .notFound: return .notFound
    @unknown default: return .unknown
    }
  }

  func register() throws {
    try service.register()
  }

  func unregister() throws {
    try service.unregister()
  }

  func openSystemSettingsLoginItems() {
    SMAppService.openSystemSettingsLoginItems()
  }
}

@MainActor
final class LaunchAtLoginModel: ObservableObject {
  @Published private(set) var status: LaunchAtLoginStatus
  @Published private(set) var failure: LaunchAtLoginFailure?

  private let service: any LaunchAtLoginServicing

  init(service: any LaunchAtLoginServicing) {
    self.service = service
    self.status = service.status
    self.failure = nil
  }

  var isEnabled: Bool {
    status == .enabled || status == .requiresApproval
  }

  var canToggle: Bool {
    status == .notRegistered || status == .enabled || status == .requiresApproval
      || status == .notFound
  }

  var canOpenSystemSettings: Bool {
    status == .requiresApproval || status == .notFound || status == .unknown
  }

  func refreshStatus() {
    failure = nil
    status = service.status
  }

  func setEnabled(_ shouldEnable: Bool) {
    failure = nil
    status = service.status

    if shouldEnable {
      guard status == .notRegistered || status == .notFound else { return }
      do {
        try service.register()
      } catch {
        status = service.status
        if status != .enabled, status != .requiresApproval { failure = .registration }
        return
      }
    } else {
      guard status == .enabled || status == .requiresApproval else { return }
      do {
        try service.unregister()
      } catch {
        status = service.status
        if status != .notRegistered { failure = .unregistration }
        return
      }
    }

    status = service.status
  }

  func openSystemSettingsLoginItems() {
    service.openSystemSettingsLoginItems()
  }
}
