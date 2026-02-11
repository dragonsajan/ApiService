//
//  AuthInterceptor.swift
//  Weather
//
//  Created by Sajan Kushwaha on 2/10/26.
//

import Foundation
import Alamofire

final class AuthenticationInterceptor: RequestInterceptor {
    private let tokenStorage: TokenStorageProtocol
    private let retryLimit = 3
    private var retriesCount: [String: Int] = [:]
    
    init(tokenStorage: TokenStorageProtocol) {
        self.tokenStorage = tokenStorage
    }
    
    // Add Bearer token to every request
    func adapt(_ urlRequest: URLRequest, for session: Session, completion: @escaping (Swift.Result<URLRequest, Error>) -> Void) {
        var urlRequest = urlRequest
        
        if let token = tokenStorage.getAccessToken() {
            urlRequest.headers.add(.authorization(bearerToken: token))
        }
        
        completion(.success(urlRequest))
    }
    
    // Handle 401 - retry with refresh token
    func retry(_ request: Request, for session: Session, dueTo error: Error, completion: @escaping (RetryResult) -> Void) {
        guard let response = request.task?.response as? HTTPURLResponse else {
            completion(.doNotRetryWithError(error))
            return
        }
        
        // Get request identifier for retry tracking
        let requestIdentifier = request.id.uuidString
        
        // Check retry limit
        let currentRetries = retriesCount[requestIdentifier, default: 0]
        guard currentRetries < retryLimit else {
            retriesCount.removeValue(forKey: requestIdentifier)
            completion(.doNotRetryWithError(NetworkError.unauthorized))
            return
        }
        
        // 401 - Try to refresh token
        if response.statusCode == 401 {
            refreshToken { [weak self] result in
                guard let self = self else { return }
                
                switch result {
                case .success:
                    // Increment retry count
                    self.retriesCount[requestIdentifier] = currentRetries + 1
                    completion(.retry)
                    
                case .failure(let error):
                    // Clear retry count
                    self.retriesCount.removeValue(forKey: requestIdentifier)
                    
                    // Clear tokens
                    self.tokenStorage.clearTokens()
                    
                    // Notify app about unauthorized state
                    NotificationCenter.default.post(name: .userUnauthorized, object: nil)
                    
                    completion(.doNotRetryWithError(error))
                }
            }
            return
        }
        
        // 403 - Forbidden, no retry
        if response.statusCode == 403 {
            NotificationCenter.default.post(
                name: .userForbidden,
                object: nil,
                userInfo: ["path": request.request?.url?.path ?? ""]
            )
            completion(.doNotRetryWithError(NetworkError.forbidden))
            return
        }
        
        // Other status codes - don't retry
        completion(.doNotRetryWithError(error))
    }
    
    private func refreshToken(completion: @escaping (Swift.Result<Void, Error>) -> Void) {
        guard let refreshToken = tokenStorage.getRefreshToken() else {
            completion(.failure(AuthError.tokenNotFound))
            return
        }
        
        // Use your base URL from config
        guard let url = URL(string: "https://api.example.com/auth/refresh") else {
            completion(.failure(NetworkError.invalidURL))
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = HTTPMethod.post.rawValue
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = ["refresh_token": refreshToken]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            // Handle network errors
            if let error = error {
                let nsError = error as NSError
                if nsError.domain == NSURLErrorDomain {
                    switch nsError.code {
                    case NSURLErrorNotConnectedToInternet, NSURLErrorNetworkConnectionLost:
                        completion(.failure(NetworkError.noInternet))
                    case NSURLErrorTimedOut:
                        completion(.failure(NetworkError.timeout))
                    default:
                        completion(.failure(AuthError.refreshFailed))
                    }
                } else {
                    completion(.failure(AuthError.refreshFailed))
                }
                return
            }
            
            // Validate response
            guard let httpResponse = response as? HTTPURLResponse else {
                completion(.failure(AuthError.refreshFailed))
                return
            }
            
            // Handle different status codes
            switch httpResponse.statusCode {
            case 200:
                guard let data = data,
                      let json = try? JSONSerialization.jsonObject(with: data) as? [String: String],
                      let newAccessToken = json["access_token"],
                      let newRefreshToken = json["refresh_token"] else {
                    completion(.failure(NetworkError.decodingFailed))
                    return
                }
                
                self?.tokenStorage.saveTokens(accessToken: newAccessToken, refreshToken: newRefreshToken)
                completion(.success(()))
                
            case 401:
                completion(.failure(NetworkError.tokenExpired))
                
            case 403:
                completion(.failure(NetworkError.refreshTokenExpired))
                
            case 404:
                completion(.failure(NetworkError.notFound))
                
            case 500...599:
                completion(.failure(NetworkError.serverError(httpResponse.statusCode)))
                
            default:
                completion(.failure(AuthError.refreshFailed))
            }
        }.resume()
    }
}

extension Notification.Name {
    static let userUnauthorized = Notification.Name("userUnauthorized")
    static let userForbidden = Notification.Name("userForbidden")
}
