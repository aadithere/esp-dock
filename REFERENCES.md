# Design References

Research date: 2026-12-02. Official Apple references:

- [Liquid Glass technology overview](https://developer.apple.com/documentation/TechnologyOverviews/liquid-glass)
- [Materials HIG](https://developer.apple.com/design/human-interface-guidelines/materials)
- [Adopting Liquid Glass](https://developer.apple.com/documentation/TechnologyOverviews/adopting-liquid-glass)
- [WWDC25: Build a UIKit app with the new design](https://developer.apple.com/videos/play/wwdc2025/284/)

## Adaptable principles

Apple describes Liquid Glass as a translucent, dynamic interactive layer. The most transferable principles are hierarchy, background awareness, adaptive contrast, restrained use of glass, and transitions that preserve spatial continuity. ESP Dock adapts these as Flutter composited surfaces, animated gradients, safe-area-aware navigation and semantic tokens.

The WWDC session emphasizes floating tab bars, transparent bars, grouped controls, materialize/dematerialize transitions, and avoiding overlapping glass layers. ESP Dock uses a single primary floating control layer and keeps telemetry surfaces calmer underneath.

The local UI/UX search helper was unavailable on this host, so the visual rules above use the skill's documented defaults plus the official Apple references rather than an unverified generated palette.

## Flutter implementation

Use `BackdropFilter` sparingly, with an opaque-enough charcoal tint beneath it; use `AnimatedContainer` or explicit controllers for tint and opacity changes; keep content readable with dynamic contrast tokens. Use `NavigationBar` only as a behavior reference and build a custom themed shell where needed. Use `MediaQuery` safe areas, `Semantics`, `AnimationBehavior.preserve`, and a global reduced-motion setting.

## What is proprietary

Apple's Liquid Glass APIs, system materials, SF Symbols, iOS Lock Screen, StandBy, Dynamic Island, call UI and system widget behaviors are Apple platform experiences. ESP Dock must not copy screenshots, assets or private implementation details. It uses an original companion character and a different information architecture while learning from public interaction principles.

