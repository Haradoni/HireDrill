# Rotation and character checking version 1

Two catalog entries reuse the versioned scheduler, untimed practice flow, scoring, review and per-exercise progression. The engine constructs all content locally.

## Figural rotation

Each stimulus is a connected figure on a fixed five-by-five grid. The generator grows the shape from the center and constructs options with repeated clockwise quarter turns. The independent oracle reconstructs all four orientations from destination-to-source coordinate mappings. It rejects any shape with duplicate orientations and confirms the answer for the net rotation. Screen readers receive the grid dimensions and occupied coordinates.

Levels introduce clockwise quarter turns, half turns, counterclockwise quarter turns and two successive rotations. Higher tiers generally contain more filled cells. Rotation by 45 degrees is deferred because this square-cell representation preserves geometry exactly only at multiples of a quarter turn.

## Character checking

Beginner levels present a reference set and a reordered sample with one glyph removed. The oracle checks set membership, uniqueness, and the missing glyph. Later levels also ask how often a target appears in a short generated stream. The oracle independently counts all occurrences. Difficulty increases reference size and stream length. The UI presents both formats untimed while the timed-session infrastructure is pending.

Rapid addition is outside this checkpoint because its interval-based input and scoring differ from multiple-choice practice.
