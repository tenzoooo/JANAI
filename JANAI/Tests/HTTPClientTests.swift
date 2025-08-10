//
//  HTTPClientTests.swift
//  JANAI
//
//  Created by てんぞおおおお on 2025/08/10.
//
// Requires: None

import XCTest
@testable import JanAI

/// A URL protocol used to intercept requests and return mocked responses.
final class MockURLProtocol: URLProtocol {
    /// Closure that handles an incoming request. It should return a tuple of response and data.
    static var requestHandler: ((URLRequest) throws -> (HTTPURLResponse, Data))?
    
    override class func canInit(with request: URLRequest) -> Bool {
        return true
    }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        return request
    }
    override func startLoading() {
        guard let handler = MockURLProtocol.requestHandler else {
            fatalError("No handler set")
        }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }
    override func stopLoading() {}
}

final class HTTPClientTests: XCTestCase {
    /// Tests that a successful response is returned without retries.
    func testSendSuccess() async throws {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        let session = URLSession(configuration: config)
        let client = HTTPClient(session: session, timeout: 5.0, maxRetries: 0)
        let expectation = expectation(description: "Request handled")
        MockURLProtocol.requestHandler = { request in
            expectation.fulfill()
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            let data = Data("OK".utf8)
            return (response, data)
        }
        var request = URLRequest(url: URL(string: "https://example.com")!)
        request.httpMethod = "GET"
        let (data, response) = try await client.send(request)
        XCTAssertEqual(String(data: data, encoding: .utf8), "OK")
        XCTAssertEqual(response.statusCode, 200)
        await waitForExpectations(timeout: 1.0)
    }
    
    /// Tests that the client retries once when a 5xx status code is received.
    func testSendRetriesOnServerError() async throws {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        let session = URLSession(configuration: config)
        let client = HTTPClient(session: session, timeout: 5.0, maxRetries: 1)
        var attempt = 0
        MockURLProtocol.requestHandler = { request in
            attempt += 1
            if attempt == 1 {
                let response = HTTPURLResponse(url: request.url!, statusCode: 500, httpVersion: nil, headerFields: nil)!
                return (response, Data())
            } else {
                let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
                let data = Data("Recovered".utf8)
                return (response, data)
            }
        }
        let request = URLRequest(url: URL(string: "https://example.com")!)
        let (data, response) = try await client.send(request)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertEqual(String(data: data, encoding: .utf8), "Recovered")
        XCTAssertEqual(attempt, 2)
    }
}
