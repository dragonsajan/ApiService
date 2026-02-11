//
//  RequestEncoder.swift
//  Weather
//
//  Created by Sajan Kushwaha on 2/10/26.
//

import Foundation


// MARK: - RequestEncodable Protocol
public protocol RequestEncodable {
    func toParameters() -> [String: Any]
    func toQueryItems() -> [URLQueryItem]
}

// MARK: - Default Implementation using Mirror
public extension RequestEncodable {
    
    func toParameters() -> [String: Any] {
        var parameters: [String: Any] = [:]
        let mirror = Mirror(reflecting: self)
        
        for child in mirror.children {
            guard let key = child.label else { continue }
            
            // Skip nil values
            if let value = unwrap(child.value) {
                parameters[key] = value
            }
        }
        
        return parameters
    }
    
    func toQueryItems() -> [URLQueryItem] {
        
        var queryItems: [URLQueryItem] = []
        let mirror = Mirror(reflecting: self)
        
        for child in mirror.children {
            guard let key = child.label else { continue }
            
            // Skip nil values
            if let value = unwrap(child.value) {
                let stringValue = String(describing: value)
                queryItems.append(URLQueryItem(name: key, value: stringValue))
            }
        }
        
        return queryItems
    }
    
    // Helper to unwrap optionals
    private func unwrap(_ any: Any) -> Any? {
        
        let mirror = Mirror(reflecting: any)
        if mirror.displayStyle != .optional {
            return any
        }
        
        if mirror.children.isEmpty {
            return nil
        }
        
        return mirror.children.first?.value
    }
}

