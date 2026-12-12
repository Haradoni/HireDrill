# Arithmetic and letter sequences version 1

The H6–H9 catalog exposes three separately scored exercises. Each keeps its own level unlocks and recent fingerprints for the current app run. The shared scheduler and scorer preserve the number-sequence v1 seed key and snapshot format. The two new test IDs are `num.arithmetic` and `log.letters`.

## Arithmetic

Levels 1–5 mix addition and subtraction with nonnegative answers. Levels 6–10 add multiplication and exact division. Levels 11–15 add precedence and signed results. Levels 16–25 add bracketed expressions and missing operands, with wider operand ranges at the highest tier.

The generator constructs a typed expression and supplies the intended answer from the sampled parameters. The oracle evaluates the tree independently. All operands, intermediate results and choices are bounded to ±10,000. Division requires a nonzero divisor and an integer quotient. For missing operands, exactly one offered value must satisfy the equation. Commutative beginner expressions order their operands canonically so reversing them cannot defeat the repetition guard.

## Letter sequences

Letters use zero-based A–Z indices. Levels 1–5 use fixed forward and backward shifts with a missing final letter. Levels 6–10 add alternating shifts and interior blanks. Levels 11–15 allow wrap in both directions and add increasing forward shifts. Levels 16–25 add interleaved odd and even positions, with larger alternating and interleaved shifts available at the highest tier.

The oracle fills each choice, measures adjacent and parity-lane shifts, and checks them against all five rule families. With wrap enabled, it uses the signed shortest arc. The grammar allows nonzero shifts of at most six letters, and increasing shifts grow by one. An offered competing completion invalidates the item. The instructions explain wrap from Z to A and from A to Z when the level enables it.

## Verification

The engine tests cover worked and adversarial examples, deterministic snapshots, replay exclusion, family coverage and adjacency across 1,000 seeds per tier for each new module. Widget tests exercise catalog selection, answering, feedback, scoring, review and replay.
