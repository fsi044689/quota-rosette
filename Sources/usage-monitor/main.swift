import Foundation
import UsageCore

private struct CLIErrorOutput: Encodable {
  let error: UsageError
}

@main
struct UsageMonitorCLI {
  static func main() async {
    do {
      let arguments = Array(CommandLine.arguments.dropFirst())
      if arguments.contains("--help") || arguments.contains("-h") {
        printHelp()
        return
      }

      let command = arguments.first ?? "usage"
      let databaseURL =
        try option("--db", in: arguments).map { URL(fileURLWithPath: $0) }
        ?? CCSwitchRepository.defaultDatabaseURL
      let monitor = UsageMonitor(repository: CCSwitchRepository(databaseURL: databaseURL))
      let encoder = JSONEncoder()
      encoder.dateEncodingStrategy = .iso8601
      encoder.outputFormatting =
        arguments.contains("--compact") ? [.sortedKeys] : [.prettyPrinted, .sortedKeys]

      let data: Data
      switch command {
      case "providers":
        data = try encoder.encode(monitor.providers())
      case "usage":
        data = try await encoder.encode(
          monitor.query(providerID: option("--provider", in: arguments)))
      default:
        throw UsageError(code: "invalid_command", message: "Unknown command: \(command)")
      }
      FileHandle.standardOutput.write(data)
      FileHandle.standardOutput.write(Data("\n".utf8))
    } catch let error as UsageError {
      writeError(error)
    } catch {
      writeError(UsageError(code: "unexpected_error", message: error.localizedDescription))
    }
  }

  private static func option(_ name: String, in arguments: [String]) throws -> String? {
    guard let index = arguments.firstIndex(of: name) else { return nil }
    let valueIndex = arguments.index(after: index)
    guard valueIndex < arguments.endIndex else {
      throw UsageError(code: "missing_option_value", message: "\(name) requires a value")
    }
    return arguments[valueIndex]
  }

  private static func writeError(_ error: UsageError) -> Never {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    let fallback = #"{"error":{"code":"encoding_failed"}}"#
    let data = (try? encoder.encode(CLIErrorOutput(error: error))) ?? Data(fallback.utf8)
    FileHandle.standardError.write(data)
    FileHandle.standardError.write(Data("\n".utf8))
    Foundation.exit(EXIT_FAILURE)
  }

  private static func printHelp() {
    print(
      """
      usage-monitor usage [--provider ID] [--db PATH] [--compact]
      usage-monitor providers [--db PATH] [--compact]

      Reads CC Switch providers and queries Codex official subscriptions,
      Codex Sub2API providers, and the current Claude official subscription.
      Credentials are never included in JSON output.
      """)
  }
}
