//
//  MockURLProtocol.swift
//  DemoApp
//
//  Created by yang on 2026/5/16.
//

import Foundation

/// Custom URLProtocol that intercepts requests to mock.example.com
/// and returns predefined JSON responses from MockRouter.
@MainActor
final class MockURLProtocol: URLProtocol {

    // MARK: - Registration

    /// Register this protocol class with the URL loading system.
    /// Called once during app launch (e.g. from SceneDelegate).
    static func register() {
        URLProtocol.registerClass(MockURLProtocol.self)
    }

    // MARK: - URLProtocol Overrides

    override class func canInit(with request: URLRequest) -> Bool {
        return request.url?.host == "mock.example.com"
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        return request
    }

    private var pendingTask: Task<Void, Never>?

    override func startLoading() {
        guard let response = MockRouter.shared.match(request) else {
            // Return a clear 404 JSON error for unmatched routes.
            let errorJSON = """
            {"code":-1,"message":"No mock route registered for \(request.httpMethod ?? "UNKNOWN") \(request.url?.absoluteString ?? "unknown")","data":null}
            """.data(using: .utf8) ?? Data()

            let httpResponse = HTTPURLResponse(
                url: request.url ?? URL(string: "https://mock.example.com")!,
                statusCode: 404,
                httpVersion: "HTTP/1.1",
                headerFields: ["Content-Type": "application/json"]
            )!

            client?.urlProtocol(self, didReceive: httpResponse, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: errorJSON)
            client?.urlProtocolDidFinishLoading(self)
            return
        }

        if response.delay > 0 {
            let task = Task { [weak self] in
                do {
                    try await Task.sleep(nanoseconds: UInt64(response.delay * 1_000_000_000))
                    if Task.isCancelled { return }
                    await MainActor.run {
                        self?.sendResponse(response)
                    }
                } catch {
                    // Task was cancelled; silently exit.
                }
            }
            pendingTask = task
        } else {
            sendResponse(response)
        }
    }

    override func stopLoading() {
        pendingTask?.cancel()
        pendingTask = nil
    }

    // MARK: - Private

    private func sendResponse(_ response: MockResponse) {
        let httpResponse = HTTPURLResponse(
            url: request.url ?? URL(string: "https://mock.example.com")!,
            statusCode: 200,
            httpVersion: "HTTP/1.1",
            headerFields: ["Content-Type": "application/json"]
        )!

        client?.urlProtocol(self, didReceive: httpResponse, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: response.jsonData)
        client?.urlProtocolDidFinishLoading(self)
    }
}
