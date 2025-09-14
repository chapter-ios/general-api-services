//
//  File.swift
//  GeneralApiServices
//
//  Created by PhinCon on 15/08/25.
//

import Foundation

// MARK: - HTTP primitives

/// Supported HTTP verbs.
public enum CustomHTTPMethod: String {
    case GET, POST
}

/// Wraps the data + HTTPURLResponse together so we don’t lose status codes.
public struct HTTPResponse {
    public let data: Data
    public let response: HTTPURLResponse
}

// Common error cases for networking + decoding.
/// This keeps all networking errors in one predictable enum.
public enum APIError: Error {
    case invalidUrl
    case responseError(statusCode: Int, data: Data?)
    case decodingError(Error)
    case networkError(Error)
}

//MARK: Builder client

public struct URLSessionHTTPClient: HTTPClient {
    public init() {}
    public func send(_ request: URLRequest) async throws -> HTTPResponse {
        do {
            //start to call the api
            ///???
            #warning("need more explanation on this one")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResp = response as? HTTPURLResponse else {
                throw APIError.networkError(URLError(.badServerResponse))
            }
            return HTTPResponse(data: data, response: httpResp)
        } catch {
            throw APIError.networkError(error)
        }
    }
}

public struct YourRequestBuilder: RequestBuilding {
    public init() {}
    public func makeRequest<E : Endpoint>(from endpoint: E) throws -> URLRequest {
        //url and query
        
        var urlComp = URLComponents(
            url: endpoint.baseURL,
            resolvingAgainstBaseURL: false
        )
        urlComp?.path = endpoint.path
        
        #warning("understand how query works")
        if endpoint.query.isEmpty == false {
            urlComp?.queryItems = endpoint.query.map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        
        guard let url = urlComp?.url else { throw APIError.invalidUrl}
        
        var request = URLRequest(url: url)
        request.httpMethod = endpoint.method.rawValue
        
        var headers = endpoint.headers
        #warning("what is this")
        headers["Accept"] = endpoint.accept ?? headers["Accept"] ?? "application/json"
        
        if let body = endpoint.body {
            let encoder = JSONEncoder()
            request.httpBody = try encoder.encode(body)
            headers["Content-Type"] = endpoint.contentType ?? headers["Content-Type"] ?? "application/json"
        }
        
        request.allHTTPHeaderFields = headers
        return request
    }
}

//MARK: FInal boss, the generic api caller

public struct APIClientServices: ExecuteCall {
    private let httpClient: HTTPClient
    private let build: RequestBuilding
    
        #warning("avoid having default value/ or it is mandatory? ")
    public init(
        httpClient: HTTPClient,
        build: RequestBuilding
    ) {
        self.httpClient = httpClient
        self.build = build
    }
    
    public func execute<E: Endpoint>(endPoint: E) async throws -> E.Response {
        let request = try build.makeRequest(from: endPoint)
        let responses = try await httpClient.send(request)
        
        guard (200..<201).contains(responses.response.statusCode) else {
            throw APIError.responseError(statusCode: responses.response.statusCode, data: responses.data)
        }
        
        do {
            let decode = JSONDecoder()
            decode.keyDecodingStrategy = .convertFromSnakeCase
            return try decode.decode(E.Response.self, from: responses.data)
        } catch {
            throw APIError.decodingError(error)
        }
    }
}
