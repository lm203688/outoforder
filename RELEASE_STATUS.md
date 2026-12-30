# Release Status - Compile Errors: Out of Order

## Current state

- Book 13 of Compile Errors: Volume II
- Version: 1.0
- Bundle: com.lixing.compileerrorsoutoforder (not yet registered in App Store Connect)
- SKU: outoforder-ios-001
- App Apple ID: pending
- GitHub repo: pending
- Pages: pending deployment; expected at https://lm203688.github.io/outoforder/
- CI: pending first push
- iOS archive pipeline: pending
- ASC metadata: draft complete; not yet written to App Store Connect
- Review recording: pending
- Build 1: pending archive and upload
- Submission: pending

## Local verification completed

- Rules: `RULES PASS checks=196634 fails=0`.
- UI smoke: `SMOKE PASS 4326 checks, 0 fails`.
- Independent level verification: `CAMPAIGN 90/90 unique, DAILY 366/366 unique`, `VERIFY OK`.
- Captures: 14 standard (360x640), 14 tall (360x780) and 14 wide (480x640), all inspected by eye.
- Store frames: 8 iPhone (1320x2868) and 6 iPad (2064x2752), all inspected by eye.
- Icon and web icon: 1024x1024 RGB, identical hash.
- Pages: index, privacy and support written with engine-derived board facts; local validation pending.
- GDD, metadata draft, README, CI workflow and ignore rules written.

## Next gates

1. Run tools/check_pages.py and the shared Godot quality gate; fix any FAIL or WARN before pushing.
2. Push to GitHub lm203688/outoforder, enable Pages, verify index, privacy and support return HTTP 200 and CI passes.
3. Register bundle and create ASC App record; fill metadata, categories, age rating, price USD 2.99, availability excluding China mainland, Data Not Collected privacy and 14 screenshots.
4. Add Xcode 27 iOS archive workflow, upload build 1, record and attach a COMPLETE review recording, update review notes, submit 1.0 for review.
5. Monitor read-only until outcome. On READY_FOR_SALE share the App Store link and create the Windows local backup under Desktop > Applications > Games > iOS game backups > OutOfOrder (zip plus extracted project, excluding .git, .godot, build caches and all keys, tokens and credentials, updating the backup manifest and checksum JSON), then calibrate the postmortem with real ASC data only.

## Constraints

- English only across UI, comments, metadata and pages.
- Zero cost, offline, no ads, no in-app purchases, no accounts.
- Xcode 27 / iOS 27 SDK for new builds; Godot 4.8; iOS 16.0 deployment target.
- Never edit an in-review binary or metadata while WAITING_FOR_REVIEW.
- Every new build is GAMES category only; do not touch utility or calculator apps.
