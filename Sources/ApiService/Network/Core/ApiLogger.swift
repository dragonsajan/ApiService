//
//  ApiLogger.swift
//  Weather
//
//  Created by Sajan Kushwaha on 2/10/26.
//

import Foundation
import Alamofire

// ✅ FIX: Add Sendable conformance
public enum LogLevel: Sendable {
    case none
    case minimal    // Just URL and status
    case detailed   // + headers and body size
    case verbose    // + full body content
}

public final class NetworkLogger: EventMonitor {
    // ✅ Use nonisolated(unsafe) for static mutable state
    public nonisolated(unsafe) static var logLevel: LogLevel = .none
    
    public let queue = DispatchQueue(label: "com.weather.networklogger")
    
    // Logs when request starts
    public func requestDidResume(_ request: Request) {
        #if DEBUG
        let currentLogLevel = Self.logLevel
        guard currentLogLevel != .none else { return }
        guard let urlRequest = request.request else { return }
        
        let url = urlRequest.url?.absoluteString ?? "Unknown"
        let method = urlRequest.httpMethod ?? "GET"
        
        switch currentLogLevel {
        case .none:
            break
            
        case .minimal:
            print("🚀 \(method) \(url)")
            
        case .detailed:
            print("\n🚀 ============ REQUEST ============")
            print("📍 \(method) \(url)")
            if let headers = urlRequest.allHTTPHeaderFields, !headers.isEmpty {
                print("📋 Headers: \(headers.count) items")
            }
            if let body = urlRequest.httpBody {
                print("📦 Body Size: \(body.count) bytes")
            }
            print("===================================\n")
            
        case .verbose:
            logRequestVerbose(urlRequest: urlRequest)
        }
        #endif
    }
    
    // Detailed request logging - COPYABLE FORMAT
    private func logRequestVerbose(urlRequest: URLRequest) {
        var logString = ""
        
        logString += "\n" + String(repeating: "=",count: 60) + "\n"
        logString += "🚀 REQUEST\n"
        logString += String(repeating: "=",count: 60) + "\n\n"
        
        // Method and URL
        logString += "Method: \(urlRequest.httpMethod ?? "GET")\n"
        logString += "URL: \(urlRequest.url?.absoluteString ?? "Unknown")\n\n"
        
        // Headers
        if let headers = urlRequest.allHTTPHeaderFields, !headers.isEmpty {
            logString += "Headers:\n"
            logString += String(repeating: "-",count: 60) + "\n"
            let sortedHeaders = headers.sorted { $0.key < $1.key }
            sortedHeaders.forEach {
                logString += "\($0.key): \($0.value)\n"
            }
            logString += "\n"
        }
        
        // Query Parameters
        if let url = urlRequest.url,
           let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
           let queryItems = components.queryItems,
           !queryItems.isEmpty {
            logString += "Query Parameters:\n"
            logString += String(repeating: "-",count: 60) + "\n"
            queryItems.forEach {
                logString += "\($0.name): \($0.value ?? "nil")\n"
            }
            logString += "\n"
        }
        
        // Body
        if let body = urlRequest.httpBody {
            logString += "Body (\(body.count) bytes):\n"
            logString += String(repeating: "-",count: 60) + "\n"
            
            if let json = try? JSONSerialization.jsonObject(with: body, options: []),
               let pretty = try? JSONSerialization.data(withJSONObject: json, options: .prettyPrinted),
               let string = String(data: pretty, encoding: .utf8) {
                logString += string + "\n"
            } else if let string = String(data: body, encoding: .utf8) {
                logString += string + "\n"
            } else {
                logString += "[Binary Data]\n"
            }
            logString += "\n"
        }
        
        logString += String(repeating: "=",count: 60) + "\n"
        
        print(logString)
    }
    
    // Logs when response is received
    public func request<Value>(_ request: DataRequest, didParseResponse response: DataResponse<Value, AFError>) {
        #if DEBUG
        let currentLogLevel = Self.logLevel
        guard currentLogLevel != .none else { return }
        
        let url = request.request?.url?.absoluteString ?? "Unknown"
        let method = request.request?.httpMethod ?? "GET"
        let statusCode = response.response?.statusCode ?? 0
        let statusEmoji = (200...299).contains(statusCode) ? "✅" : "❌"
        
        switch currentLogLevel {
        case .none:
            break
            
        case .minimal:
            print("\(statusEmoji) \(method) \(statusCode) \(url)")
            
        case .detailed:
            print("\n\(statusEmoji) ============ RESPONSE ============")
            print("📍 \(method) \(url)")
            print("📊 Status: \(statusCode)")
            if let data = response.data {
                print("📦 Size: \(data.count) bytes")
            }
            if let duration = request.metrics?.taskInterval.duration {
                print("⏱️ Duration: \(String(format: "%.2f", duration))s")
            }
            print("====================================\n")
            
        case .verbose:
            logResponseVerbose(request: request, response: response)
        }
        #endif
    }
    
    // Detailed response logging - COPYABLE FORMAT
    private func logResponseVerbose<Value>(request: DataRequest, response: DataResponse<Value, AFError>) {
        var logString = ""
        
        let statusCode = response.response?.statusCode ?? 0
        let statusEmoji = (200...299).contains(statusCode) ? "✅" : "❌"
        
        logString += "\n" + String(repeating: "=",count: 60) + "\n"
        logString += "\(statusEmoji) RESPONSE\n"
        logString += String(repeating: "=",count: 60) + "\n\n"
        
        // Request info
        if let urlRequest = request.request {
            logString += "Method: \(urlRequest.httpMethod ?? "GET")\n"
            logString += "URL: \(urlRequest.url?.absoluteString ?? "Unknown")\n"
        }
        
        // Status
        logString += "Status Code: \(statusCode)\n"
        
        // Duration
        if let duration = request.metrics?.taskInterval.duration {
            logString += "Duration: \(String(format: "%.2f", duration))s\n"
        }
        logString += "\n"
        
        // Response Headers
        if let headers = response.response?.allHeaderFields as? [String: Any], !headers.isEmpty {
            logString += "Response Headers:\n"
            logString += String(repeating: "-",count: 60) + "\n"
            let sortedHeaders = headers.sorted { "\($0.key)" < "\($1.key)" }
            sortedHeaders.forEach {
                logString += "\($0.key): \($0.value)\n"
            }
            logString += "\n"
        }
        
        // Response Body
        if let data = response.data {
            logString += "Response Body (\(data.count) bytes):\n"
            logString += String(repeating: "-",count: 60) + "\n"
            
            if let json = try? JSONSerialization.jsonObject(with: data, options: []),
               let pretty = try? JSONSerialization.data(withJSONObject: json, options: .prettyPrinted),
               let string = String(data: pretty, encoding: .utf8) {
                logString += string + "\n"
            } else if let string = String(data: data, encoding: .utf8) {
                logString += string + "\n"
            } else {
                logString += "[Binary Data]\n"
            }
            logString += "\n"
        }
        
        // Error
        if let error = response.error {
            logString += "Error:\n"
            logString += String(repeating: "-",count: 60) + "\n"
            logString += "\(error.localizedDescription)\n"
            if let underlyingError = error.underlyingError {
                logString += "Underlying: \(underlyingError)\n"
            }
            logString += "\n"
        }
        
        logString += String(repeating: "=",count: 60) + "\n"
        
        print(logString)
    }
    
    // Log request failures
    public func request(_ request: Request, didFailTask task: URLSessionTask, earlyWithError error: AFError) {
        #if DEBUG
        let currentLogLevel = Self.logLevel
        guard currentLogLevel != .none else { return }
        
        var logString = ""
        
        logString += "\n" + String(repeating: "=",count: 60) + "\n"
        logString += "❌ REQUEST FAILED\n"
        logString += String(repeating: "=",count: 60) + "\n\n"
        
        logString += "URL: \(request.request?.url?.absoluteString ?? "Unknown")\n"
        logString += "Method: \(request.request?.httpMethod ?? "Unknown")\n"
        logString += "Error: \(error.localizedDescription)\n"
        
        if let underlyingError = error.underlyingError {
            logString += "Underlying Error: \(underlyingError)\n"
        }
        
        logString += "\n" + String(repeating: "=",count: 60) + "\n"
        
        print(logString)
        #endif
    }
}
