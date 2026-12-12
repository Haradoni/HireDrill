# HireDrill — Master engineering guideline

**Practice. Progress. Get hired.** | Specification v0.1 | 2026-12-10

Status: proposed implementation specification, not a report of completed implementation. Maintainer: Haradoni. Repository: https://github.com/Haradoni/HireDrill. Read this before implementation; PRD, architecture, design and roadmap are shorter summaries. Existing owner decisions take precedence; record conflicts as ADRs, do not silently overwrite. Language of code and documentation: English; product UI: Indonesian first, English-ready.

## 1. Mission and scope

Build a lightweight, offline-first recruitment practice app for Android and iOS. Users practice numerical, verbal, logical, figural and attention skills relevant to general recruitment, CPNS and BUMN. New sessions use varied, reproducible exercises instead of memorizing fixed banks. No account, backend, ads, telemetry, runtime LLM, downloaded executable plugins, or invented IQ/diagnostic/hiring claims. Not affiliated with exam authorities. Practice difficulty is not a validated psychometric scale. Never claim guaranteed employment.

Release hierarchy: P0 = shipping requirement; P1 = next release; P2 = research/expansion. The 24-hour goal is a small, genuinely working Android alpha plus iOS-ready source; not an assurance of App Store publication or all features. Cut optional modules before correctness. Existing starter proposes Apache-2.0 for code; owner must approve and adopt it. Data has separate terms. No AI Git contributor or co-author; never change identity or impersonate; leave uncommitted until owner verifies identity and authorizes commit. Never force push.

## 2. Requirements and acceptance

| ID | Requirement | Acceptance |
|---|---|---|
| R01 | Offline catalog | Airplane mode: launch, choose test, complete, review, replay |
| R02 | Seeded generation | Identical engine version/config/seed gives identical canonical items and option order |
| R03 | Diversity | No duplicate canonical items in a session; avoid adjacent same family if feasible; explicit exhaustion behavior |
| R04 | Validity | Independent oracle agrees; distinct choices; ambiguity checks within documented rule grammar |
| R05 | Progression | Five designed tiers initially; unlock next level after 8/10 correct, replay available; no calibrated claims |
| R06 | Timing | Practice untimed; timed mode deadline and interruptions follow documented policy |
| R07 | Persistence | Completed history survives process death; no double-counted submissions; delete all user history |
| R08 | Accessibility | Screen reader labels, scaling, contrast, touch targets, no color-only feedback; alternative for visual-only tasks where feasible |
| R09 | Lightweight | Measure release size, startup, frame timings, memory and generator latency on named devices |
| R10 | Honesty | No fake build badges, empty clickable modules, official test branding or fabricated sources |

## 3. Catalog and implementation matrix

P0 mandatory vertical slice: numerical sequences, arithmetic, letter sequences, figural rotation, character checking. Rapid addition is P0 stretch because it requires a different UI. Ship only modules that pass all gates; minimum viable alpha is three complete modules with clear release notes. Each family below is a distinct rule, not just different parameters. All generated content is original practice material. No copying protected exam questions.

| Test ID / priority | Source and generation | Pattern families / constraints | Answer and validation |
|---|---|---|---|
| num.sequence P0 | Pure algorithm | arithmetic, geometric, increasing differences, alternating operations, interleaved, Fibonacci-like, squares, triangular, primes, multiply-add | integer/rational; independent recurrence evaluator and alternative-rule search |
| num.arithmetic P0 | Pure algorithm | addition, subtraction, multiplication, exact division, precedence, brackets, missing operand | AST evaluator; nonzero divisor, bounded results, exact arithmetic |
| num.compare P1 | Pure algorithm | fractions, ratios, powers, expressions, percent | rational comparison; A/B/equal; no float rounding |
| num.percent P1 | Pure algorithm | increase, decrease, reverse percentage, successive changes | rational evaluator; explicit rounding rule |
| num.ratio P1 | Pure algorithm | simplify, scale, partition, proportion | rational equality; unique normalized choices |
| num.story P1 | Reviewed original templates | travel, work rate, shopping, ages, mixtures | solve equation independently; sensible units and plausible values |
| num.matrix P1 | Pure algorithm | row/column sums, products, differences, affine relations | evaluate full matrix and rule alternatives |
| num.data P1 | Generated table/chart | comparisons, change, ratio, totals | compute from original table; axes/labels consistent |
| log.letters P0 | Pure algorithm | forward/backward shifts, alternating, increasing, interleaved | index arithmetic with explicit A-Z wrap policy; avoid unintended wrap at beginner tiers |
| log.syllogism P1 | Original finite logic templates | all/no/some, two or three premises | finite model satisfiability; entailment checked by absence of countermodel; explicit existential assumptions |
| log.deduction P1 | Constraint generation | order, scheduling, assignment | enumerate solutions for bounded domains; unique requested answer, not necessarily unique entire world |
| log.venn P1 | Pure algorithm | union, intersection, complements | set operations; nonnegative consistent counts |
| log.code P1 | Pure algorithm | substitution, shifts, reverse, permutations | bijective mapping; consistent examples |
| fig.rotation P0 | Vector primitives | 45/90/180 degrees, alternating rotations | canonical transformed shape; reject symmetric/visually equal options |
| fig.sequence P1 | Vector primitives | count, position, fill, rotation, scale, reflection, alternation | typed scene graph; independently apply rule; reject clipping and collisions |
| fig.analogy P1 | Vector primitives | A:B :: C:? transformation | apply same transform to C, reject alternative answers |
| fig.odd P1 | Vector primitives | odd shape by symmetry, count, transform, topology | exactly one outlier under stated property |
| fig.matrix P2 | Vector primitives | row/column rule, XOR occupancy, union, count progression | test all visible rows/columns and canonical answer |
| spatial.cube P2 | Geometry | cube nets and rotations | fold using face adjacency/orientation; reject invalid nets and indistinguishable faces |
| spatial.fold P2 | Geometry | folds/reflections and holes | inverse reflection simulation; bounds and collision checks |
| speed.characters P0 | Generated symbols | missing character, matching, target search | set difference / exact indexed count; no confusing glyphs unless intentional |
| speed.addition P0 stretch | Generated digit stream | adjacent digit addition modulo 10; column intervals | independent pair sum; per-response correctness and elapsed time; explicitly label as inspired drill, not official Kraepelin/Pauli |
| speed.clerical P1 | Generated strings | insert/delete/swap/replace, equal vs different | exact normalized string equality; equal-class balance |
| speed.symbol P1 | Generated mapping | digit-symbol pairs, inverse mapping | one-to-one mapping; mapping remains visible when required |
| verbal.synonym P1 | Reviewed lexical graph | same sense, same POS, frequency tiers | reviewed sense-level synonym; reject alternate valid options |
| verbal.antonym P1 | Reviewed lexical graph | direct opposition | reviewed antonym edge; same POS; reject ambiguity |
| verbal.analogy P1 | Reviewed relation graph | part-whole, function, category, agent-place | verified typed relation and exactly one matching option |
| verbal.reading P2 | Original reviewed passages | inference, literal, true/false/unknown | evidence span and reviewer approval; no runtime generation of prose |
| cpns.tiu P1 | Registry composition | numerical, verbal, figural | versioned blueprint; only validated modules |
| cpns.twk P2 | Official references + authored items | national principles, civic knowledge, language | source/date per fact; human review; no leaked bank |
| cpns.tkp P2 | Reviewed scenario bank | public service, professionalism, social context | expert-reviewed option rubric; no invented official weights |
| bumn.tkd P1 | Registry composition | aptitude skill mix | label independent practice |
| bumn.akhlak P2 | Original reviewed scenarios | six AKHLAK values | expert-reviewed rationale; no official score claim |
| bumn.english P2 | Reviewed original language items | grammar, vocabulary, reading | evidence and review; dialect/register explicit |
| bumn.agility P2 | Original scenarios | learning and adaptation | qualitative practice feedback, not validated trait scoring |
| personality.ipip P2 | Fixed public-domain items | select specific documented scale | exact scale key/reverse scoring; validated translation research; no unlock levels |

Registry contains title key, category, prerequisites, interaction type, generator version, supported difficulty profiles, dataset dependencies, scoring policy and availability. CPNS/BUMN are catalog views or versioned composite sessions; no duplicated generators. Drawing/projection tests and proprietary instruments (WAIS, Raven, EPPS, PAPI, commercial DISC) excluded unless independently licensed and reviewed. Do not automate interpretation of drawings.

## 4. Data acquisition and licensing (before shipping)

Most P0 exercises need **zero external datasets**. Generate mathematical structures, vector shapes, logical relations and synthetic character streams. SQLite stores progress, not millions of generated questions. For language and factual exercises, source knowledge rather than scrape question banks.

| Source | URL | Intended use | Current disposition |
|---|---|---|---|
| Wordnet Bahasa | https://wn-msa.sourceforge.net/eng/index.html | Indonesian/Malay sense graph | Candidate only: upstream says freely usable, but exact downloaded release license and upstream attribution must be captured before shipping; separate Indonesian senses |
| Indonesian Wiktionary via Kaikki | https://kaikki.org/idwiktionary/ | Lexical candidates, definitions, relation extraction | Site declares CC BY-SA and GFDL; select permissible license route and exact version, preserve attribution/share-alike obligations for derived data; not a blanket Apache license |
| IPIP | https://ipip.ori.org/newPermission.htm | Fixed personality scales | Upstream explicitly public domain; verify scale key and translation rights/quality; P2 only |
| JDIH KemenPANRB | https://jdih.menpan.go.id/ | Exam regulations and blueprint references | Reference, not license to redistribute third-party questions; record effective year and official document identifier |
| BKN | https://www.bkn.go.id/ | Selection announcements and official guidance | Reference only; use original authored exercises |
| FHCI | https://fhcibumn.com/ | BUMN selection scope | Reference only; check official announcement per cycle |
| JDIH national regulations | https://peraturan.bpk.go.id/ | Civic facts | Cite exact legal text, date, section; check redistribution rules for each material |
| Original templates | repository authors | Story, logic, figural, verbal relations | Explicit contributor provenance and content license approved by owner |

Never scrape KBBI or commercial test banks, leaked exams, unknown GitHub dumps, or Google Images. Free to access is not free to redistribute. Do not bundle external data until source, exact version, license text, attribution, transformations and reviewer are recorded. Dataset research here is candidate identification, not completed acquisition or legal review. All datasets must be separable from application code.

### 4.1 Reproducible ingestion pipeline

1. Acquire from upstream pinned URL/release. Store SHA-256, timestamp, license snapshot, citations in `data/manifests/`.
2. Keep raw archives outside shipped app and Git unless terms permit redistribution. Scripts in `tools/data/` take an explicit input path and never download at runtime.
3. Parse JSONL/TSV into normalized records: Unicode NFC, locale, lemma, part of speech, sense ID, gloss, relation, source ID. Preserve original text and IDs for attribution. Avoid treating Malay as Indonesian by default.
4. Filter malformed entries, inappropriate or offensive examples, obscure/archaic words, proper names where unsuitable, duplicates, cross-language leakage. Retain reasons in rejection report.
5. Build sense-level relation graph. Never equate all words in a gloss or all hypernyms with synonyms. Require reviewer approval for each shippable edge and plausible distractor set. Unknown relation means unknown, not false.
6. For facts, author original question + answer + citation + effective date + rationale; review against current official source. Scenario weights need qualified review; if unavailable ship qualitative practice only.
7. Export deterministic sorted compact JSON or indexed read-only SQLite pack. Add content schema version, dataset version, manifest, checksum, count by locale/relation, licenses and validation report. Avoid full dictionary load on startup.
8. Run CI checks: schema, duplicates, missing attribution, license allowlist, reviewer status, hash reproducibility and size. Fail closed for unapproved content. Keep an independently reviewed test fixture set.

Example manifest (illustrative, not approved):
```json
{"id":"id-lexical-v1","source_url":"https://wn-msa.sourceforge.net/eng/index.html","release":"UNVERIFIED","sha256":null,"license":"UNVERIFIED","attribution":null,"locale":"id","schema_version":1,"review_status":"blocked","transforms":[]}
```

## 5. Architecture and dependency rules

Use Flutter stable pinned via documented SDK version, Dart null safety, feature-first UI, pure Dart engine package (`packages/hiredrill_engine/`), local SQLite adapter (Drift if migration/type safety outweighs build dependency), Riverpod for session/view state and GoRouter only where routing complexity warrants. Do not introduce dependencies speculatively. Start with simple constructors and interfaces; no service locator. Keep `dart:ui`, Flutter, database and network out of engine. Rendering adapters convert scene primitives to CustomPainter. Rust optional only after release profiling demonstrates sustained bottleneck, with ADR covering FFI overhead, binary size, cross-build complexity and parity tests. Rust is not an automatic size improvement.

```text
lib/app/                  app startup, routes, themes, localization
lib/features/             catalog, levels, session, results, history, settings
lib/data/                 repositories, SQLite adapter, content loader
packages/hiredrill_engine/lib/src/
  models/                 immutable questions, answers, scenes, sessions
  random/                 versioned PRNG + canonical serialization
  registry/               test and pattern definitions
  generators/             numeric, logical, visual, speed, lexical
  validators/             independent solvers and ambiguity checks
  scheduling/             diversity, difficulty, sampling
  scoring/                objective and drill scoring
  timing/                 pure policy, injected monotonic clock
assets/branding/          icon and brand assets
assets/content/           approved compact packs and notices
data/manifests/           provenance and license metadata
tools/data/               reproducible ingestion and QA scripts
packages/hiredrill_engine/test/  pure engine tests
test/                     widget and repository tests
integration_test/         end-to-end tests
docs/adr/                 significant decisions
```

Do not create empty placeholder files for future architecture. Dependencies flow UI -> application/controller -> domain; storage implements domain repository contract. Domain cannot reference UI/database. Keep file naming consistent with existing scaffold. App launch does not build all generators or load all content. Generate a bounded session or prefetch next item, not all levels.

## 6. Core contracts and persistence of reproducibility

```dart
// Illustrative contract; implement only after tests define behavior.
abstract interface class QuestionGenerator {
  GeneratedItem generate(GenerationContext context);
}
abstract interface class ItemValidator {
  ValidationResult validate(GeneratedItem item, GenerationContext context);
}
```

GenerationContext: testId, patternId, level, difficultyProfileId/version, sessionSeed, questionIndex, retryIndex, generatorVersion, locale, datasetVersion. GeneratedItem: stable id, prompt type, structured payload, choices with stable IDs, answer spec, explanation steps, metadata, canonical fingerprint. AnswerSpec is a tagged union (choice, exact integer/rational, sequence, rapid stream, rubric). Never compare localized strings as answers. Use exact reduced fractions and bounded integers; reject unsafe numeric range and negative values when profile forbids them. No `eval` of strings. Explanation is generated from structured proof steps, localized by templates; same underlying rule, independently verified.

Use a pinned versioned PRNG with specified integer semantics, golden test vectors and unbiased bounded sampling (rejection instead of raw modulo where necessary). Derive separate sub-seeds for pattern selection, parameters, distractors and option shuffle via a specified stable hash of canonical UTF-8 inputs. Never use Dart object hashCode or wall clock for deterministic reconstruction. Generate fresh random session seed for replay, store it. Seed alone is insufficient across updates: persist generator version, dataset version, profile version and resolved question/choice/answer snapshot for completed sessions. Canonical fingerprint excludes choice order, presentation styling and generated IDs; include normalized meaningful prompt and semantics. Detect visual equivalence separately.

## 7. Generation pipeline (every level)

```text
select test + level + mode
  -> load pinned difficulty profile and available pattern registry
  -> seed scheduler, choose eligible pattern using weighted shuffle bag
  -> sample bounded parameters
  -> construct semantic problem and independent expected solution
  -> generate plausible wrong choices (common mistakes)
  -> normalize and independently validate
  -> reject duplicates, invalid, ambiguous or inaccessible items
  -> shuffle options with independent seed
  -> commit immutable snapshot to session
  -> render -> collect answer -> score -> persist -> review
```

Pseudocode:
```text
for slot in 0..questionCount-1:
  for retry in 0..31:
    pattern = scheduler.pick(eligible, recentFamilies, coverage)
    context = derive(seed, slot, retry, pattern, versions)
    candidate = generator[pattern].generate(context)
    if !validator.accept(candidate, profile): continue
    if fingerprints.contains(candidate.canonicalFingerprint): continue
    accept(candidate); scheduler.recordAccepted(pattern); break
  if slot not filled:
    use prevalidated same-profile fallback if unique and available
    otherwise return explicit GenerationExhausted; never loop forever
```

Do not silently downgrade difficulty or fill with duplicates. For failed session generation offer retry or smaller session with disclosure. Scheduler updates only after accepted item. Cap 32 attempts per slot initially, instrument rejection reasons in developer-only tests, not telemetry. Use isolate only if measured generation causes UI frame jank; cancellation on navigation and no stale callbacks.

### 7.1 Numeric generator detailed example

Arithmetic sequence: choose integer a,d from profile, d != 0; produce a+i*d; select missing index; answer formula; independent validator computes constant differences across restored sequence. Geometric: ratio integer >=2 or exact allowed fraction; cap magnitudes. Increasing differences: choose first difference and second difference nonzero; independent finite difference checker. Alternating operations: choose two distinct operation types, enough visible transitions to establish both; validate each parity. Interleaved: two independent subsequences, at least three observations each where possible; answer computed by parity. Fibonacci-like: choose two starting values; check every recurrence. Prime/square/triangular: use explicit family and sufficient context; avoid overlap with simpler patterns where plausible. Multiply-add: choose bounded coefficients, ensure visible values distinguish from pure geometric/arithmetic. Do not rely on a finite sequence having mathematically unique continuation in all possible functions; uniqueness is relative to the documented supported grammar and answer choices. Reject competing supported rules yielding different listed answers. For practice advanced levels, allow hints or explicitly specify family when otherwise ambiguous.

Formats: next, missing middle, incorrect element, reverse, comparison/classification, matrix. Add formats only when independent validator supports them. Distractors use off-by-one, wrong operation, wrong parity, dropped carry, incorrect precedence; normalized distinct values, not arbitrary garbage; no systematic correct option position. Example: 2,5,9,14,20,? -> 27; options 26,27,28,30; independent differences 3,4,5,6,7. Do not reuse earlier illustrative examples without validating them.

### 7.2 Visual generation

Scene schema uses normalized integer grid coordinates, shape ID, orientation, size class, fill/texture and layer; deterministic geometry. Rules are composable transforms with preconditions: rotate, reflect, translate, increment count, cycle fill, alternate shapes, scale, overlay/XOR occupancy. Early tier one transform; later two or more nonredundant transforms. Use asymmetric marker for rotation questions; a circle or square without marker may be equivalent after rotation. Canonicalize equivalent symmetries and compare normalized scenes, plus render tests. Reject off-canvas clipping, illegible overlap, answer collisions, color-only differences and trivial clues from option dimensions. Use a consistent coordinate convention and explicit rotation direction. Render via CustomPainter, not raster banks; provide meaningful accessibility labels without revealing solution. Alternative nonvisual practice is separate, not claimed equivalent.

### 7.3 Logic and language

Syllogism: represent predicates as bitsets over finite categorical regions, encode universal/existential claims, check satisfiability, then entailment via counterexample enumeration. Empty classes allowed unless premises imply existence; inconsistent premises rejected. Constraint puzzles: generate hidden assignment, derive clues, independently enumerate bounded solution space (e.g. permutations <= 6 entities), reject if asked answer varies across solutions. Never use same generation helper as sole oracle. Verbal: choose approved sense relation, select same POS and similar frequency candidates, reject any plausible alternate answer via reviewed graph and human-reviewed template. If language dataset unavailable hide module. Fixed personality items must not be procedurally altered; translations need review and score interpretation limits.

### 7.4 Speed and attention

Rapid addition: generate digits 0–9, adjacent pair sum modulo 10, one input per pair; use fixed interval configuration, record timestamp and correct/incorrect/skipped per response. No official Kraepelin/Pauli equivalence or fatigue diagnosis. Character search: sample distinct alphabet, generate target pool and remove exactly one; verify by set difference. Clerical checks: sample equal/different in balanced proportions, apply explicit mutation, recheck equality under exact normalization. Avoid font-confusable characters unless task explicitly tests them. Reaction-time tasks deferred until physical-device latency limitations documented.

## 8. Variety and difficulty

Separate practice level from empirical difficulty. P0: 25 levels mapped into five profiles, 10 questions each, later extend to 100 after content coverage. This is a scope reduction from earlier 100-level target, not a permanent limit. User can replay unlocked levels; unlock next at 80% correct, no forced speed gate. Stars optional: 60/80/100 percent; never imply standardized aptitude. Untimed practice defaults to explanations; timed mode hides correctness until end. Do not adapt exam simulations mid-session.

| Tier | Levels | Pattern complexity | Parameters and formats |
|---|---|---|---|
| 1 | 1–5 | one basic rule | small positive integers, next element |
| 2 | 6–10 | additional simple families | missing elements, modest ranges |
| 3 | 11–15 | alternating/differences | more steps, plausible distractors |
| 4 | 16–20 | interleaved/composed | negatives or fractions when relevant |
| 5 | 21–25 | multi-rule reasoning | bounded composition, mixed formats |

Each test defines its own feasible mapping; do not force unsupported patterns. Mix eligible families with weighted shuffle bags; avoid immediate repeats when >=2 eligible; target >=3 families/session when available; cap one family at 40% when feasible; track recent accepted fingerprints (e.g. last 100 per test) and persist bounded history. If pool exhausted relax history window only, never within-session uniqueness or correctness. Track format diversity too. Balance correct answer positions over batches statistically, not predictable cycles. Adaptive practice P1: use recent per-pattern error counts and sample size, increase under-practiced patterns with cap, retain exploration; no AI or inferred personality. Empirical calibration later via consensual research, difficulty item success/time, reliability and bias evaluation; no telemetry by default.

## 9. Sessions, scoring and storage

States: initialized -> instructions -> running -> completed -> scored -> persisted; running can transition to interrupted or abandoned. Explicit state machine; invalid transitions rejected. Practice may pause on background; timed session counts elapsed while backgrounded according to a documented monotonic deadline, but if process death prevents trustworthy elapsed reconstruction mark interrupted, offer restart or practice-only resume; never silently reset timer. Use injected monotonic clock for live timing, wall time only for history. Idempotent finalize transaction, lock double taps and late responses, handle rotation, incoming call, low memory and app kill. Autosave after accepted answer; never award unlock on abandoned sessions.

Objective score = correct/total eligible questions, unanswered counted separately and as not correct in denominator; report answered accuracy separately if useful. Drill score: attempts, correct, errors, skipped, throughput per minute and per-interval counts; no psychometric inference. Practice explanations are original and verifiable. No combining incompatible scores into a single IQ. Compare trends only within same test/profile/scoring version; label changes.

SQLite tables (proposed):
- `sessions(id PK, test_id, level, mode, seed, generator_version, profile_version, dataset_version, scoring_version, state, started_at, ended_at, elapsed_ms, result_json)`
- `items(session_id FK, ordinal, fingerprint, pattern_id, snapshot_json, PRIMARY KEY(session_id,ordinal))`
- `answers(session_id, ordinal, response_json, is_correct, elapsed_ms, PRIMARY KEY(session_id,ordinal))`
- `progress(test_id,level,best_score,completed_count,unlocked, PRIMARY KEY(test_id,level))`
- `settings(key PK,value_json)`; `recent_fingerprints(test_id,fingerprint,last_seen)` bounded by policy.
Enable foreign keys; use transactions for finalize, migrations with fixtures, indexes on history time/test and fingerprint lookup. Delete user history atomically (including progress and recent fingerprints), distinguish settings reset. No personal identifier required. Local data not automatically encrypted beyond OS sandbox; don't claim otherwise. Review platform backup defaults, opt out of sensitive history backups where feasible and document limitations. Export optional P1, explicit user action and plain warning if unencrypted. No secrets in repository.

## 10. CPNS and BUMN blueprint governance

Do not hardcode an annual exam format globally. Blueprint has id, cycle/year, official URL, publication/effective dates, sections, question counts, duration, scoring policy, version, reviewer and status. Only activate verified blueprint with sufficient approved content. Historical example: KepmenPANRB 321/2024 specified 110 SKD questions (30 TWK, 35 TIU, 45 TKP); TWK/TIU correct 5, wrong/unanswered 0; TKP options 1–5, unanswered 0. Reference https://jdih.menpan.go.id/ and historical government-hosted document https://www.kemhan.go.id/ropeg/wp-content/uploads/2024/08/Kepmenpanrb-No-321-Th-2024-ttg-NAB-SKD-Pengadaan-PNS-Th-2024.pdf ; this is historical, not a current 2026/2027 format. Do not ship a full simulator until complete rules, duration, exceptions, content and current cycle reviewed. FHCI 2025 announcement lists TKD, AKHLAK, national insight, English and learning agility: https://fhcibumn.com/gallery/news/rekrutmen-bersama-bumn-2025-resmi-dibuka-lebih-inklusif-merangkul-disabilitas-hingga-semua-suku-di-nusantara-SoL2AD . Historical reference only; not a source of official question banks. Show independent practice disclaimer and applicable year.

## 11. UX and visual identity

Use existing original H-step icon. Palette charcoal #18191C, ivory #F3F1E8, electric lime #CCFF00 (accent on dark surfaces; accessible dark ink on lime; not lime text on ivory). UI should be focused, not glossy icon effects everywhere. System fonts initially; avoid bundled font families unless necessary. Screen flow: home/catalog -> test detail -> level select -> instructions/example -> session -> result -> review; history/settings secondary. Catalog shows only available tests, labels modes and approximate duration. No fake streaks, empty dashboard or unnecessary onboarding. Clear primary action and back behavior, confirmation for abandoning timed session, safe areas, keyboard avoidance, scrollable large text. Touch targets at least 48 logical px where possible; test screen reader, contrast (WCAG AA as design target), reduced motion, light/dark. No emoji navigation, decorative gradients, generic repeated cards, excessive animation or AI copywriting. Distinct loading/empty/error states with recovery. Progress and score never rely on color alone. Indonesian microcopy plain and respectful; localization via ARB, not hardcoded UI strings. App icon assets must meet platform masking/safe zone requirements; verify on physical launcher; existing icon is branding draft, not certified final asset.

## 12. Performance budget and measurement

Provisional goals, not benchmarks: Android split APK <=20 MB, cold startup <=1.5s on named mid-range device, standard generator p95 <=10ms (complex puzzles separately budgeted), 60fps at 60Hz, steady-state PSS target <=100MB subject to Flutter baseline, zero network during assessment. Measure release builds on physical devices, record model/OS/ABI/build hash; separate compressed download, installed size and PSS/RSS. Record at least 10 cold starts, median/p95 with sample count, generator 1k+ cases, frame timing and memory over repeated sessions. Use Flutter DevTools and `flutter build apk --split-per-abi --analyze-size` only if current CLI supports combination; otherwise measure per-ABI and analyze separate builds. Minimize raster assets; compress branding, avoid heavy animations and runtime ML. Lazy load content, paginate history, cap retry/time budgets; cache only small immutable objects. No premature Rust migration. References: https://docs.flutter.dev/perf/app-size and https://docs.flutter.dev/perf/best-practices .

## 13. Testing strategy and release gates

Pure unit tests: every family with curated fixtures, independent solver, edge cases (zero, overflow, negative, fraction reduction, ambiguity, duplicate choices, symmetry). Golden PRNG vectors across platforms and versions. Property-style tests: >=1,000 seeds per shipped family/profile on CI or scheduled suite; smaller deterministic smoke suite per change; assert answer validity, range, unique choice IDs and values, stable serialization, bounded retries, no intra-session duplicates. Include adversarial cases designed to fail validator; mutation tests where useful. Never count tests that merely re-run the same generator as independent verification. Inspect sample items manually at each tier. Track generation failure rate and coverage; release gate zero known invalid items in tested corpus, not a proof of universal correctness. Record denominators and failures; reject regressions.

Widget tests: catalog, selection, input, result, retry, large text, screen reader semantics, orientation, dark/light. Golden tests for key screens and visual scenes if stable rendering environment; do not blindly update goldens. Integration: airplane mode full path, timed timeout, interruption, process restart, persistence, duplicate tap, navigation back, delete history, migration, low-memory recovery, installation/update. Physical Android smoke before APK claim; iOS simulator/device build separately before compatibility claim. Accessibility manual audit. CI: format check, static analyze, engine tests, Flutter tests, debug build; release build job only with proper tooling. Check licenses and secrets. Test output and CI status must be real.

Severity: S0 crash/data loss/wrong answers/privacy/license issue = block; S1 broken primary flow/timer/accessibility barrier = block; S2 cosmetic or minor usability = document and schedule. No knowingly wrong question ships. Hide failing module instead of bypassing tests. Definition of done includes implemented requirements, tests, reviewed data, docs, actual verification and no placeholders.

## 14. Security, privacy and ethical boundaries

No network permission unless genuinely needed and documented; platform tooling may require dev-only networking, verify release manifests. No analytics SDKs, ads, external fonts or remote config. Validate imported content against size/schema bounds, no executable code or arbitrary file paths. Pin dependencies and lockfiles, scan advisories and licenses. Never log personal answers in release. Error logs local/minimal, share only explicit user consent. No hiring suitability score, clinical label, IQ conversion, or official endorsement. Do not coach users to fake personality responses. Handle harmful/bias-prone content via review and issue reporting without collecting sensitive data by default. Store privacy notice and security reporting contact only when owner provides it; do not invent contact.

## 15. Execution roadmap: 24-hour alpha

Relative hours from actual implementation start; previous deadline was 11 Dec 2026 10:35 WIB, do not silently extend it. Reduce scope if remaining time is shorter. Budget includes rest and release buffer; no promise of store approval.

| Window | Work | Gate |
|---|---|---|
| H0–1 | Inspect repo, reconcile docs, verify Flutter/SDK, decide license, lock scope | toolchain and owner blockers documented |
| H1–3 | Flutter scaffold, theme, routing, engine package, CI | app boots, first tests run |
| H3–6 | Numeric sequence vertical slice, PRNG, validator, session, scoring | one complete offline exercise |
| H6–9 | Arithmetic, letter sequence, diversity and levels | 3 validated generators; replay changes items |
| H9–12 | Figural rotation, character checking; rapid addition only if stable | no exposed broken modules |
| H12–14 | Local storage, history, deletion, interruption handling | persistence and timer tests |
| H14–20 | Rest / contingency | checkpoint, no unsafe all-night requirement |
| H20–22 | QA, accessibility, release profiling, fixes | all critical gates pass |
| H22–24 | APK, documentation, release notes, owner review | verified artifacts only; iOS limitations stated |

If time insufficient: ship minimum vertical slice (numerical sequence, arithmetic, letter sequence) with session/review/local history; defer complex visuals, 100 levels, verbal, full CPNS/BUMN, adaptive practice. If critical gates fail, label developer preview, not stable release. Post-alpha: expand P1 families and content ingestion, calibration research, accessibility polish, iOS verification, P2 regulated/subjective content review. Each expansion is a separate issue with acceptance criteria.

## 16. GitHub, distribution and maintenance

Maintain README centered branding/tagline, factual badges, screenshots only from actual builds, quick start, feature status, privacy, roadmap, license, acknowledgements and centered footer. Use `AGENTS.md` to instruct coding agents to read this master file. Issue templates: bug (test/pattern, seed, versions, expected/actual, optional redacted screenshot), generator proposal (rule, validator, fixtures, license), data issue (source/manifest). PR checklist: tests, license, migration, accessibility, no fake claims. Owner verifies git identity; no AI co-author trailers or bot commits; no direct push without authorization. Keep secret signing credentials outside repo; owner handles signing and publishing. Build Android debug for smoke and signed release APK/AAB for distribution. iOS requires macOS/Xcode or authorized macOS CI and signing; TestFlight/App Store review external. GitHub Releases attach verified assets/checksums, version and known limitations. Store listings avoid official affiliation, declare data practices accurately, check current policies and fees at submission. Version app semantically; independently version engine, content, blueprint and score policies. Migrate old snapshots without changing past scores. Maintain changelog; prioritize correctness/security and data licensing reports.

## 17. Codex working agreement

Before each task: read this file, AGENTS.md and relevant existing code; inspect git status, do not overwrite user changes. State scope and acceptance criteria; implement smallest working vertical slice; add tests and run actual available commands; report results, failures and blockers; update docs when behavior changes. Do not install unknown dependencies, run destructive commands or publish without permission. Do not create empty modules to make architecture look impressive. Avoid invented APIs or data. If dataset is unavailable, block content module, continue original procedural modules. If deadline conflicts with correctness, reduce scope. Be unreasonably ambitious about quality, not feature count.

First task: initialize Flutter only if scaffold absent, implement pure Dart seeded numerical sequence engine with arithmetic/geometric/increasing difference families, independent validator and tests; connect one catalog-to-result flow. Do not build every screen or all generators in a single unreviewed change.

## 18. Source references and unresolved decisions

Verified source pages consulted 2026-12-10: Flutter architecture https://docs.flutter.dev/app-architecture/guide ; performance https://docs.flutter.dev/perf/best-practices ; size https://docs.flutter.dev/perf/app-size ; Wordnet Bahasa https://wn-msa.sourceforge.net/eng/index.html ; Kaikki https://kaikki.org/idwiktionary/ ; IPIP https://ipip.ori.org/newPermission.htm ; FHCI historical announcement above. CPNS historical PDF search extract consulted; full document not audited in this guideline. Verify full official rules before implementing blueprint. No external dataset has been downloaded, imported, reviewed or shipped by this document. No Flutter build or benchmark has been performed. Pending owner decisions: final code/content license, device targets and bundle IDs, store accounts/signing, final icon asset adaptation, explicit permission for committing, exact MVP deadline remaining, future monetization (none now). Pending engineering decisions: pinned SDK, dependency versions, exact PRNG algorithm/golden vectors, SQLite adapter and migration, per-family numeric limits. Resolve in implementation ADRs before reliance; do not invent results.
