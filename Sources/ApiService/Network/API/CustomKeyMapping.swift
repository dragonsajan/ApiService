//
//  CustomKeyMapping.swift
//  Weather
//
//  Created by Sajan Kushwaha on 2/10/26.
//

import Foundation


/// Example
///
/// struct LoginRequest: RequestEncodable, CustomKeyMapping {
///    let email: String
///    let password: String
///    let rememberMe: Bool?
///
///    // Map Swift property names to API keys
///    static var keyMapping: [String: String] = [
///        "rememberMe": "remember_me"  // Swift camelCase → API snake_case
///    ]
///  }


// MARK: - CodingKey Support (Custom Key Names)
public protocol CustomKeyMapping {
    static var keyMapping: [String: String] { get }
}

public extension RequestEncodable where Self: CustomKeyMapping {
    func toParameters() -> [String: Any] {
        var parameters: [String: Any] = [:]
        let mirror = Mirror(reflecting: self)
        
        for child in mirror.children {
            guard let propertyName = child.label else { continue }
            
            // Use custom key if available, otherwise use property name
            let key = Self.keyMapping[propertyName] ?? propertyName
            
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
            guard let propertyName = child.label else { continue }
            
            // Use custom key if available, otherwise use property name
            let key = Self.keyMapping[propertyName] ?? propertyName
            
            if let value = unwrap(child.value) {
                let stringValue = String(describing: value)
                queryItems.append(URLQueryItem(name: key, value: stringValue))
            }
        }
        
        return queryItems
    }
    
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
