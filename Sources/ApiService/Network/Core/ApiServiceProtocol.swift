//
//  ApiClient.swift
//  Weather
//
//  Created by Sajan Kushwaha on 2/10/26.
//

import Foundation

public protocol ApiServiceProtocol {
    func request<T: Decodable>(_ endpoint: ApiEndpoint) async -> ApiResult<T>
}
