# Onboarding Experience & User Flow

Implemented in `artform/RootFlow.swift` (`OnboardingView`):

- Single calm welcome screen displaying the Madhubani emblem, *"Welcome to Madhubani"*, short poetic introduction, folk flower divider, and **`STEP INSIDE`** CTA button.
- Completion flag persisted in `UserDefaults` (`didFinishOnboarding`).
- Respects `accessibilityReduceMotion` and scrolls cleanly on small screens/large Dynamic Type.

*Planned:* Optional interactive tool preview and canvas gesture tour cards.
