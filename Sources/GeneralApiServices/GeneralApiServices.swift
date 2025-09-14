// The Swift Programming Language
// https://docs.swift.org/swift-book

import Foundation

public enum HTTPMethod: String { case GET, POST }

public enum APIErrorState: Error {
    case invalidUrl
    case responseError(statusCode: Int)
    case decodingError(Error)
    case networkError(Error)
    
    public var message: String {
        switch self {
        case .invalidUrl:
            return "Invalid URL"
        case .responseError(let code):
            return "Server error (\(code))"
        case .decodingError:
            return "Something went wrong while reading data"
        case .networkError(let err):
            return "Network issue: \(err.localizedDescription)"
        }
    }
}
public protocol PerformAPIRequests: Sendable {
    func getRequest<T: Decodable>(
        _ type: T.Type,
        url: String,
        headers: [String:String]
    )
    async throws -> T
    
    func postRequest<T: Decodable>(
        _ type: T.Type,
        bodyData: Data,
        url: String,
        headers: [String:String]
    )
    async throws -> T
}

struct URLSessionAPIClient: PerformAPIRequests, Sendable {
    func getRequest<T: Decodable>(
        _ type: T.Type,
        url: String,
        headers: [String:String] = [:]
    )
    async throws -> T {
        try await perform(type, url: url, bodyData: nil, headers: headers)
    }
    
    func postRequest<T: Decodable>(
        _ type: T.Type,
        bodyData: Data,
        url: String,
        headers: [String:String] = [:]
    )
    async throws -> T {
        try await perform(
            type,
            url: url,
            method: .POST,
            bodyData: bodyData,
            headers: headers
        )
    }
    
    func perform<T:Decodable>(
        _ type: T.Type,
        url: String,
        method: HTTPMethod = .GET,
        bodyData: Data?,
        headers: [String: String] = [:]
    ) async throws -> T {
        
        guard let url = URL(string: url) else {
            throw APIErrorState.invalidUrl
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.allHTTPHeaderFields = headers
        
        // We generally expect JSON back
        if request.value(forHTTPHeaderField: "Accept") == nil {
            request.setValue("application/json", forHTTPHeaderField: "Accept")
        }
        
        // Only set Content-Type when sending a body
        if let bodyData {
            request.httpBody = bodyData
            if request.value(forHTTPHeaderField: "Content-Type") == nil {
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            }
        }
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse,
                  (200..<300).contains(httpResponse.statusCode)
            else {
                let code = (response as? HTTPURLResponse)?.statusCode ?? -1
                print("responseError: ", code)
                throw APIErrorState.responseError(statusCode: code)
            }
            
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            
            do {
                return try decoder.decode(T.self, from: data)
            } catch {
                print("decodingError: ", error)
                throw APIErrorState.decodingError(error)
            }
        } catch {
            print("Network error:", error)
            throw APIErrorState.networkError(error)
        }
    }
}

//Sendable to make sure this is ready to hop to main actor
public struct ApiClient: Sendable {
    
    private let performingApi: PerformAPIRequests
    
    public init() {
        self.performingApi = URLSessionAPIClient()
    }
    
    init(performingApi: PerformAPIRequests) {
        self.performingApi = performingApi
    }
    
    public func getRequests<T: Decodable>(
        type: T.Type,
        url: String,
        headers: [String:String] = [:]
    ) async throws -> T {
            try await self.performingApi.getRequest(
                type,
                url: url,
                headers: headers)
    }
    
    public func postRequest<T: Decodable>(
        type: T.Type,
        bodyData: Data,
        url: String,
        headers: [String:String] = [:]
    ) async throws -> T {
        try await self.performingApi.postRequest(
            type,
            bodyData: bodyData,
            url: url,
            headers: headers
        )
    }

}
