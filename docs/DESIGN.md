# Design

Identity: charcoal, warm ivory and restrained electric lime. Original H / ascending-step mark. Use the icon as branding, not as a reason to apply glossy effects throughout the UI.

Design for focused practice: clear typography, generous touch targets, deliberate spacing, native platform conventions, dark and light themes, readable timers, accessible contrast and reduced motion. Avoid generic SaaS cards, gratuitous gradients, excessive animation, emoji navigation and fabricated statistics.

Flow: catalog → preview, difficulty and expandable instructions → session → results → answer review. History can recommend the exercise with the lowest average below 8/10 in the latest 30 entries. Tes Koran keeps the active pair enlarged above a numeric keypad. History and settings are secondary. No bottom navigation during timed exercises. Never indicate correctness using color alone. Keep figural stimuli legible without relying on color.

First launch starts with a dark introduction and a sample number sequence. A segmented indicator and directional slide transitions carry through the optional survey and profile step. Reduced-motion settings remove slide animation. The introduction and survey use the same centered column, surfaces and buttons as the practice screens. Content and controls scroll together when needed.

Onboarding uses Plus Jakarta Sans ExtraBold for headings and sequence tiles, with Inter for body copy and actions. The three static font files and their OFL licenses ship in assets/fonts. Runtime font downloads are disabled.

Practice uses a dark glass theme. The floating navigation is limited to practice selection, history and profile. Route and tab transitions respect reduced motion. Edit the local name, goals and focus in Profile. The gear controls compact cards, streak visibility and selection haptics. These preferences share the onboarding record and survive history deletion.

Users can choose dark or light surfaces and a subject-specific accent identifies each path. All 25 levels can be attempted. Passing a higher level advances the resume point to the following level, capped at 25. A failed attempt never lowers it. Home reminders use local time. A web calendar export creates a separate daily event managed by the calendar after import.

The last onboarding step accepts a local nickname. Builds configured for Supabase also offer Google sign-in and a guest path. Preferences are saved before leaving the app for OAuth.

## Interaction design

Use the shared motion presets in `lib/app/hire_drill_motion.dart`. Tactile wraps existing controls so that they keep their keyboard, semantics and activation behavior. Presses compress to 97% and spring back. Rise offsets content by 10 logical pixels, with 40 ms between successive groups. MomentumBar slides a fill inside a fixed track. Respect the system's reduced motion setting and keep scoring and timer updates independent of animation completion.

Use solid panels for scrolling content. Reserve backdrop blur for the floating navigation and modal overlays, and disable it for high contrast. Keep tabular figures on counters and use the shared heading styles for consistent tracking.

SideBySide retains outgoing steps briefly to support reversals. Only the active step receives focus, semantics and pointer events. Use SlidingPill for equal-width destinations and drillRoute for navigation. Practice details enter from the right and settings rise from below. Subject icons stay in place on the catalog card and in the practice header, with no flight between them. Keep the question in place when revealing feedback, and reserve the level reward for a newly unlocked level.

The interaction patterns adapt [Emil Kowalski’s design engineering guidance](https://github.com/emilkowalski/skills/tree/main/skills/emil-design-eng) and the [transitions.dev library](https://github.com/Jakubantalik/transitions.dev/tree/main/skills/transitions-dev) to Flutter. Check rapid reversals with `flutter test test/motion_test.dart`. Widget tests verify behavior. Frame budgets require release or profile measurements on target hardware.
