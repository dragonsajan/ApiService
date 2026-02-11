//
//  TokenManager.swift
//  Weather
//
//  Created by Sajan Kushwaha on 2/10/26.
//

import Foundation

public protocol TokenStorageProtocol {
    func getAccessToken() -> String?
    func getRefreshToken() -> String?
    func saveTokens(accessToken: String, refreshToken: String)
    func clearTokens()
}

final class KeychainTokenStorage: TokenStorageProtocol {
    private let accessTokenKey = "access_token"
    private let refreshTokenKey = "refresh_token"
    
    func getAccessToken() -> String? {
        KeychainHelper.read(key: accessTokenKey)
    }
    
    func getRefreshToken() -> String? {
        KeychainHelper.read(key: refreshTokenKey)
    }
    
    func saveTokens(accessToken: String, refreshToken: String) {
        KeychainHelper.save(key: accessTokenKey, value: accessToken)
        KeychainHelper.save(key: refreshTokenKey, value: refreshToken)
    }
    
    func clearTokens() {
        KeychainHelper.delete(key: accessTokenKey)
        KeychainHelper.delete(key: refreshTokenKey)
    }
}

