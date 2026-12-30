# Level Data Models & Schemas

Implemented in `artform/LevelData.swift`:

```swift
struct Level: Identifiable, Equatable {
    let id: Int
    let title: String
    let templateImageName: String
    let motifTitle: String
    let description: String
    let heritageNote: String
    let artisanSteps: [String]
    let difficulty: Int
    let estimatedTime: String
    let motifType: String
}
```
