//
//  DifyClient.swift
//  JANAI
//
//  Created by てんぞおおおお on 2025/08/10.
//
// Requires: DIFY_API_BASE_URL, DIFY_ENDPOINT_PATH, DIFY_API_KEY, DIFY_APP_ID, APP_USER_AGENT

import Foundation
import os

/// A client responsible for communicating with the Dify backend.
/// It constructs requests according to the specified contract and extracts
/// responses by checking multiple possible keys.
public final class DifyClient {
    private let baseURL: String
    private let endpointPath: String
    private let apiKey: String
    private let appId: String?
    private let userAgent: String?
    private let httpClient: HTTPClient
    private let logger = Logger(subsystem: "com.example.JanAI", category: "DifyClient")
    
    /// Creates a new Dify client.
    /// - Parameters:
    ///   - baseURL: Base URL of the Dify API (e.g. https://api.example.com).
    ///   - endpointPath: Endpoint path appended to the base URL (e.g. /workflows/run).
    ///   - apiKey: API key used for authentication.
    ///   - appId: Optional app ID for workflow endpoints.
    ///   - appUserAgent: Optional custom User-Agent header.
    ///   - httpClient: HTTPClient used to perform requests.
    public init(baseURL: String,
                endpointPath: String,
                apiKey: String,
                appId: String?,
                appUserAgent: String?,
                httpClient: HTTPClient) {
        self.baseURL = baseURL
        self.endpointPath = endpointPath
        self.apiKey = apiKey
        self.appId = appId
        self.userAgent = appUserAgent
        self.httpClient = httpClient
    }
    
    /// Sends a request for a JAN code without a custom query.
    /// This uses a fixed prompt on the server side to summarise product information.
    /// - Parameter jan: The JAN code to send.
    /// - Returns: Extracted text response from Dify.
    public func sendJAN(jan: String) async throws -> String {
        try await sendQuery(jan: jan, query: nil)
    }
    
    /// Sends a request for a JAN code with an optional user query.
    /// - Parameters:
    ///   - jan: The JAN code to send.
    ///   - query: Optional user question appended to the request.
    /// - Returns: Extracted text response from Dify.
    public func sendQuery(jan: String, query: String?) async throws -> String {
        // Validate configuration
        guard !baseURL.isEmpty else { throw AppError.missingConfig("DIFY_API_BASE_URL") }
        guard !endpointPath.isEmpty else { throw AppError.missingConfig("DIFY_ENDPOINT_PATH") }
        guard !apiKey.isEmpty else { throw AppError.missingConfig("DIFY_API_KEY") }
        // Build full URL
        let trimmedBase = baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let trimmedPath = endpointPath.hasPrefix("/") ? String(endpointPath.dropFirst()) : endpointPath
        let urlString = "\(trimmedBase)/\(trimmedPath)"
        guard let url = URL(string: urlString) else { throw AppError.invalidURL }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        if let ua = userAgent, !ua.isEmpty {
            request.setValue(ua, forHTTPHeaderField: "User-Agent")
        }
        // Construct body
        var payload: [String: Any] = [:]
        var inputs: [String: String] = [:]
        inputs["JANコード"] = jan
        payload["inputs"] = inputs
        payload["response_mode"] = "blocking"
        if let query = query, !query.isEmpty {
            payload["query"] = query
        }
        if let appId = appId, !appId.isEmpty {
            payload["app_id"] = appId
        }
        // Generate a per-request unique user identifier
        payload["user"] = UUID().uuidString
        // Encode payload
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: payload, options: [])
        } catch {
            throw AppError.decodingFailed
        }
        // Send request using HTTP client
        let (data, _) = try await httpClient.send(request)
        // Decode and extract text
        return try decodeDifyText(data: data)
    }
    
    /// Decodes a Dify response and extracts the most appropriate textual answer.
    /// The method checks several different fields in priority order:
    /// 1. `data.output_text`
    /// 2. `answer`
    /// 3. `message` or the first element in `messages[].content`
    /// 4. `result`
    /// - Parameter data: Raw response data from the server.
    /// - Returns: Extracted string if found.
    /// - Throws: `AppError.decodingFailed` when no extractable field exists.
    public func decodeDifyText(data: Data) throws -> String {
        guard let jsonObject = try? JSONSerialization.jsonObject(with: data, options: []) as? [String: Any] else {
            logger.error("JSON parsing failed: \(String(data: data, encoding: .utf8) ?? \"<non-utf8>\")")
                         throw AppError.decodingFailed
        }
        // 1) data.output_text
        if let dataDict = jsonObject["data"] as? [String: Any],
           let output = dataDict["output_text"] as? String, !output.isEmpty {
            return output
        }
        // 2) answer
        if let answer = jsonObject["answer"] as? String, !answer.isEmpty {
            return answer
        }
        // 3) message or messages[].content
        if let message = jsonObject["message"] as? String, !message.isEmpty {
            return message
        }
        if let messages = jsonObject["messages"] as? [[String: Any]] {
            for msg in messages {
                if let content = msg["content"] as? String, !content.isEmpty {
                    return content
                }
            }
        }
        // 4) result
        if let result = jsonObject["result"] as? String, !result.isEmpty {
            return result
        }
        // If nothing matched, log the entire JSON for debugging.
        if let raw = String(data: data, encoding: .utf8) {
            logger.error("Unrecognized response structure: \(raw)")
        }
        throw AppError.decodingFailed
    }
}


