//
//  File.swift
//  GeneralApiServices
//
//  Created by PhinCon on 15/08/25.
//

import Foundation

//handle api request without body, e.g GET method
public struct EmptyBody: Encodable { public init() {}}

/// Describes an API endpoint.
/// Instead of passing raw strings around, we define endpoints as structs.
/// Makes them type-safe and self-documenting.
public protocol Endpoint {
    associatedtype Response: Decodable
    associatedtype Body: Encodable = EmptyBody
    
    var baseURL: URL { get }
    var path: String { get }
    var method: CustomHTTPMethod { get }
    var headers: [String:String] { get }
    var query: [String:String?] { get }
    var body: Body? { get }
    var contentType: String? { get }
    var accept: String? { get }
}

//add placeholder for a non-mandatory data
public extension Endpoint {
    var headers: [String:String] { [:] }
    var query: [String:String?] { [:] }
    var body: Body? { nil }
    var accept: String? { "application/json" }
    var contentType: String? { "application/json" }
}

// MARK: - Abstractions

public protocol HTTPClient {
    func send(_ request: URLRequest) async throws -> HTTPResponse
}

// Builds URLRequests from higher-level endpoint descriptions.
/// Lets you centralize query param building, default headers, etc.
public protocol RequestBuilding {
    func makeRequest<E: Endpoint>(
        from endpoint: E
    ) throws -> URLRequest
}

public protocol ExecuteCall {
    func execute<E: Endpoint>(endPoint: E) async throws -> E.Response
}
