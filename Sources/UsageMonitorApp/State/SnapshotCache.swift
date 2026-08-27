import Foundation
import UsageCore

struct SnapshotCache {
  private let fileManager: FileManager
  private let fileURL: URL

  init(fileManager: FileManager = .default, fileURL: URL? = nil) {
    self.fileManager = fileManager
    self.fileURL =
      fileURL
      ?? fileManager.homeDirectoryForCurrentUser
      .appendingPathComponent("Library/Application Support/AIUsageMonitor", isDirectory: true)
      .appendingPathComponent("snapshot.json", isDirectory: false)
  }

  func load() -> UsageSnapshot? {
    guard (try? secureExistingItems()) != nil else { return nil }
    guard let data = try? Data(contentsOf: fileURL) else { return nil }
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    return try? decoder.decode(UsageSnapshot.self, from: data)
  }

  func save(_ snapshot: UsageSnapshot) throws {
    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .iso8601
    encoder.outputFormatting = [.sortedKeys]
    let data = try encoder.encode(snapshot)

    let directoryURL = fileURL.deletingLastPathComponent()
    try fileManager.createDirectory(
      at: directoryURL,
      withIntermediateDirectories: true,
      attributes: [.posixPermissions: 0o700]
    )
    try fileManager.setAttributes(
      [.posixPermissions: 0o700], ofItemAtPath: directoryURL.path)
    try data.write(to: fileURL, options: .atomic)
    try secureExistingItems()
  }

  private func secureExistingItems() throws {
    let directoryURL = fileURL.deletingLastPathComponent()
    if fileManager.fileExists(atPath: directoryURL.path) {
      try fileManager.setAttributes(
        [.posixPermissions: 0o700], ofItemAtPath: directoryURL.path)
    }
    if fileManager.fileExists(atPath: fileURL.path) {
      try fileManager.setAttributes(
        [.posixPermissions: 0o600], ofItemAtPath: fileURL.path)
    }
  }
}
