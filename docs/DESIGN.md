# Design

Identity: charcoal, warm ivory and restrained electric lime. Original H / ascending-step mark. Use the icon as branding, not as a reason to apply glossy effects throughout the UI.

Design for focused practice: clear typography, generous touch targets, deliberate spacing, native platform conventions, dark and light themes, readable timers, accessible contrast and reduced motion. Avoid generic SaaS cards, gratuitous gradients, excessive animation, emoji navigation and fabricated statistics.

Flow: catalog → preview, difficulty and expandable instructions → session → results → answer review. History can recommend the exercise with the lowest average below 8/10 in the latest 30 entries. Tes Koran keeps the active pair enlarged above a numeric keypad. History and settings are secondary. No bottom navigation during timed exercises. Never indicate correctness using color alone. Keep figural stimuli legible without relying on color.

First launch starts with a dark introduction and a sample number sequence. A segmented indicator and directional slide transitions carry through the optional survey and profile step. Reduced-motion settings remove slide animation. The introduction and survey use the same centered column, surfaces and buttons as the practice screens. Content and controls scroll together when needed.

Onboarding uses Plus Jakarta Sans ExtraBold for headings and sequence tiles, with Inter for body copy and actions. The three static font files and their OFL licenses ship in assets/fonts. Runtime font downloads are disabled.

Practice uses a dark glass theme. The floating navigation is limited to practice selection, history and profile. Route and tab transitions respect reduced motion. Edit the local name, goals and focus in Profile. The gear controls compact cards, streak visibility and selection haptics. These preferences share the onboarding record and survive history deletion.

Users can choose dark or light surfaces and a subject-specific accent identifies each path. All 25 levels can be attempted. Passing a higher level advances the resume point to the following level, capped at 25. A failed attempt never lowers it. Home reminders use local time. A web calendar export creates a separate daily event managed by the calendar after import.

The last onboarding step accepts a local nickname. Builds configured for Supabase also offer Google sign-in and a guest path. Preferences are saved before leaving the app for OAuth.
