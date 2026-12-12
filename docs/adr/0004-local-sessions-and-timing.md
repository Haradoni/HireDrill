# Local sessions and timing

The Android and iOS app use sqflite for storage. The engine remains independent of Flutter and SQLite. The initial schema stores each session as one row with its immutable item snapshot, accepted responses, fingerprints, status, and completion fields. This keeps answer saves and final scoring atomic. Progress is derived from completed passing sessions, so a repeated finalization cannot double-count progression. The developer preview previously had no persisted schema to migrate.

An accepted answer or skip is written before the UI advances. A practice session can resume at the next question by reopening the same level. Completed results use the stored snapshot and responses for review. History pages contain up to 30 completed or interrupted entries. Clear History deletes the session rows, unlocked levels, unfinished drafts, and recent fingerprints in one operation.

Timed mode allows two minutes for ten items. The deadline uses a monotonic clock and is checked when accepting a response and on foreground resume. The presentation timer only refreshes the display. Timed mode hides correctness until completion. On expiry, every unsubmitted item is marked skipped. If the process ends before completion, the next launch marks the timed session interrupted. History offers a fresh timed attempt. Interrupted or abandoned sessions never unlock levels.

Mobile storage uses the platform app sandbox. Android app backup is disabled in the manifest. iOS device backup behavior and timing through device sleep still require physical-device verification.

The local browser preview runs the same SQLite schema in a worker backed by IndexedDB. Browser data is separate from the mobile app. A Web Lock permits one HireDrill app tab per origin so opening another copy cannot interrupt a live timed attempt or overwrite a draft. Other websites and tabs can remain open while a session runs.

Schema version 2 adds a settings table for first-launch onboarding. The onboarding row records the target, selected practice IDs and daily goal and also marks the flow completed. A skip can store an empty or partial selection. Clearing practice history removes sessions and resets progress while preserving onboarding settings.
