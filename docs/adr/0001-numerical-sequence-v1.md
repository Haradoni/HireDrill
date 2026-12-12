# Numerical sequence version 1

The first practice flow uses a pure Dart engine with no runtime package dependencies. Flutter 3.50.0 is the development and CI pin. Start with untimed practice and an in-memory catalog session. SQLite, timed interruption and history deletion are later roadmap gates.

## Reproducibility

Version 1 uses Park–Miller with multiplier 48271 and modulus 2147483647. Integers used by the generator and UTF-8 polynomial seed hash fit within JavaScript's exact integer range. The canonical key includes the test, engine and profile versions, level, seed, slot, retry and family. Separate streams drive family scheduling, parameters, distractors and option order. Reproduction also requires the same ordered recent-history input. The session snapshot contains resolved items and ordered choices so a future storage adapter can replay snapshots without depending on historical scheduler state. Choice indices are local to the immutable ordered snapshot.

## Supported rules

The grammar includes nonzero constant differences, positive integer ratios of at least two and nonzero constant second differences. The oracle restores each offered choice and checks every supported rule independently of the sampler. It rejects incorrect declared answers and any alternate offered answer that satisfies a supported rule. The grammar cannot establish a unique continuation across arbitrary functions.

The five profiles cover levels 1–25. The first tier uses small positive arithmetic sequences with the last position missing. Later tiers introduce geometric and second-difference rules, interior gaps, longer sequences and signed values. The last two tiers use the same grammar with wider parameters. Composite rules are deferred. Terms and options have an absolute ceiling of 10,000.

Each eligible family has equal weight in the shuffled bag. A refill avoids repeating the previous family when possible. Fingerprints key the visible terms and gap, so question prompts cannot repeat within a session even if they have different options or rules. Generation considers up to 100 fingerprints from recent sessions for its first 24 attempts per slot, then relaxes recent-history exclusion for eight attempts. An exhausted slot fails the entire session.

## Scores and progression

Each item accepts one answer or skip. The score divides correct answers by all ten items and records incorrect and skipped responses separately. Eight correct answers unlock the next level for the current app run. Replay uses a fresh seed with recent-history exclusion. This developer preview loses progress on process restart.
