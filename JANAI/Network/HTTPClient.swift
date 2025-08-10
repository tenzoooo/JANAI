//
//  HTTPClient.swift
//  JANAI
//
//  Created by てんぞおおおお on 2025/08/10.
//

// Requires: None (uses configuration values from callers)

import Foundation

/// Shared error type used throughout the app to represent high–level error cases.
/// The localized descriptions are in Japanese to present user friendly messages.
public enum AppError: Error, LocalizedError, Equatable {
    case missingConfig(String)
    case invalidURL
    case invalidResponse
    case decodingFailed
    case httpStatus(Int)
    case network(Error)
    case unknown
    
    public var errorDescription: String? {
        switch self {
        case .missingConfig(let key):
            return "設定項目 \(key) が見つかりません。"
        case .invalidURL:
            return "URLが無効です。"
        case .invalidResponse:
            return "無効なレスポンスを受信しました。"
        case .decodingFailed:
            return "応答解析に失敗しました。"
        case .httpStatus(let code):
            return "サーバーエラー（ステータスコード \(code)）が発生しました。"
        case .network(let error):
            return error.localizedDescription
        case .unknown:
            return "不明なエラーが発生しました。"
        }
    }
}

/// Performs HTTP requests and handles retries for retryable status codes.
///
/// The client is intentionally minimal—external packages are avoided and
/// configuration such as timeout or retry count can be specified at init.
public struct HTTPClient {
    private let session: URLSession
    private let timeout: TimeInterval
    private let maxRetries: Int
    
    /// Creates a new HTTPClient.
    /// - Parameters:
    ///   - session: Session used to perform requests. Defaults to `.shared`.
    ///   - timeout: Request timeout in seconds.
    ///   - maxRetries: Maximum number of retries for 429/5xx responses.
    public init(session: URLSession = .shared, timeout: TimeInterval = 30.0, maxRetries: Int = 2) {
        self.session = session
        self.timeout = timeout
        self.maxRetries = maxRetries
    }
    
    /// Sends a URLRequest and returns the raw data and HTTP response.
    ///
    /// If the server returns a 429 or 5xx status code the request will be retried
    /// up to `maxRetries` times using exponential backoff.
    /// - Parameter request: The request to perform.
    /// - Returns: The received data and HTTP response.
    public func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        var attempt = 0
        var delay: UInt64 = 1_000_000_000 // 1 second in nanoseconds
        var request = request
        request.timeoutInterval = timeout
        
        while true {
            do {
                let (data, response) = try await session.data(for: request)
                guard let httpResponse = response as? HTTPURLResponse else {
                    throw AppError.invalidResponse
                }
                // If status code indicates the server is busy or there's a server error,
                // retry according to the policy.
                if (httpResponse.statusCode == 429 || (500...599).contains(httpResponse.statusCode)) && attempt < maxRetries {
                    attempt += 1
                    try await Task.sleep(nanoseconds: delay)
                    delay *= 2
                    continue
                }
                // For non-successful responses, throw an error so callers can handle it.
                if !(200...299).contains(httpResponse.statusCode) {
                    throw AppError.httpStatus(httpResponse.statusCode)
                }
                return (data, httpResponse)
            } catch {
                // Retry network errors up to the maximum number of retries.
                if attempt < maxRetries {
                    attempt += 1
                    try await Task.sleep(nanoseconds: delay)
                    delay *= 2
                    continue
                } else {
                    throw AppError.network(error)
                }
            }
        }
    }
}
