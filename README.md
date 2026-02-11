# Api Service

A simple api service with Alamofire Integration

Requirements

- macOS 13+
- Xcode 15+
- iOS 15+
- Swift 5.9+

## Project Setup (Step-by-Step)

### 1. Add Package

```bash
https://github.com/dragonsajan/ApiService.git
```

## Usages

### Always import

```swift
import ApiService
```

### There are four things to be noted

* **ApiEndpoint** : Must create struct that confirm to ApiEndpoint
* **RequestEncodable** (if Body or QueryParam Required): Request Model must confirm to RequestEncodable if body or query paramete is required
* **ApiServiceProtocol** (for ApiService)
* **Results are ApiResult**
