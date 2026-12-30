# App Store Metadata Draft - Compile Errors: Out of Order

## Identity

- Book 13 of Compile Errors: Volume II
- App name (28 chars): Compile Errors: Out of Order
- Subtitle: Inequality Logic Puzzle
- App Apple ID: pending
- Bundle ID: com.lixing.compileerrorsoutoforder
- SKU: outoforder-ios-001
- Version: 1.0
- Primary category: Games / Puzzle
- Secondary category: Games / Board
- Age rating: 4+
- Price: USD 2.99
- Supply: all territories except China mainland
- Copyright: 2026 Xing Li

## Promotional text (167 chars)

Raise a figure. Read the wedge. Tap a cell to lift its figure around the wheel until every row and column holds 1..N and every wedge agrees. 90 proofs, daily, offline.

## Description

Raise a figure. Read the wedge.

Out of Order is a calm, premium Futoshiki logic puzzle set in a proof room after dark. Every row and column must hold the figures 1 through N exactly once, and every wedge between neighbours points to the larger figure. A few cells are printed and fixed. Tap a movable cell and its figure climbs one step around the wheel: 1 becomes 2, and N wraps back to 1. The proof passes as soon as every line and every wedge agrees.

No guessing and no timer. Each proof was built from a Latin square and accepted only when a solver confirmed exactly one answer, then re-checked by an independent solver. The message line names the first repeated figure or broken wedge in words, so careful reading beats trial and error.

- 90 campaign proofs across six chapters, from four-by-four reading desks to the six-by-six final press.
- 366 daily proofs, one seeded sheet for every calendar date of the leap-year cycle, including 29 February. No streaks and no timer.
- Eight Press Notes filed by passing chapter openers and two late proofs.
- Pass at par for CLEAN PROOF, within four extra taps for WORKING PROOF, or inside the budget for HEAVY PROOF.
- Unlimited UNDO and RESTART, plus a HINT that names the first cell still different from the answer and how many taps it needs, without moving it for you.
- One local save file. No account, no analytics, no network, no ads and no in-app purchases.

Every campaign proof and daily proof is independently checked for exactly one answer. Warm cream proof paper, a deep aubergine proof room, coral wedges and synthesized proof-room tones: a quiet puzzle for a coffee break or a long evening.

## Keywords (88 chars)

puzzle,logic,numbers,grid,latin,futoshiki,math,brain,offline,daily,calendar,calm,premium

## URLs

- Support URL: https://lm203688.github.io/outoforder/support.html
- Privacy Policy URL: https://lm203688.github.io/outoforder/privacy.html
- Marketing URL: https://lm203688.github.io/outoforder/

## What's New in 1.0

Initial release.

## App Privacy

Data Not Collected. No tracking, no third-party SDKs, no account. Local save only.

## Review notes (Guideline 2.1 hardening)

PURPOSE AND PLAY: Out of Order is a solo, fully offline inequality Latin-square puzzle for general audiences. Each proof is an N by N grid, N from 4 to 6, with a few printed cells and a scatter of inequality wedges between neighbours. Every row and column must hold 1..N once and every wedge must agree. Tap a movable cell to raise its figure one step around the wheel 1..N (N wraps to 1). Printed cells carry a dot and never move.

FIRST THREE ACTIONS: On first launch an automatic coach card explains the rule with a 3x3 before-and-after example. Tap OPEN THE FIRST PROOF to open proof 1 (the 3x3 mark on the title screen is only artwork). Proof 1 is 4x4 with opening rows 3 1 2 4 / 4 3 2 2 / 3 1 3 1 / 1 3 4 4; cells row 2 col 3, row 3 col 1, row 3 col 2, row 4 col 2 and row 4 col 4 are printed and fixed. Tap row 1 col 1 once: 3 rises to 4, the HUD reads TAP 01 / 19, and the message names the next fault. Tap HINT: the message reads ROW 1 COL 1 SHOULD BE 4 / 1 TAPS and the cell is outlined without moving.

COMPLETION CONDITION: A proof passes when every row and column holds 1..N once, every wedge holds and printed cells are unchanged. The overlay shows PROOF PASSED with CLEAN PROOF (at par), WORKING PROOF (within four extra taps) or HEAVY PROOF (inside the budget), then NEXT, AGAIN and INDEX. Proof 1 par is 11 and budget is 19. Taps cost one each; UNDO lowers the last cell one step and refunds one tap; RESTART returns the opening. If taps reach the budget first, the card reads INK SPENT, with UNDO and RESTART always available. PROOF INDEX lists six chapters and 90 proofs. PRESS NOTES lists eight notes. HOW TO PASS A PROOF explains five rules. SETTINGS toggles sound and offers two-tap erase. DAILY PROOF opens today's seeded proof. All content is included.

NO ACCOUNT: No login, sign-up, email, purchase, subscription or age gate. Every proof, daily proof, note and tone is on the device.

OFFLINE AND PRIVATE: No network requests, no ads, no analytics, no third-party SDK, no data collection. Progress is one local JSON file; erasing it in SETTINGS needs a second confirming tap.

SUPPLY: Available in all App Store territories except China mainland.

RESET: SETTINGS has ERASE PROGRESS. First tap arms confirmation, second clears the local save and returns to title. Deleting and reinstalling also resets progress.

ACCESSIBILITY: All controls and tappable cells are at least 44 logical pixels. Text contrast meets targets. State uses text, shape and position as well as colour: printed cells carry a dot and tinted fill; wedges are shapes opening toward the larger figure; conflicts are written out in the message line; the hinted cell has a coral outline. Layout reflows for standard and tall phones and tablets.

Review recording: pending; attach a COMPLETE demonstration recording to this version in App Store Connect and update this paragraph before submission. It should show the coach, proof 1, a cell tap, HINT, UNDO, RESTART, INK SPENT recovery, PROOF PASSED, PROOF INDEX, PRESS NOTES, HOW TO PASS A PROOF, DAILY PROOF and SETTINGS.

## Screenshots

- iPhone 6.9": store/iphone-01.png through store/iphone-08.png (1320x2868). Frame 1 is proof 8 midway with the proof HUD and live wedge marks.
- iPad 13": store/ipad-01.png through store/ipad-06.png (2064x2752). Frame 1 is proof 16 midway on a 5x5 sheet.

## Build

- Godot 4.8, Xcode 27 / iOS 27 SDK archive, iOS 16.0 minimum, portrait only.
- Build 1: pending archive and upload.
- Review submission: pending.
- Guideline 2.1 review recording: pending.
- Guideline 2.1 review notes: this draft is the source for the ASC reviewDetail notes and must remain under 4,000 characters.
