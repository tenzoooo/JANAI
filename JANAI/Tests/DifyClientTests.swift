//
//  DifyClientTests.swift
//  JANAI
//
//  Created by てんぞおおおお on 2025/08/10.
//
// Requires: None

import XCTest
@testable import JanAI

final class DifyClientTests: XCTestCase {
    /// Tests that `decodeDifyText` extracts `data.output_text` correctly.
    func testDecodeOutputText() throws {
        let json = "{" +
        "\"data\": { \"output_text\": \"Hello World\" }" +
        "}".data(using: .utf8)!
        let client = DifyClient(baseURL: "https://example.com",
                                endpointPath: "/dummy",
                                apiKey: "dummy",
                                appId: nil,
                                appUserAgent: nil,
                                httpClient: HTTPClient())
        let result = try client.decodeDifyText(data: json)
        XCTAssertEqual(result, "Hello World")
    }
    
    /// Tests that `decodeDifyText` falls back to `answer` when no `data.output_text` exists.
    func testDecodeAnswer() throws {
        let json = "{" +
        "\"answer\": \"Answer response\"" +
        "}".data(using: .utf8)!
        let client = DifyClient(baseURL: "https://example.com",
                                endpointPath: "/dummy",
                                apiKey: "dummy",
                                appId: nil,
                                appUserAgent: nil,
                                httpClient: HTTPClient())
        let result = try client.decodeDifyText(data: json)
        XCTAssertEqual(result, "Answer response")
    }
    
    /// Tests that `decodeDifyText` extracts from `messages` when other keys are absent.
    func testDecodeMessages() throws {
        let jsonString = "{" +
        "\"messages\": [ { \"content\": \"First message\" }, { \"content\": \"Second message\" } ]" +
        "}"
        let json = jsonString.data(using: .utf8)!
        let client = DifyClient(baseURL: "https://example.com",
                                endpointPath: "/dummy",
                                apiKey: "dummy",
                                appId: nil,
                                appUserAgent: nil,
                                httpClient: HTTPClient())
        let result = try client.decodeDifyText(data: json)
        XCTAssertEqual(result, "First message")
    }
    
    /// Tests that `decodeDifyText` throws when no known keys are present.
    func testDecodeFailure() throws {
        let json = "{" +
        "\"foo\": \"bar\"" +
        "}".data(using: .utf8)!
        let client = DifyClient(baseURL: "https://example.com",
                                endpointPath: "/dummy",
                                apiKey: "dummy",
                                appId: nil,
                                appUserAgent: nil,
                                httpClient: HTTPClient())
        XCTAssertThrowsError(try client.decodeDifyText(data: json)) { error in
            guard let appError = error as? AppError else {
                return XCTFail("Unexpected error type")
            }
            XCTAssertEqual(appError, .decodingFailed)
        }
    }
}
