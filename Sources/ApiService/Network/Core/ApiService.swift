//
//  AlamofireAPIClient.swift
//  Weather
//
//  Created by Sajan Kushwaha on 2/10/26.
//

import Foundation
import Alamofire

public final class ApiService: ApiServiceProtocol {
    private let baseURL: String
    private let session: Session
    private let tokenStorage: TokenStorageProtocol?
    
    public init(baseURL: String, tokenStorage: TokenStorageProtocol? = nil) {
        self.baseURL = baseURL
        self.tokenStorage = tokenStorage
        
        let configuration = URLSessionConfiguration.af.default
        configuration.timeoutIntervalForRequest = 30
        configuration.timeoutIntervalForResource = 60
        
        
        
        let monitors: [EventMonitor] = [NetworkLogger()]
        
        if let tokenStorage = tokenStorage {
            let interceptor = AuthenticationInterceptor(tokenStorage: tokenStorage)
            self.session = Session(configuration: configuration, interceptor: interceptor, eventMonitors: monitors)
        }
        else {
            self.session = Session(configuration: configuration,eventMonitors: monitors)
        }
        
    }
    
    public func request<T: Decodable>(_ endpoint: ApiEndpoint) async -> ApiResult<T> {
        // Step 1: Build URL with query items
        guard var urlComponents = URLComponents(string: baseURL + endpoint.path) else {
            return .failure(.network(.invalidURL))
        }
        
        // Step 2: Add query items from endpoint (automatically converted from queryRequest)
        if let queryItems = endpoint.queryItems, !queryItems.isEmpty {
            urlComponents.queryItems = queryItems
        }
        
        guard let url = urlComponents.url else {
            return .failure(.network(.invalidURL))
        }
        
        // Step 3: Convert HTTPMethod
        let afMethod = Alamofire.HTTPMethod(rawValue: endpoint.method.rawValue)
        
        // Step 4: Build headers from endpoint
        var afHeaders: HTTPHeaders?
        if let headers = endpoint.headers {
            afHeaders = HTTPHeaders(headers.map { HTTPHeader(name: $0.key, value: $0.value) })
        }
        
        // Step 5: Get parameters from endpoint (automatically converted from bodyRequest)
        let parameters = endpoint.parameters
        
        // Step 6: Make the request
        return await withCheckedContinuation { continuation in
            session.request(
                url,
                method: afMethod,
                parameters: parameters,
                encoding: endpoint.encoding,
                headers: afHeaders
            )
            .validate()
            .responseDecodable(of: T.self) { response in
                let result = self.handleResponse(response)
                continuation.resume(returning: result)
            }
        }
    }
    
    private func handleResponse<T: Decodable>(_ response: AFDataResponse<T>) -> ApiResult<T> {
        switch response.result {
        case .success(let value):
            return .success(value)
            
        case .failure(let error):
            // Handle URL errors
            if let urlError = error.underlyingError as? URLError {
                switch urlError.code {
                case .notConnectedToInternet, .networkConnectionLost:
                    return .failure(.network(.noInternet))
                case .timedOut:
                    return .failure(.network(.timeout))
                default:
                    break
                }
            }
            
            // Handle HTTP status codes
            if let statusCode = response.response?.statusCode {
                switch statusCode {
                case 401:
                    tokenStorage?.clearTokens()
                    NotificationCenter.default.post(name: .userUnauthorized, object: nil)
                    return .failure(.network(.unauthorized))
                    
                case 403:
                    NotificationCenter.default.post(name: .userForbidden, object: nil)
                    return .failure(.network(.forbidden))
                    
                case 404:
                    return .failure(.network(.notFound))
                    
                case 500...599:
                    return .failure(.network(.serverError(statusCode)))
                    
                default:
                    break
                }
            }
            
            // Handle decoding errors
            if error.isResponseSerializationError {
                return .failure(.network(.decodingFailed))
            }
            
            return .failure(.unknown)
        }
    }
}
