//
//  Endpoint.swift
//  Weather
//
//  Created by Sajan Kushwaha on 2/10/26.
//

import Foundation
import Alamofire

public protocol ApiEndpoint {
    var path: String { get }
    var method: HTTPMethod { get }
    
    var headers: [String: String]? { get }
    var queryRequest: RequestEncodable? { get }
    var bodyRequest: RequestEncodable? { get }
    
    var queryItems: [URLQueryItem]? { get }
    var parameters: [String: Any]? { get }
    
    var encoding: ParameterEncoding { get }
}

public extension ApiEndpoint {
    var headers: [String: String]? { ["Content-Type": "application/json"] }
    var method: HTTPMethod { .get }
    var queryRequest: RequestEncodable? { nil }
    var bodyRequest: RequestEncodable? { nil }
    var encoding: ParameterEncoding { JSONEncoding.default }
    
    var queryItems: [URLQueryItem]? { queryRequest?.toQueryItems() }
        
    var parameters: [String: Any]? { bodyRequest?.toParameters() }
}
