# ADR-008: Simplified, tool-focused Excel template; full linelist version retained as a snapshot

**Status:** Accepted
**Date:** 2026-12-08

## Decision

The Excel data-entry template (`tools/make_template.R`) is reduced to **only the
fields the network tool reads**, plus a small number of data-entry helpers. The
`cases` sheet drops from 32 columns to 10:

- **Read by the tool (8, maroon headers):** `case_id`, `onset_date`, `age_group`,
  `gender`, `vaccination_status`, `case_status`, `primary_context_type`,
  `likely_index_case`.
- **Helpers (2, locked blue):** `exposure_window`, `infectious_period` —
  calculated from `onset_date` using fixed measles defaults, shown as a
  convenience at data-entry time.

The `contexts`, `case_contexts` and `visit_dates` sheets are unchanged
(`context_notes` is kept as an optional free-text helper). The `Dropdowns` tab
keeps only the lists these fields use. The `age_group` column — previously a
formula derived from `date_of_birth` → `age` — becomes a **direct dropdown** of
the UKHSA bands, since the demographic columns it depended on are removed.

The earlier 32-column working-linelist template is **retained unchanged** in git
at tag **`full-linelist-2026-12-08`**, so it can be recovered or revived at any
time. The simplified template is the way forward.

## Alternatives considered

- **Keep the 32-column linelist template as the primary deliverable** — rejected:
  the tool reads only 8 of those 32 `cases` columns, so the other ~22
  (demographics, testing, outcomes, travel, contact counts, case management) added
  maintenance, validation surface and user burden for no benefit to the network
  views. Most teams already hold that data in a case-management system.
- **Maintain both a full and a simplified template in parallel** (two generator
  scripts / two outputs) — rejected: doubles the maintenance for a prototype and
  risks the two drifting apart. Git retention of the full version (a tag) gives the
  same safety net without the ongoing cost.
- **Simplify the app as well as the spreadsheet** — not needed here: the app
  already reads sheets and columns by name and ignores any extra columns, so it
  works against the slimmer template with no code change. Trimming app
  *features/tabs* is a separate decision, deliberately out of scope for this ADR.

## Reasons

- **Focus matches purpose.** This is a network-analysis tool, not a case-management
  system. A template that carries only what the tool uses is quicker to complete,
  easier to explain to non-technical users, and has far less that can go wrong.
- **Removes the fragile parts.** Dropping the demographic columns removes the
  `age`/`age_group` formula chain and the whole derived-`contexts` column (the
  array-formula / `AGGREGATE` setup that openxlsx could not write reliably and that
  needed a manual one-off paste). The remaining helper formulas depend only on
  `onset_date`.
- **Nothing is lost.** The full linelist template is preserved at tag
  `full-linelist-2026-12-08`; this is a reversible narrowing, not a deletion.
- **No app risk.** Because the app matches by name and ignores extras, the
  simplification is confined to the template and its docs.

## Consequences

- The template no longer doubles as a full outbreak linelist. This **narrows the
  linelist-scope aspect of [ADR-005](ADR-005-data-entry-excel-sharepoint.md)**
  (Excel-on-SharePoint for data entry); ADR-005's core choice of Excel for data
  entry still stands, but the "Excel template is the primary linelist tool"
  expansion (recorded in STATUS Phase 3a) is deliberately reversed. Teams needing a
  full linelist keep it in their own system.
- `age_group` is now entered by hand from a dropdown rather than calculated, so it
  is no longer guaranteed consistent with a date of birth (which the template no
  longer holds). The band labels remain the UKHSA set the template previously
  produced (`<1 year`, `1–4 years`, `5–17 years`, `18–29 years`, `30–49 years`,
  `50+ years`).
- `docs/data-dictionary.md` and the `CLAUDE.md` schema table are updated to describe
  the simplified template; the external-only linelist fields are documented as
  living in the tagged snapshot, not the current template.
- The open **epi-window anchor** question (symptom onset vs rash onset) still stands
  — but `date_of_rash` is no longer in the template, so if rash onset is ever chosen
  as the anchor it would need re-adding. Noted in the decision register.
