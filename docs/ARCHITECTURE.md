# Architecture

Flutter presentation; pure Dart domain engine; SQLite persistence behind a repository interface. Keep dependencies minimal. Do not add Rust unless release profiling establishes a bottleneck.

## Generation contract
Input: test ID, level, seed, generator version. Output: typed prompt, distinct options or input specification, correct answer, explanation, pattern ID and canonical fingerprint. Use a versioned deterministic PRNG. Generate from a bounded registry of pattern families, then independently validate correctness and ambiguity within supported rule families. Bounded retries with explicit failure. Store session seed, version and resolved item snapshot for reproducibility across upgrades.

## Diversity
Use weighted shuffle bags, pattern cooldown and recent fingerprint history. Difficulty profiles vary rule complexity, distractors and number of steps; timing is separate. Do not call uncalibrated levels scientifically equivalent. Draw figures using vector primitives; reject visually equivalent choices caused by symmetry.

## Storage
Local session, answer, progress and settings tables; migration tests; deletion controls. No network in assessment runtime. Dataset manifest records source URL, version, license, attribution and review status. Do not ship unverified datasets.

Optional Google sign-in enables Supabase sync. SQLite remains the source for active practice and stores separate histories for guests and each account. Each completion has a stable random ID. The cloud uses the account and completion ID as its primary key, and SQLite ignores duplicate imports. XP and levels are derived locally from the merged sessions. Deletions of known sessions propagate as tombstones. Remote access is limited by row-level ownership policies.

## Performance targets (unverified)
Android split APK <=20 MB; cold startup <=1.5 s on a specified mid-range device; standard generation p95 <=10 ms; 60 FPS; measure memory and size in release mode. Targets are not claims.

## Tests
Seed reproducibility, independent oracle, distinct distractors, bounded generation, difficulty constraints, replay diversity, timer interruption, persistence, visual symmetry, end-to-end smoke tests.
