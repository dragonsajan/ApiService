//
//  ApiError.swift
//  Weather
//
//  Created by Sajan Kushwaha on 2/5/26.
//

import Foundation

public enum ApiResult<T> {
    case success(T)
    case failure(ApiError)
}

public enum HTTPMethod: String {
    case get = "GET"
    case post = "POST"
    case put = "PUT"
    case delete = "DELETE"
}


public enum NetworkError: Error {
    case noInternet
    case timeout
    case unauthorized // 401
    case forbidden // 403
    case notFound // 404
    case serverError(Int)
    case decodingFailed
    case invalidURL
    case tokenExpired
    case refreshTokenExpired
}

public enum ApiError: Error {
    case network(NetworkError)
    case auth(AuthError)
    case error(Error)
    case unknown
    
    var message: String {
        switch self {
        case .network(let error):
            switch error {
            case .noInternet:
                return "No internet connection"
            case .unauthorized:
                return "Please log in again"
            case .forbidden:
                return "Access denied"
            case .tokenExpired:
                return "Session expired"
            default:
                return error.localizedDescription
            }
        case .auth(let error):
            return error.message
            
        case .error(let error):
            return error.localizedDescription
            
        case .unknown:
            return "Something went wrong"
        }
    }
}

public enum AuthError: Error {
    case tokenNotFound
    case refreshFailed
    case logoutRequired
    
    var message: String {
        switch self {
        case .tokenNotFound:
            return "Authentication required"
        case .refreshFailed:
            return "Session expired. Please log in again"
        case .logoutRequired:
            return "Please log in again"
        }
    }
}
