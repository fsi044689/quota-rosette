import Foundation

public struct UsageMonitor: Sendable {
  public let repository: CCSwitchRepository
  private let http: any HTTPClient
  private let claudeCredentialStore: any ClaudeCredentialLoading

  public init(repository: CCSwitchRepository = CCSwitchRepository()) {
    self.repository = repository
    self.http = URLSessionHTTPClient()
    self.claudeCredentialStore = ClaudeCredentialStore()
  }

  init(
    repository: CCSwitchRepository,
    http: any HTTPClient,
    claudeCredentialStore: any ClaudeCredentialLoading
  ) {
    self.repository = repository
    self.http = http
    self.claudeCredentialStore = claudeCredentialStore
  }

  public func providers() throws -> [ProviderDescriptor] {
    try repository.providers()
  }

  public func query(providerID: String? = nil) async throws -> UsageSnapshot {
    let targets = try repository.loadTargets().filter { target in
      providerID == nil || target.descriptor.id == providerID
    }
    if let providerID, targets.isEmpty {
      throw UsageError(
        code: "provider_not_found", message: "No monitored CC Switch provider has id \(providerID)")
    }

    let codex = CodexOfficialUsageClient(http: http)
    let sub2api = Sub2APIUsageClient(http: http)
    let claude = ClaudeOfficialUsageClient(http: http, credentialStore: claudeCredentialStore)

    let usages = await withTaskGroup(of: ProviderUsage.self, returning: [ProviderUsage].self) {
      group in
      for target in targets {
        group.addTask {
          switch target {
          case .codexOfficial(let provider, let credential):
            await codex.query(provider: provider, credential: credential)
          case .codexSub2API(let provider, let credential):
            await sub2api.query(provider: provider, credential: credential)
          case .claudeOfficial(let provider):
            await claude.query(provider: provider)
          }
        }
      }
      var values: [ProviderUsage] = []
      for await usage in group { values.append(usage) }
      return values.sorted {
        if $0.provider.app != $1.provider.app {
          return $0.provider.app.rawValue < $1.provider.app.rawValue
        }
        return $0.provider.name.localizedStandardCompare($1.provider.name) == .orderedAscending
      }
    }
    return UsageSnapshot(providers: usages)
  }
}
