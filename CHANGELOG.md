# Changelog

All notable changes to NEXUS Calculator will be documented in this file.

## [Unreleased]

### Added
- Implicit multiplication: `2π`, `3(4+1)`, `2sin(30)`

### Changed
- Refined the interface for a mobile-first Android and iOS experience
- Improved button sizing and spacing for compact phone screens
- Updated README and architecture docs for GitHub publication

### Fixed
- Fixed the header overflowing on narrow screens
- Fixed the last keypad row being cut off at the bottom
- Fixed `+/-` after a subtraction, which turned `5-3` into `53`
- Fixed `⌫` over a function leaving a phantom open parenthesis
- Fixed `x²`, `n!` and `%` discarding the previous result
- Fixed reuse of results in scientific notation and kept their full precision
- Fixed `log`, `∛`, `eˣ` and inverse trig, which always returned an error
- Fixed DEG mode for compound arguments such as `sin(30+60)`
- Fixed factorials above `20!` and rejected factorials of decimals
- Corrected DEG and RAD switching in the keypad and live result flow
- Fixed sanitization around the `e` constant and `exp(...)`
- Added safer handling for percentage input and sign toggling
- Replaced the default Flutter counter widget test with app-specific coverage

## [1.0.0] - 2024-01-01

### Added
- Full scientific calculator with 30+ functions
- Dark cyberpunk aesthetic with neon glow effects
- Live expression evaluation
- Calculation history with persistence via SharedPreferences
- Memory registers (MS, MR, M+, MC)
- Degree / Radian angle mode toggle
- 2nd function mode (inverse trig, n!, xʸ)
- Smart parenthesis button
- Haptic feedback on button press
- Animated result transitions
- Dot-grid background texture
- Unit tests
- Architecture documentation
