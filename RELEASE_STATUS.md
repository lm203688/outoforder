# Release Status - Compile Errors: Out of Order

## Current state

- Book 13 of Compile Errors: Volume II
- Version: 1.0
- Bundle: com.lixing.compileerrorsoutoforder (ASC bundle resource 7H3F5Y5V83)
- SKU: outoforder-ios-001
- App Apple ID: 6854370592
- ASC app version ID: f6916dbb-d06a-4697-b2d4-47eb408edd5f
- Public App Store link after approval: https://apps.apple.com/app/id6854370592
- GitHub repo: https://github.com/lm203688/outoforder
- Pages: https://lm203688.github.io/outoforder/ ; index, privacy.html and support.html return HTTP 200
- CI: run 52845869548 success; Pages build run 52845861290 success
- iOS archive pipeline: run 52847586707 success (Xcode 27 on GitHub macOS runner)
- Build 1: 26f2c77e-a376-4c0f-bd3e-871652973a58, VALID, iOS 16.0 minimum, usesNonExemptEncryption=false, bound to version 1.0
- ASC metadata: written; description 1655 chars, keywords 88 chars, promotional text 167 chars, support and marketing URLs set, copyright 2026 Xing Li, price USD 2.99, age rating 4+, content rights DOES_NOT_USE_THIRD_PARTY_CONTENT
- Categories: GAMES primary; GAMES_PUZZLE and GAMES_BOARD submitted through setup; games-only scope respected
- Privacy: App Store privacy published as Data Not Collected; privacy policy URL https://lm203688.github.io/outoforder/privacy.html
- Availability: 175 territories total, 174 available; mainland China CHN is the only unavailable territory; HK, MO, TW and all other storefronts available
- Screenshots: 8 iPhone 6.9-inch and 6 iPad 13-inch, 14/14 assetDeliveryState COMPLETE
- Review recording: review-lab run 52847545030 success; artifact 18280278214; outoforder-1.0-review-recording.mp4, 720x1280, 121.05 s, md5 8dc9181ae01e0723e743c699afaf8d3d; ASC attachment 03591368-d675-4e6c-af60-aeb7c56a4ad0 COMPLETE
- Review detail: 4bef5d2e-1db2-4f26-8ff2-a65ae040d05c, notes 3740 chars, demoAccountRequired=false, 9. Review recording present, no pending paragraph
- Submission: 7191965d-ee3f-4b83-9fd6-c5c59bf297a7, state WAITING_FOR_REVIEW, submittedDate 2026-12-30T22:10:23.361Z
- Version state: WAITING_FOR_REVIEW (appStoreState and appVersionState)

## Local verification completed

- Rules: `RULES PASS checks=196634 fails=0`.
- UI smoke: `SMOKE PASS 4326 checks, 0 fails`.
- Independent level verification: `CAMPAIGN 90/90 unique, DAILY 366/366 unique`, `VERIFY OK`.
- Captures: 14 standard (360x640), 14 tall (360x780) and 14 wide (480x640), all inspected by eye.
- Store frames: 8 iPhone (1320x2868) and 6 iPad (2064x2752), all inspected by eye.
- Icon and web icon: 1024x1024 RGB, identical hash.
- Pages: `PAGES PASS: 3 pages, 12 gallery shots, ASCII guard, icon, 14 store frames, 42 captures, export preset, docs`.
- Shared Godot quality gate: `SUMMARY fails=0 warns=0`.
- Review recording driver log: coach -> proof 1 with INK SPENT and recovery -> clean solve 11/11 -> proof 2 clean 13/13 -> proof 8 clean 19/19 -> index, notes, manual, daily 2026-12-31 clean 74/74 -> settings -> title. Raw capture trimmed from 130.00 s to 121.05 s to remove launch black frames and the Godot splash.
- GDD, metadata draft, README, CI workflow and ignore rules written.

## Gate log

1. PASS: tools/check_pages.py and shared Godot quality gate completed with zero FAIL and zero WARN before pushing.
2. PASS: GitHub repository and Pages deployed; index, privacy and support verified HTTP 200; CI and Pages builds succeeded.
3. PASS: bundle and ASC App record created; metadata, age rating, price, availability, privacy, review notes and 14 screenshots written and verified.
4. PASS: Xcode 27 iOS archive workflow uploaded Build 1; build processed VALID and was bound to version 1.0; review recording recorded, trimmed, uploaded, marked COMPLETE and documented; 1.0 submitted for review.
5. PENDING: read-only monitoring until Apple returns a verdict. Do not edit the binary or metadata while WAITING_FOR_REVIEW. On READY_FOR_SALE share https://apps.apple.com/app/id6854370592, perform the Windows local backup under Desktop > Applications > Games > iOS game backups > OutOfOrder (zip plus extracted project, excluding .git, .godot, build caches and all keys, tokens and credentials; update backup manifest and checksum JSON), and calibrate the postmortem with real ASC data only. On a rejection, read the reason read-only and prepare a new version or corrected submission lane.

## Constraints

- English only across UI, comments, metadata and pages.
- Zero cost, offline, no ads, no in-app purchases, no accounts.
- Xcode 27 / iOS 27 SDK for new builds; Godot 4.8; iOS 16.0 deployment target.
- Never edit an in-review binary or metadata while WAITING_FOR_REVIEW.
- Every new build is GAMES category only; do not touch utility or calculator apps.
