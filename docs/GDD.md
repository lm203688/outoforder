# Game Design Document - Compile Errors: Out of Order (Book 13)

## 1. Identity

- Series: Compile Errors: Volume II, Book 13.
- Title: Compile Errors: Out of Order.
- Installment theme: a proof room after dark; aubergine room, coral press lamp, warm cream proof sheet.
- Bundle ID: com.lixing.compileerrorsoutoforder.
- SKU: outoforder-ios-001.
- Platform: iPhone and iPad, portrait, iOS 16.0+, Godot 4.8, Xcode 27 / iOS 27 SDK for the archive.
- Business model: premium paid game, USD 2.99, no ads, no in-app purchases, no account, no network, English only.
- Supply: all App Store territories except China mainland.
- Save file: user://struck_proof_save.json.

## 2. Puzzle family choice

Books 01 through 12 used: seven-segment stroke toggles, date zero padding, odd-coin search, token repair, wheel ciphers, dish diffusion, mirror light paths, skyscrapers, tents and trees, Shizaku, missing-zero subset sums and row-rotation column sums. Book 13 needed a new family that is neither a rotation re-skin nor a subset-sum re-skin.

Chosen family: Futoshiki, the inequality Latin square. Every row and column must hold 1 through N exactly once and every adjacent inequality wedge must hold. A small number of printed cells are fixed. Tapping a movable cell raises its figure one step around the cycle 1..N (N wraps to 1). This family is new to the series, is instantly readable as a logic sheet, and has a short tap verb that differs from dragging, rotating or placing.

Rejected alternatives: Hitori (unique-solution generation was too expensive and random Latin squares produced too many multi-solution sheets), and plain Latin-square completion without wedges (too close to a generic Sudoku and too easy at 4x4).

## 3. Core rules

- Grid size N is 4, 5 or 6.
- A grid is passed when `is_solved` confirms: every row is a permutation of 1..N, every column is a permutation of 1..N, every printed cell still equals its printed figure, and every horizontal and vertical wedge agrees with its two neighbours.
- Wedge encoding: hsign[r,c] = 1 means left < right; -1 means left > right; 0 means no wedge. vsign[r,c] = 1 means above < below; -1 means above > below; 0 means no wedge. The UI draws the open side toward the larger figure.
- Movable tap: cycle_value increments (v mod N) + 1; uncycle_value is the exact inverse. Printed cells never move and tapping one costs no tap.
- Opening: generated from the solved Latin answer by backing each non-printed cell down 1..dist_max steps, so the opening is never already solved.
- Par: sum of upward steps from opening to answer, equal to the minimum number of upward taps. Budget: par + 8.
- Rating: taps <= par is CLEAN PROOF; par+1 through par+4 is WORKING PROOF; par+5 through par+8 is HEAVY PROOF.
- Failure: when taps reach budget without a pass, the card locks into INK SPENT until UNDO refunds one tap or RESTART returns the opening.
- HINT: first movable cell (row-major) whose figure differs from the answer, reported as `ROW r COL c SHOULD BE v / d TAPS.`; costs no tap and never moves a cell.
- Message line: `first_conflict` reports ROW r HOLDS TWO v's, COLUMN c HOLDS TWO v's, MARK AT ROW r COL c IS BROKEN, MARK BELOW ROW r COL c IS BROKEN, or NO CONFLICT YET.

## 4. Content structure

- 90 campaign proofs in 6 chapters of 15.
- 8 Press Notes unlocked by passing proofs 1, 16, 31, 46, 61, 76, 79 and 90.
- 366 daily proofs keyed MM-DD including 02-29, 183 five-by-five and 183 six-by-six, generated from seed 20270202 with fixed daily fallback retries.
- Data file: data/levels.json, 197,407 bytes.

| Chapter | Name | Size | Signs | Printed | Notes |
|---|---|---|---|---|---|
| I | The Reading Desk | 4x4 | 7-8 | 2-3 on most, first proof has 5 | Warm-up; proof 1 par 11, budget 19 |
| II | The Margin Rail | 5x5 | 13-15 | 1-2 | Printed hints thin out |
| III | The Correction Table | 5x5 | 15-17 | 1 | Denser wedge rail |
| IV | The Ink Stone | 5x5 | 17-19 | 0 | Wedges alone |
| V | The Night Proof | 6x6 | 26-30 | 1-2 | Six by six |
| VI | The Final Press | 6x6 | 29-33 | 0-1 | Densest final proofs |

Daily proof 06 Jan is six-by-six, par 65, budget 73, 28 signs, no printed cells; opening conflict ROW 1 HOLDS TWO 2s.

## 5. Verification and evidence

### 5.1 Generator and independent solver

- tools/gen_levels.py builds a random Latin square from coprime row/column/symbol permutations, samples adjacent wedges, samples printed cells, and accepts only when its internal bitmask/MRV constraint solver proves a unique solution equal to the source square. Opening offsets use 1..dist_max back-steps and par is computed from those distances.
- tools/verify_levels.py is a separate solver that never imports the generator. It uses MRV plus forward checking over pure value domains and re-checks rules, wedge signs, printed cells, opening non-solved state, par and budget.
- Verified result: `CAMPAIGN 90/90 unique, DAILY 366/366 unique`, `VERIFY OK`.
- Shape/given histogram: 4x4 (2 givens: 5, 3: 9, 5: 1); 5x5 (0: 15, 1: 26, 2: 4); 6x6 (0: 6, 1: 16, 2: 8). Maximum signs by size: 4:8, 5:19, 6:33.
- Par by chapter (min/max/avg taps): 11/24/19.6; 26/41/34.2; 41/55/48.5; 45/56/49.8; 48/61/52.7; 63/82/71.1.

### 5.2 Godot rule tests

- tests/test_rules.gd loads levels.json and runs 196,634 assertions with 0 failures.
- Coverage: all 456 proofs for vector sizes, signs count, Latin rows and columns in the stored answer, printed/opening consistency, exact par, budget = par + 8, wedge accessors and truth, wheel cycle of length N per cell, uncycle inverse, full cycle returning opening; rule-failure branches for duplicate row, duplicate column, broken horizontal wedge, broken vertical wedge, changed printed cell, zero/oversize value and short vector; hint progression from opening to answer for boundary proofs using exact par and a bounded number of calls; rating boundaries; progress helpers.

### 5.3 Godot UI smoke

- tests/smoke_ui.gd runs 4,326 assertions with 0 failures using real pointer events through `_pointer_down`.
- Coverage: fonts and data load; first-run coach; printed cells refuse taps without spending budget; HINT; UNDO; RESTART; failure at exactly budget and lock-out with undo recovery; all title, manual, proof index, notes, settings, daily and erase flows; all 366 daily key lookups; full 90-proof campaign passed end-to-end at par by pointer taps with all 8 Press Notes unlocked; every registered button and every tappable cell is at least 44 logical pixels, inside the viewport, and pairwise non-overlapping on every visited screen.

### 5.4 Screenshots and store frames

- 14 deterministic captures at each of 360x640, 360x780 and 480x640 (42 total), all inspected by eye: title, coach, proof 1 fresh, proof 8 midway, proof 8 passed, proof 16, proof 46, proof 90, proof index, press notes, note detail, manual, daily 06 Jan, settings.
- 8 iPhone 6.9-inch frames at 1320x2868 and 6 iPad 13-inch frames at 2064x2752. iPhone frame 1 is real gameplay with the proof HUD (TAP 02 / 27) and live wedge marks. iPad frames all composed from wide captures.
- Web pages index.html, privacy.html and support.html; concrete board claims on the web come from docs/web_facts.json exported by tests/dump_web_facts.gd through the shipping engine functions, not typed by hand.

### 5.5 Quality gate

- The shared Godot quality gate must report zero FAIL and zero WARN before submission. Review notes must stay under 4,000 ASCII characters, answer the seven Guideline 2.1 questions, and reference a COMPLETE review recording attachment.

## 6. UI, readability and audio

- Palette: BG #1e101a, panel #321c2d, paper #f6ead6, ink #2a1a28, coral #e98467, highlight #ffc59e, red ink #9c2f3d, given tint #ead9bd, teal-accent success #8fd6c0.
- Printed cells carry a dot plus tinted fill; movable cells are plain paper. Wedges are drawn as coral chevrons. The message line states conflicts in words. Cells and buttons are at least 44 logical pixels; 6x6 cells are about 45.8 logical pixels at 360-wide standard.
- Audio is synthesized at runtime; sound can be switched off in SETTINGS.

## 7. Carried gates from Book 12 and Book 13 retrospective

Book 12 gates and how Book 13 meets them:

- New puzzle family not used in Books 01-12: Futoshiki; documented rejection of Hitori and plain Latin square.
- Independent verification of every campaign and daily proof: verify_levels.py reports 90/90 and 366/366 unique.
- More than 30,000 rule assertions: 196,634 assertions.
- Every button at least 44 logical pixels and non-overlapping: checked in UI smoke across all screens plus all cell hit rects.
- 42 screenshots inspected by eye: all 42 read and checked, no clipping or overlap.
- Web content grounded in engine/test fixture: docs/web_facts.json generated by tests/dump_web_facts.gd.
- Quality gate zero FAIL/WARN, review notes under 4,000 characters with 2.1 answers and COMPLETE recording, freeze in-review binary and metadata, calibrate postmortem with real ASC data only.

Book 13 retrospective (verified release facts; launch outcome and App Store metrics are still pending and no numbers are invented):

- What worked: choosing a puzzle family with a local micro-action (raise one figure) and global constraints (Latin rows/columns plus wedges) produced readable boards at 4x4 to 6x6 without any new input gestures; generating from a Latin square and proving uniqueness with a custom solver was reliable after daily fallback retries; an independent value-domain solver caught generator assumptions; the 3-tier screenshot capture caught no layout regressions at 6x6.
- What was hard: early daily generation with 28 signs and zero printed cells exhausted attempts; adding 0..6 extra constraints or one printed cell in the fallback fixed it. The daily hint/progression test initially compared float JSON arrays to int engine arrays; engine helpers normalized values and tests now compare engine outputs.
- Release rehearsal facts: GitHub CI and Pages passed; Xcode 27 archive run 52847586707 uploaded a VALID Build 1 on the first attempt; the real-window review driver run 52847545030 solved proof 1 after INK SPENT recovery at 11 taps, proof 2 at 13, proof 8 at 19 and daily 2026-12-31 at 74. Raw capture was 130.00 s with 2.80 s of launch black plus a 0.60 s Godot splash at the head and 5.55 s of trailing black; trimming to the 3.40-124.45 s window produced a 121.05 s 720x1280 clip with zero black frames at either edge.
- Submission facts: ASC review notes were 3,740 characters after replacing the pending paragraph with the actual recording description; all 14 screenshots and the recording attachment were COMPLETE before submission; privacy was published as Data Not Collected; availability was 174 of 175 territories with only CHN disabled; submission 7191965d-ee3f-4b83-9fd6-c5c59bf297a7 entered WAITING_FOR_REVIEW with 1.0 on 2026-12-30T22:10:23.361Z.
- Next-game gates carried forward: keep independent solver cross-check mandatory; keep a machine-generated web facts fixture; keep 44 px minimum for dynamic cell grids; inspect raw recording frame luma before upload so launch black and engine splash never reach review; verify submission IDs and attachment states from API readback; write postmortem only with verified facts, and mark launch metrics as hypotheses until App Store Connect reports them.
- Launch hypotheses to test with real data after release: players will prefer 4x4/5x5 warm-up pacing over 6x6 density; the one-tap wheel will reduce first-session confusion relative to rotation; daily retention without streaks is unknown and must be measured from real ASC figures, not assumed.

## 8. Release record and pending outcome

- PASS: pushed to GitHub lm203688/outoforder; Pages index, privacy and support return HTTP 200; CI run 52845869548 success.
- PASS: ASC App 6854370592 created with bundle com.lixing.compileerrorsoutoforder; metadata, price USD 2.99, age rating 4+, Data Not Collected privacy, 174-territory availability (CHN excluded), review notes and 14 screenshots written and verified.
- PASS: Build 1 VALID and bound; review recording attached COMPLETE; 1.0 submitted and read back as WAITING_FOR_REVIEW.
- PENDING: Apple review verdict. Keep the binary and metadata frozen while in review. On READY_FOR_SALE share https://apps.apple.com/app/id6854370592, perform the Windows local backup into the OutOfOrder folder under the iOS game backup directory on Desktop (zip plus extracted project, manifest and checksums), and update this retrospective with real ASC data. On rejection, read only and follow the rejection triage lane before any new version write.
