import Foundation

struct HTTPResponse: Sendable {
  let statusCode: Int
  let data: Data
}

protocol HTTPClient: Sendable {
  func send(_ request: URLRequest) async throws -> HTTPResponse
}

struct URLSessionHTTPClient: HTTPClient, Sendable {
  func send(_ request: URLRequest) async throws -> HTTPResponse {
    let (data, response) = try await URLSession.shared.data(for: request)
    guard let http = response as? HTTPURLResponse else {
      throw UsageError(
        code: "invalid_http_response", message: "The server did not return an HTTP response",
        transient: true)
    }
    return HTTPResponse(statusCode: http.statusCode, data: data)
  }
}

func requestFailure(_ error: Error) -> UsageError {
  if let error = error as? UsageError { return error }
  return UsageError(code: "network_error", message: error.localizedDescription, transient: true)
}

func responseError(statusCode: Int, service: String) -> UsageError {
  let authenticationFailure = statusCode == 401 || statusCode == 403
  return UsageError(
    code: authenticationFailure ? "credentials_expired" : "http_error",
    message: authenticationFailure
      ? "\(service) rejected the CC Switch credential (HTTP \(statusCode)); sign in again through CC Switch."
      : "\(service) returned HTTP \(statusCode).",
    transient: statusCode == 408 || statusCode == 429 || statusCode >= 500
  )
}
