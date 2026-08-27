import Foundation

public enum AppKind: String, Codable, Sendable { case codex, claude }
public enum ProviderKind: String, Codable, Sendable {
  case officialSubscription = "official_subscription"
  case sub2api
}
public enum QueryStatus: String, Codable, Sendable { case ok, error }

public struct UsageError: Codable, Error, Sendable, Equatable {
  public let code: String
  public let message: String
  public let transient: Bool

  public init(code: String, message: String, transient: Bool = false) {
    self.code = code
    self.message = message
    self.transient = transient
  }
}

public struct ProviderDescriptor: Codable, Sendable, Equatable {
  public let id: String
  public let name: String
  public let app: AppKind
  public let kind: ProviderKind
  public let isCurrent: Bool

  public init(id: String, name: String, app: AppKind, kind: ProviderKind, isCurrent: Bool) {
    self.id = id
    self.name = name
    self.app = app
    self.kind = kind
    self.isCurrent = isCurrent
  }
}

public struct UsageWindow: Codable, Sendable, Equatable {
  public let name: String
  public let utilization: Double
  public let resetsAt: String?
  public let windowSeconds: Int?

  public init(name: String, utilization: Double, resetsAt: String?, windowSeconds: Int? = nil) {
    self.name = name
    self.utilization = utilization
    self.resetsAt = resetsAt
    self.windowSeconds = windowSeconds
  }
}

public struct Balance: Codable, Sendable, Equatable {
  public let total: Double?
  public let used: Double?
  public let remaining: Double?
  public let unit: String?

  public init(
    total: Double? = nil, used: Double? = nil, remaining: Double? = nil, unit: String? = nil
  ) {
    self.total = total
    self.used = used
    self.remaining = remaining
    self.unit = unit
  }
}

public struct ExtraUsage: Codable, Sendable, Equatable {
  public let isEnabled: Bool
  public let monthlyLimit: Double?
  public let usedCredits: Double?
  public let utilization: Double?
  public let currency: String?
}

public struct TokenUsage: Codable, Sendable, Equatable {
  public let requests: Int?
  public let inputTokens: Int?
  public let outputTokens: Int?
  public let cacheReadTokens: Int?
  public let cacheCreationTokens: Int?
  public let totalTokens: Int?
  public let cost: Double?
  public let actualCost: Double?
}

public struct DailyUsage: Codable, Sendable, Equatable {
  public let date: String
  public let requests: Int?
  public let inputTokens: Int?
  public let outputTokens: Int?
  public let cacheReadTokens: Int?
  public let cacheWriteTokens: Int?
  public let totalTokens: Int?
  public let cost: Double?
  public let actualCost: Double?
}

public struct ModelUsage: Codable, Sendable, Equatable {
  public let model: String
  public let requests: Int?
  public let inputTokens: Int?
  public let outputTokens: Int?
  public let cacheReadTokens: Int?
  public let cacheCreationTokens: Int?
  public let totalTokens: Int?
  public let cost: Double?
  public let actualCost: Double?
}

public struct SubscriptionLimits: Codable, Sendable, Equatable {
  public let dailyUsageUSD: Double?
  public let dailyLimitUSD: Double?
  public let weeklyUsageUSD: Double?
  public let weeklyLimitUSD: Double?
  public let monthlyUsageUSD: Double?
  public let monthlyLimitUSD: Double?
  public let weeklyWindowStart: String?
  public let expiresAt: String?
}

public struct Sub2APIDetails: Codable, Sendable, Equatable {
  public let mode: String?
  public let isValid: Bool?
  public let subscription: SubscriptionLimits?
  public let today: TokenUsage?
  public let total: TokenUsage?
  public let dailyUsage: [DailyUsage]
  public let modelStats: [ModelUsage]
  public let averageDurationMs: Double?
  public let rpm: Int?
  public let tpm: Int?
}

public struct OfficialDetails: Codable, Sendable, Equatable {
  public let planType: String?
  public let allowed: Bool?
  public let limitReached: Bool?
  public let creditBalance: String?
  public let hasCredits: Bool?
  public let unlimitedCredits: Bool?
  public let resetCreditsAvailable: Int?
}

public struct ProviderUsage: Codable, Sendable, Equatable {
  public let provider: ProviderDescriptor
  public let status: QueryStatus
  public let queriedAt: Date
  public let planName: String?
  public let windows: [UsageWindow]
  public let balance: Balance?
  public let extraUsage: ExtraUsage?
  public let official: OfficialDetails?
  public let sub2api: Sub2APIDetails?
  public let error: UsageError?

  public init(
    provider: ProviderDescriptor,
    status: QueryStatus,
    queriedAt: Date = Date(),
    planName: String? = nil,
    windows: [UsageWindow] = [],
    balance: Balance? = nil,
    extraUsage: ExtraUsage? = nil,
    official: OfficialDetails? = nil,
    sub2api: Sub2APIDetails? = nil,
    error: UsageError? = nil
  ) {
    self.provider = provider
    self.status = status
    self.queriedAt = queriedAt
    self.planName = planName
    self.windows = windows
    self.balance = balance
    self.extraUsage = extraUsage
    self.official = official
    self.sub2api = sub2api
    self.error = error
  }

  public static func failure(provider: ProviderDescriptor, error: UsageError) -> ProviderUsage {
    ProviderUsage(provider: provider, status: .error, error: error)
  }
}

public struct UsageSnapshot: Codable, Sendable, Equatable {
  public let generatedAt: Date
  public let providers: [ProviderUsage]

  public init(generatedAt: Date = Date(), providers: [ProviderUsage]) {
    self.generatedAt = generatedAt
    self.providers = providers
  }
}
