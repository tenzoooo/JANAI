//
//  AppEnvironment.swift
//  JANAI
//
//  Created by てんぞおおおお on 2025/08/10.
//
// Requires: DIFY_API_BASE_URL, DIFY_ENDPOINT_PATH, DIFY_API_KEY, DIFY_APP_ID, APP_USER_AGENT

import Foundation
import SwiftUI

/// Provides access to configuration values stored in `Environment.plist`.
/// Reads keys in a type‐safe manner and returns optionals. Missing keys
/// should be handled by callers rather than causing a fatal error.
struct EnvironmentConfig {
    private let values: [String: Any]
    
    init() {
        if let url = Bundle.main.url(forResource: "Environment", withExtension: "plist"),
           let data = try? Data(contentsOf: url),
           let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any] {
            values = plist
        } else {
            values = [:]
        }
    }
    
    /// Returns a string for the given key if present, otherwise `nil`.
    func string(forKey key: String) -> String? {
        return values[key] as? String
    }
}

/// Application environment that wires together shared services.
/// It reads configuration values from `Environment.plist` and instantiates
/// clients for networking and calling Dify.
@MainActor
final class AppEnvironment: ObservableObject {
    /// HTTP client used to perform network requests.
    let httpClient: HTTPClient
    
    /// Client responsible for communicating with the Dify backend.
    let difyClient: DifyClient
    
    init() {
        let config = EnvironmentConfig()
        let baseURL = config.string(forKey: "DIFY_API_BASE_URL") ?? ""
        let endpointPath = config.string(forKey: "DIFY_ENDPOINT_PATH") ?? ""
        let apiKey = config.string(forKey: "DIFY_API_KEY") ?? ""
        let appId = config.string(forKey: "DIFY_APP_ID")
        let userAgent = config.string(forKey: "APP_USER_AGENT")
        // Initialize clients
        self.httpClient = HTTPClient()
        self.difyClient = DifyClient(baseURL: baseURL,
                                     endpointPath: endpointPath,
                                     apiKey: apiKey,
                                     appId: appId,
                                     appUserAgent: userAgent,
                                     httpClient: httpClient)
    }
}
