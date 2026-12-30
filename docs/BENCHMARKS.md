# Performance Benchmarks

*Targets (planned — no automated FPS/latency benchmark suite is committed yet):*
- Frame rate target: Consistent 60 FPS on iOS devices.
- Live stroke preview uses `CAShapeLayer` with coalesced touches (`CanvasView.swift`) to keep drawing responsive.
