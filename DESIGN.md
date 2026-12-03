# ESP Dock UI/UX Design Specification

## Visual identity

Use deep black and charcoal foundations with restrained cyan/blue ambient light. Glass is reserved for interactive layers, not every surface. Cards are translucent charcoal with a thin cool border, soft highlight and clear separation from the background. Avoid generic dashboard grids: use one strong environmental story per screen, then supporting controls.

Typography uses a system sans family with large numerals for primary readings, compact uppercase labels for metadata and generous line-height for explanations. Use semantic color tokens rather than screen-specific hex values.

## Screens

- **Lock / StandBy:** large clock, date, temperature, ambient summary, connection badge and subtle animated background. It must remain legible at a distance.
- **Bot:** expressive vector face with idle, awake, sleepy and reactive states. Eye position responds to tilt; shake produces a short, reduced-motion-aware reaction.
- **Home:** room comfort score, current temperature, recommended target, AC control affordance and device controls.
- **Environment:** temperature, humidity, pressure, relative elevation and movement cards with timestamps and sensor quality.
- **Body:** optional heart-rate measurement, contact quality, sensor status and explicit wellness-only disclaimer.
- **Settings:** USB state, device identity, protocol version, calibration entry point and automation preferences.

## Navigation and interaction

Use five bottom destinations at most: Home, Bot, Environment, Body and Settings. Lock/StandBy is an entry state rather than a sixth tab. Keep all touch targets at least 48dp, provide pressed feedback in 80–150ms, and support back navigation and screen readers. Every sensor card has a clear unavailable, stale and error state.

## Motion

Use short ease-out transitions for navigation, spring-like response for bot reactions and 300–500ms materialization for glass controls. Respect reduced motion by replacing parallax and shake effects with opacity/state changes. Never animate layout bounds in a way that shifts nearby controls.

## Loading and errors

Show an explicit connecting state with a retry action. Stale telemetry shows age and last known value. Protocol errors are human-readable and expandable to a technical detail view. No blank cards and no placeholder sensor readings.

## Accessibility

Maintain at least 4.5:1 text contrast, semantic labels for icon buttons, focus order matching visual order, large text support and non-color state indicators. Decorative bot animation is hidden from the accessibility tree while a concise state label is exposed.

