# Amendment log

Add items here during app review. Claude reads this at session start and works
through the "Ready to action" list. Plain English, no special format needed.

**Conventions:**
- Each item is timestamped when requested and when completed.
- Completed items are removed from the list once the fix is committed; the completion
  date is recorded in the git commit message for traceability.
- Items are deleted from this file once done — use `git log` to see what was fixed and when.

---

## Ready to action

- [ ] **Sort out the case-selected timeline** (requested 2026-11-27). The timeline when a
  **case** is selected needs reviewing/refining. Specifics not yet captured — describe the
  exact issue (layout, ordering, what should show, the window/onset/visit-dot behaviour)
  at the next app review before actioning. Related recent change: the no-visit-dates
  fallback now shows one row per linked context with windows + onset, no dots (commit
  `97894b5`).

- [ ] **Timeline: show consecutive-day attendances as a thin line, not daily dots** (requested
  2026-12-08). In the timeline charts, when a case's visits to a context fall on consecutive calendar
  days, draw them as a single **thin black line** spanning the run instead of one dot per day. Sizing:
  first make the blue (exposure window) and red (infectious period) epi-window lines **25% thicker**
  (currently plotly line `width = 14` → **17.5**); the thin black visit line is then **25% of that
  (~4.4)**. Applies to the case-selected view (visit dots per context) and the context-selected view
  (visit dots per case); the contacts view has no visit dots. Contained to `build_timeline_plot()` in
  `app.R`; moderate effort, low risk, no new dependencies.
  To confirm when actioning: (a) in the **case-selected** view the epi windows are full-height shaded
  **rectangles**, not width-based lines, so the "25% thicker" is only visible in the context-selected
  (and contacts) views where the windows are width-14 segments — the black-line width is taken from that
  reference and used in both views that have dots; (b) **"consecutive" = calendar days**, so a Mon–Fri
  run is one line but a run broken by a weekend splits into two — confirm whether weekend gaps should be
  bridged; (c) single isolated-day visits remain **dots** (assumption).

---

## Awaiting verification

*(Nothing awaiting local verification. The whole session-14 stack — tidyverse `app.R`
rewrite, Batch 4 (B4.1–B4.4), the empty-`visit_dates` crash fix and timeline fallback,
and batches 2 & 3 template behaviours — plus the ADR-008 simplified template were verified
in RStudio/Excel on 2026-12-11 (session 15) and merged to `main`. The one item that cannot
be checked locally — the upload privacy statement, which only renders in the Shinylive
browser build — is in "Parked" below until the next Shinylive build.)*

---

## Parked (needs decision or not urgent)

- [ ] **Confirm the upload privacy statement in a Shinylive build** (merged to `main`;
  verified-pending). `app.R` shows "your file was read directly in your web browser … does
  not leave your organisation's IT environment" in the upload-success box ONLY under WebR
  (`IS_BROWSER_ONLY`, via `R.version$os == "emscripten"`); it is silent in local RStudio by
  design, so it was confirmed absent locally (session 15) but **not yet seen in-browser**.
  When the next Shinylive build is produced, confirm the line appears on upload. *(raised
  2026-08-22; moved here 2026-12-11)*

- [ ] **Epi-window anchor date — symptom onset vs rash onset (epi correctness — CHECK).**
  `exposure_window` and `infectious_period` are currently calculated from `onset_date`
  (symptom onset) — both in the template formulas (col M) and in the app's timeline / epi-
  window logic (the inc/inf parameters are applied relative to `onset_date`). Measles
  guidance usually anchors the **infectious period on RASH onset** (commonly 4 days before
  to 4 days after rash), and incubation is often measured to rash onset too — so
  `date_of_rash` (col N) may be the correct anchor, possibly for both windows.
  **DECISION NEEDED:** confirm against UKHSA measles guidance which date each window should
  use (the two windows may differ). If rash onset: switch the template formulas from M to N
  and update the app's epi-window logic, with a sensible fallback to symptom onset where
  rash date is missing. Likely warrants an ADR once decided. *(raised 2026-08-22)*

- [ ] UI: node selector resets to blank whenever the view or filters change. Could instead preserve the selection if the same node ID exists in the new view. Needs a decision on whether this is the desired behaviour. Reassess once the move-to-sidebar item is done. *(requested: 2026-06-19)*

- [ ] Docs: docs/erd.svg is no longer auto-generated (DiagrammeR removed). If the schema changes, it must be updated manually or regenerated via a separate script. Low priority until schema is finalised. *(requested: 2026-06-18)*

- [ ] Candidate network — visit timing risk ranking: develop a ranking system for candidate transmission pairs based on timing and nature of shared context visits (infectious period overlap, exposure window, proximity of visit dates). Use this to tier or filter the candidate network list. Significant design work needed before implementation. *(requested: 2026-06-19)*
