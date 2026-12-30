# Animation Specifications

- Spring animations (`.spring(response: 0.26...0.75, dampingFraction: 0.68...0.8)`) and `.easeOut`/`.easeInOut` transitions across tabs, toolbar menus, roadmap node pulse, template overlay, and completion reveal.
- `matchedGeometryEffect` highlights active tab (`RootFlow.swift`) and active drawing tool (`ToolBar.swift`).
- Respects `@Environment(\.accessibilityReduceMotion)` throughout.
- `LoaderOverlay` (`LoaderScreen.swift`) uses Lottie (`loader.lottie`) when Reduce Motion is off. *(Currently not shown as a blocking splash on launch.)*
