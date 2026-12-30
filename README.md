# Compile Errors: Out of Order

Book 13 of Compile Errors: Volume II. A calm inequality Latin-square puzzle for iPhone and iPad, built with Godot 4.8.

## What it is

Each proof is an N by N grid of figures, N from 4 to 6, with a few printed cells and inequality wedges between neighbours. Every row and column must hold 1..N exactly once and every wedge must agree. Tap a movable cell to raise its figure one step around the wheel; N wraps to 1. Printed cells carry a dot and never move. Every stored proof has exactly one answer, proven by exhaustive search.

- 90 campaign proofs across six chapters of 15, from 4 x 4 reading desks to a 6 x 6 final press.
- 366 seeded daily proofs, one per calendar date of the leap-year cycle including 29 February.
- 8 Press Notes, all reachable through campaign progress.
- Par is the sum of upward taps from opening to answer, so it is the minimum taps; budget is par plus eight.
- Every movable tap raises the cell one step and costs one tap. UNDO lowers the last cell and refunds one tap; RESTART returns the opening.
- Pass at par for CLEAN PROOF, within four extra taps for WORKING PROOF, otherwise HEAVY PROOF.
- HINT names the first cell different from the answer and how many taps it needs; it never moves a cell.
- Offline, English only, no ads, no accounts, no in-app purchases.

## Project layout

- `scripts/engine.gd` - pure rules: values, wedges, wheel cycle, pass check, first conflict, hint and rating.
- `scripts/main.gd` - custom-drawn Godot UI, save file, audio synthesis and navigation.
- `scripts/capture_shots.gd` - deterministic pointer-driven screenshot capture.
- `data/levels.json` - 90 campaign proofs, 366 daily proofs, 8 notes, 6 chapters.
- `tests/test_rules.gd` - 196,634 rule assertions over all 456 proofs.
- `tests/smoke_ui.gd` - 4,326 pointer and layout checks including all 90 proofs.
- `tests/dump_web_facts.gd` - exports concrete web board facts through the shipping engine.
- `tools/gen_levels.py` - deterministic generator with unique-answer gate and daily fallback.
- `tools/verify_levels.py` - independent solver and checker that does not import the generator.
- `tools/make_icon.py` - 1024x1024 RGB opaque icon renderer.
- `tools/make_store_shots.py` - 8 iPhone and 6 iPad App Store frames.
- `tools/make_web_shots.py` - 12 JPEG gallery images for GitHub Pages.
- `tools/make_contact_sheet.py` - contact sheet of the 14 standard captures.
- `tools/check_pages.py` - pages, assets, ASCII guard, store frames and export-preset validation.

## Reproduce

```powershell
python tools/gen_levels.py
python tools/verify_levels.py
python tools/make_icon.py
python tools/make_store_shots.py
python tools/make_web_shots.py
python tools/make_contact_sheet.py
python tools/check_pages.py
```

Godot checks:

```powershell
godot --headless --path . --import
godot --headless --path . --script tests/test_rules.gd
godot --headless --path . --quit-after 180000 --script tests/smoke_ui.gd
```

Screenshot capture uses `XZ_SHOT_DIR` and `XZ_SHOT_TAG`, at 360x640, 360x780 and 480x640.

## Shipping identity

- App Store name: Compile Errors: Out of Order (28 characters)
- Bundle ID: com.lixing.compileerrorsoutoforder
- SKU: outoforder-ios-001
- Price: USD 2.99
- Primary category: Games / Puzzle
- Pages: https://lm203688.github.io/outoforder/
- Privacy: https://lm203688.github.io/outoforder/privacy.html
- Support: https://lm203688.github.io/outoforder/support.html
- Save file: user://struck_proof_save.json
- Supply: all territories except China mainland

- App Apple ID: 6854370592
- App Store link after approval: https://apps.apple.com/app/id6854370592
- Release state: version 1.0 submitted, WAITING_FOR_REVIEW; exact IDs, build, recording and verification facts are recorded in RELEASE_STATUS.md.
