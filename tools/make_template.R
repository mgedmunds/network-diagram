# tools/make_template.R
#
# Generates the data entry Excel template for the outbreak network tool.
#
# Run from RStudio:
#   source("tools/make_template.R")
#
# Requires:
#   install.packages("openxlsx")
#
# Output:
#   templates/outbreak_data_template.xlsx
#
# Rerun this script whenever the schema changes to keep the template in sync.
#
# SIMPLIFIED TEMPLATE (ADR-008): this workbook carries only the fields the
# network tool reads, plus two calculated epi-window helper columns and a
# context_notes free-text column. The earlier 32-column linelist version is
# retained in git at tag `full-linelist-2026-12-08`.

library(openxlsx)

OUT_PATH <- "templates/outbreak_data_template.xlsx"
dir.create("templates", showWarnings = FALSE)

# ---- Styles -----------------------------------------------------------------

hdr_style <- createStyle(
  fontColour      = "#FFFFFF",
  fgFill          = "#2C3E50",
  textDecoration  = "bold",
  border          = "Bottom",
  borderColour    = "#7F8C8D",
  halign          = "left"
)

# Maroon header — marks the columns the network tool actually reads (case_id,
# onset_date, age_group, gender, vaccination_status, case_status,
# primary_context_type, likely_index_case). Blue (hdr_style) = helper columns
# that support data entry but are not read by the tool. Overlaid on the table
# header after the sheet is written.
maroon_hdr_style <- createStyle(
  fontColour      = "#FFFFFF",
  fgFill          = "#800000",
  textDecoration  = "bold",
  border          = "Bottom",
  borderColour    = "#5C0000",
  halign          = "left"
)

example_style <- createStyle(
  fontColour     = "#999999",
  fgFill         = "#F5F5F5",
  textDecoration = "italic"
)

date_style     <- createStyle(numFmt = "DD/MM/YYYY")
locked_style   <- createStyle(fgFill = "#E8F0FE", locked = TRUE)   # light blue = auto/formula
unlocked_style <- createStyle(locked = FALSE)

note_style <- createStyle(fontColour = "#2C3E50", fontSize = 11)

title_style <- createStyle(
  fontColour     = "#2C3E50",
  fontSize       = 14,
  textDecoration = "bold"
)

section_style <- createStyle(
  fontColour     = "#7F8C8D",
  fontSize       = 11,
  textDecoration = "bold"
)

self_ref_style <- createStyle(bgFill = "#FFCCCC", fontColour = "#CC0000")
blank_row_style <- createStyle(bgFill = "#ECECEC")   # greys a row until its UID is entered


# ---- Workbook ---------------------------------------------------------------

wb <- createWorkbook()


# ---- Helper: add a data sheet -----------------------------------------------
# headers     — character vector of column names (in order)
# example     — list of example values (one per column)
# col_widths  — numeric vector of column widths
# date_cols   — integer vector of column indices to format as dates
# dropdowns   — list of list(col, formula): Excel list-string dropdowns
# validations — list of list(col, type, ...): other dataValidation calls
#               Supported types: "whole", "date" (openxlsx has no custom type)

add_sheet <- function(wb, name, headers, example, col_widths = NULL,
                      date_cols = NULL, dropdowns = list(),
                      validations = list(), nrows = 1, has_example = TRUE) {
  addWorksheet(wb, name, tabColour = "#2980B9")

  # Build data frame: 1 example row + (nrows-1) blank rows.
  # Pre-sizing the table to nrows means the Excel Table covers all rows from
  # the start and does not need to auto-expand as data is entered.
  # Names must be set on both frames before rbind — R auto-names from cell
  # values so the two frames would otherwise have mismatched column names.
  eg_df <- as.data.frame(example, stringsAsFactors = FALSE)
  names(eg_df) <- headers
  if (nrows > 1) {
    blank <- lapply(example, function(x) if (inherits(x, "Date")) as.Date(NA) else "")
    blank_df <- as.data.frame(blank, stringsAsFactors = FALSE)
    names(blank_df) <- headers
    extra_rows <- blank_df[rep(1L, nrows - 1L), ]
    rownames(extra_rows) <- NULL
    eg_df <- rbind(eg_df, extra_rows)
    rownames(eg_df) <- NULL
  }
  writeDataTable(wb, name, eg_df,
                 startRow    = 1,
                 startCol    = 1,
                 tableName   = name,
                 tableStyle  = "TableStyleLight1",
                 headerStyle = hdr_style,
                 withFilter  = TRUE,
                 bandedRows  = FALSE)

  if (has_example) {
    addStyle(wb, name, example_style,
             rows = 2, cols = seq_along(headers), gridExpand = TRUE, stack = TRUE)
  }

  if (!is.null(date_cols)) {
    addStyle(wb, name, date_style,
             rows = 2:2000, cols = date_cols, gridExpand = TRUE, stack = TRUE)
  }

  freezePane(wb, name, firstRow = TRUE)

  if (!is.null(col_widths)) {
    setColWidths(wb, name, cols = seq_along(headers), widths = col_widths)
  } else {
    setColWidths(wb, name, cols = seq_along(headers), widths = "auto")
  }

  for (dd in dropdowns) {
    dataValidation(wb, name,
                   col   = dd$col,
                   rows  = 2:2000,
                   type  = "list",
                   value = dd$formula)
  }

  for (v in validations) {
    if (v$type == "whole") {
      dataValidation(wb, name,
                     col      = v$col,
                     rows     = 2:2000,
                     type     = "whole",
                     operator = v$operator,
                     value    = v$value)
    } else if (v$type == "date") {
      dataValidation(wb, name,
                     col      = v$col,
                     rows     = 2:2000,
                     type     = "date",
                     operator = v$operator,
                     value    = v$value)
    }
  }
}


# ---- README -----------------------------------------------------------------

addWorksheet(wb, "README", tabColour = "#E74C3C")
setColWidths(wb, "README", cols = 1, widths = 90)

readme_rows <- list(
  list(style = title_style,   text = "MEASLES OUTBREAK NETWORK — DATA ENTRY TEMPLATE"),
  list(style = note_style,    text = ""),

  list(style = section_style, text = "PURPOSE OF THIS SPREADSHEET"),
  list(style = note_style,    text = "This workbook holds the case and place data that the network analysis tool reads"),
  list(style = note_style,    text = "to visualise how cases and the places they visited are connected during a measles"),
  list(style = note_style,    text = "outbreak. It is deliberately focused: it carries only the fields the tool uses,"),
  list(style = note_style,    text = "plus a couple of helper columns to support data entry."),
  list(style = note_style,    text = "If you also need a full case-management linelist (demographics, testing, outcomes),"),
  list(style = note_style,    text = "keep that in your own system — this template is not intended to replace it."),
  list(style = note_style,    text = ""),

  list(style = section_style, text = "HOW TO USE THIS WORKBOOK"),
  list(style = note_style,    text = "The workbook opens with example data for a fictional 20-case outbreak. Explore it to"),
  list(style = note_style,    text = "see how the sheets fit together, then overwrite it with your own data."),
  list(style = note_style,    text = ""),
  list(style = note_style,    text = "Fill the sheets in this order:"),
  list(style = note_style,    text = "1.  cases — one row per case."),
  list(style = note_style,    text = "2.  contexts — one row per place linked to the outbreak (school, household, etc.)."),
  list(style = note_style,    text = "3.  case_contexts — one row for each case-context link (who visited where)."),
  list(style = note_style,    text = "4.  visit_dates — one row per date a case visited a context."),
  list(style = note_style,    text = "5.  Save as .xlsx and upload it with the Upload button in the network tool."),
  list(style = note_style,    text = ""),

  list(style = section_style, text = "CASES SHEET"),
  list(style = note_style,    text = "One row per case. Every column here (except the two light-blue helpers) is read"),
  list(style = note_style,    text = "by the network tool, so the headers are MAROON."),
  list(style = note_style,    text = "•  case_id is an essential unique ID you enter yourself, in the form C-001, C-002 …"),
  list(style = note_style,    text = "   Each must be unique and follow the C-### pattern — a duplicate or wrong format turns red."),
  list(style = note_style,    text = "   The rest of a row is greyed out until you give it a case_id, so enter it first."),
  list(style = note_style,    text = "•  onset_date is the symptom onset date. It drives the timeline and the two epi windows."),
  list(style = note_style,    text = "•  age_group, gender, vaccination_status, case_status and primary_context_type are"),
  list(style = note_style,    text = "   chosen from dropdowns (edit the options on the Dropdowns tab)."),
  list(style = note_style,    text = "•  likely_index_case is the case_id of the person you believe infected this case"),
  list(style = note_style,    text = "   (chosen from the list of case_ids already entered). Leave blank for the index case."),
  list(style = note_style,    text = "Do not rename the headers — the upload matches them by name (case-sensitive)."),
  list(style = note_style,    text = ""),

  list(style = section_style, text = "CONTEXTS SHEET"),
  list(style = note_style,    text = "One row per place (context) linked to the outbreak — a school, household, workplace,"),
  list(style = note_style,    text = "healthcare setting, and so on."),
  list(style = note_style,    text = "•  context_id is an essential unique ID you enter, in the form Ctxt-001, Ctxt-002 …"),
  list(style = note_style,    text = "   (unique, enforced the same way as case_id; the row greys out until it is filled)."),
  list(style = note_style,    text = "•  context_type is chosen from a dropdown (the Setting Types list on the Dropdowns tab)."),
  list(style = note_style,    text = "•  context_notes is optional free text for any notes about the place (ignored by the network tool)."),
  list(style = note_style,    text = ""),

  list(style = section_style, text = "CASE_CONTEXTS SHEET"),
  list(style = note_style,    text = "The bridging sheet: one row for each case-context link. It records which cases are"),
  list(style = note_style,    text = "connected to which places."),
  list(style = note_style,    text = "•  case_id and context_id are chosen from dropdowns (only IDs already entered appear)."),
  list(style = note_style,    text = "•  exposure_relevance records your judgement of the link: Infectious period, Exposure"),
  list(style = note_style,    text = "   window, Both, Neither, or Unknown (use Unknown where the relevance has not yet been assessed)."),
  list(style = note_style,    text = ""),

  list(style = section_style, text = "VISIT_DATES SHEET"),
  list(style = note_style,    text = "One row per date a case visited a context. Add every relevant visit date."),
  list(style = note_style,    text = "•  case_id and context_id are chosen from dropdowns."),
  list(style = note_style,    text = "•  visit_date must be a valid date (DD/MM/YYYY)."),
  list(style = note_style,    text = ""),

  list(style = section_style, text = "RECORDS MANAGEMENT"),
  list(style = note_style,    text = "Enter records top-down without leaving empty rows in the middle: the ID dropdowns on"),
  list(style = note_style,    text = "the other sheets read the list from the top down and stop at the first empty row."),
  list(style = note_style,    text = "You can sort and filter the cases and contexts sheets freely — the IDs are yours and"),
  list(style = note_style,    text = "won't change."),
  list(style = note_style,    text = ""),

  list(style = section_style, text = "CALCULATED FIELDS (filled in automatically — do not type in these)"),
  list(style = note_style,    text = "Two columns on the cases sheet are worked out for you and are locked with light-blue"),
  list(style = note_style,    text = "shading:"),
  list(style = note_style,    text = "•  exposure_window: 21 to 7 days before onset_date (measles incubation default)."),
  list(style = note_style,    text = "•  infectious_period: 4 days before to 4 days after onset_date (measles default)."),
  list(style = note_style,    text = "These use fixed measles defaults and are shown as a convenience; they do not follow the"),
  list(style = note_style,    text = "editable parameters inside the network tool, which computes its own windows."),
  list(style = note_style,    text = ""),

  list(style = section_style, text = "DROPDOWN LISTS — how to edit the options (Dropdowns tab)"),
  list(style = note_style,    text = "Every dropdown field takes its options from a column on the Dropdowns tab. To change"),
  list(style = note_style,    text = "what appears in a dropdown, edit that column:"),
  list(style = note_style,    text = "•  Add an option: type it in the next empty cell below the last entry."),
  list(style = note_style,    text = "•  Remove an option: delete the cell contents (leave no blank rows in the middle — the"),
  list(style = note_style,    text = "   list is read up to the first gap)."),
  list(style = note_style,    text = "•  Rename an option: overtype it. IMPORTANT — renaming does NOT update cases already"),
  list(style = note_style,    text = "   filled in with the old value; update those entries on the cases sheet by hand."),
  list(style = note_style,    text = ""),
  list(style = note_style,    text = "Two lists are also used by the network tool (their headers are MAROON):"),
  list(style = note_style,    text = "•  Setting Types — the context types (used for context_type and primary_context_type)."),
  list(style = note_style,    text = "•  Case confidence — the case_status values."),
  list(style = note_style,    text = "For these two, the ORDER of the values sets the display order shown in the network"),
  list(style = note_style,    text = "tool — arrange them how you want them to appear. Do not rename these two headers."),
  list(style = note_style,    text = ""),

  list(style = section_style, text = "VALIDATION — what the cells check as you type"),
  list(style = note_style,    text = "•  case_id / context_id: should follow the pattern (C-### / Ctxt-###) and be unique in"),
  list(style = note_style,    text = "   the column; a duplicate or wrong-format ID is highlighted red so you can correct it."),
  list(style = note_style,    text = "•  onset_date / visit_date: must be a valid date; text is rejected."),
  list(style = note_style,    text = "•  likely_index_case: turns red if set to the case's own ID."),
  list(style = note_style,    text = "•  Dropdown fields: must match a value from the relevant Dropdowns column."),
  list(style = note_style,    text = "•  case_id / context_id on case_contexts and visit_dates: choose from the dropdown —"),
  list(style = note_style,    text = "   only IDs already in the cases and contexts sheets appear. Fill those two first."),
  list(style = note_style,    text = ""),

  list(style = section_style, text = "A FEW GENERAL RULES"),
  list(style = note_style,    text = "•  Do not rename or reorder the sheet tabs or the column headers."),
  list(style = note_style,    text = "•  Dates must be entered as Excel dates (DD/MM/YYYY), not plain text."),
  list(style = note_style,    text = "•  You can resize, sort and filter the cases and contexts sheets. The locked (blue)"),
  list(style = note_style,    text = "   calculated columns cannot be typed into."),
  list(style = note_style,    text = "")
)

for (i in seq_along(readme_rows)) {
  writeData(wb, "README", readme_rows[[i]]$text, startRow = i, colNames = FALSE)
  addStyle(wb, "README", readme_rows[[i]]$style, rows = i, cols = 1)
}


# ---- Dropdowns --------------------------------------------------------------
# One column per categorical dropdown list used in the workbook. The cases and
# contexts dropdowns read these columns via OFFSET, so editing a list here flows
# straight through to the dropdowns — users can add, remove, or reorder values
# freely (no sheet protection).
#
# Two columns are MAROON — "Setting Types" and "Case confidence" — because the
# network tool also reads them: the ORDER of values in those two columns sets
# the display order used in the tool. The rest are dark blue (workbook only).
# Full guidance is on the README tab; the two tool-read headers carry a hover note.

addWorksheet(wb, "Dropdowns", tabColour = "#E67E22")

# Column order on the Dropdowns tab. The two tool-read lists come first (A, B).
dropdown_lists <- list(
  "Setting Types"      = c("School", "Household", "Healthcare", "Community",
                           "Workplace", "Childcare", "Place of worship", "Transport"),
  "Case confidence"    = c("Confirmed", "Probable", "Possible"),
  "Gender"             = c("Male", "Female", "Other", "Unknown"),
  "Vaccination status" = c("Unvaccinated", "1 dose", "2 doses", "Unknown"),
  "Age groups"         = c("<1 year", "1–4 years", "5–17 years",
                           "18–29 years", "30–49 years", "50+ years")
)

# Headers the network tool reads (maroon + hover note); all others dark blue.
app_read_cols <- c("Setting Types", "Case confidence")

for (j in seq_along(dropdown_lists)) {
  nm  <- names(dropdown_lists)[j]
  val <- dropdown_lists[[j]]
  writeData(wb, "Dropdowns", nm,  startRow = 1, startCol = j, colNames = FALSE)
  writeData(wb, "Dropdowns", val, startRow = 2, startCol = j, colNames = FALSE)
  addStyle(wb, "Dropdowns",
           if (nm %in% app_read_cols) maroon_hdr_style else hdr_style,
           rows = 1, cols = j)
  addStyle(wb, "Dropdowns", note_style, rows = 2:(1 + length(val)), cols = j)
}

# Hover note on the two tool-read headers — kept as a cell comment so the tab
# stays pure list columns. Full guidance is on the README tab.
tool_note <- createComment(
  comment = paste0("Used by the network tool. The order of values in this column ",
                   "sets the display order in the tool. Do not rename this header, ",
                   "and if you rename a value, update matching entries in the cases sheet."),
  author = "Outbreak tool", visible = FALSE)
writeComment(wb, "Dropdowns", col = 1, row = 1, comment = tool_note)
writeComment(wb, "Dropdowns", col = 2, row = 1, comment = tool_note)

setColWidths(wb, "Dropdowns", cols = seq_along(dropdown_lists),
             widths = c(28, 16, 12, 18, 14))


# ---- Dummy data (fictional 20-case measles outbreak) ------------------------
# case_id / context_id are manually-entered unique IDs (ADR-007), so the demo
# provides real values (C-001…, Ctxt-001…). visit_dates are generated
# programmatically from onset dates and epi windows.

onset_dates <- as.Date(c(
  "2026-03-05","2026-03-12","2026-03-14","2026-03-15","2026-03-18",
  "2026-03-19","2026-03-21","2026-03-23","2026-03-25","2026-03-26",
  "2026-03-28","2026-03-30","2026-04-01","2026-04-03","2026-04-04",
  "2026-04-07","2026-04-08","2026-04-10","2026-04-12","2026-04-15"
))

# Dates of birth are kept locally only to derive a realistic age_group for the
# demo. date_of_birth is NOT a column in this simplified template — age_group is
# entered directly from a dropdown.
dob_demo <- as.Date(c(
  "2017-06-15","2017-03-22","2019-08-10","2016-11-05","1985-04-20",
  "2021-02-14","2021-09-30","1978-07-08","2017-05-17","1985-03-11",
  "1990-08-25","2011-12-01","2018-04-03","2016-07-19","2022-01-10",
  "2016-09-28","2021-11-22","1980-05-13","1992-10-07","2015-02-28"
))

# UKHSA reporting bands from completed years at onset.
age_band <- function(a) {
  if (a < 1)       "<1 year"
  else if (a < 5)  "1–4 years"
  else if (a < 18) "5–17 years"
  else if (a < 30) "18–29 years"
  else if (a < 50) "30–49 years"
  else             "50+ years"
}
age_at_onset <- floor(as.numeric(onset_dates - dob_demo) / 365.25)
age_group_demo <- vapply(age_at_onset, age_band, character(1))

cases_d <- data.frame(
  case_id              = paste0("C-", formatC(1:20, width = 3, flag = "0")),
  onset_date           = onset_dates,
  age_group            = age_group_demo,
  gender               = c("Female","Male","Female","Male","Female","Male","Female",
                           "Male","Female","Male","Female","Male","Female","Male",
                           "Female","Male","Female","Male","Female","Male"),
  vaccination_status   = c("Unvaccinated","Unvaccinated","Unvaccinated","1 dose",
                           "Unvaccinated","Unvaccinated","Unvaccinated","Unvaccinated",
                           "1 dose","2 doses","Unvaccinated","Unvaccinated","1 dose",
                           "Unvaccinated","Unvaccinated","1 dose","Unvaccinated",
                           "Unvaccinated","Unvaccinated","1 dose"),
  case_status          = c("Confirmed","Confirmed","Confirmed","Confirmed","Confirmed",
                           "Confirmed","Probable","Confirmed","Confirmed","Confirmed",
                           "Probable","Confirmed","Confirmed","Probable","Confirmed",
                           "Probable","Confirmed","Possible","Confirmed","Probable"),
  primary_context_type = rep("", 20),   # filled below from case_contexts
  likely_index_case    = c("","C-001","C-001","C-001","C-002",
                           "C-001","C-005","C-001","C-001","C-002",
                           "C-005","C-005","C-009","C-004","C-006",
                           "C-012","C-009","C-008","C-011","C-007"),
  exposure_window      = rep("", 20),   # formula column
  infectious_period    = rep("", 20),   # formula column
  stringsAsFactors     = FALSE
)

contexts_d <- data.frame(
  context_id   = paste0("Ctxt-", formatC(1:15, width = 3, flag = "0")),
  context_name = c(
    "Oakfield Primary School",    "Sunnydale Day Nursery",
    "14 Elm Street",              "7 Birchwood Close",
    "22 Maple Avenue",            "9 Riverside Drive",
    "31 Oak Lane",                "Westside Community Centre",
    "St Peters Church",           "City General Hospital",
    "Northside GP Surgery",       "Greentech Solutions",
    "Town Market",                "Metro Bus Station",
    "Broadfield Secondary School"
  ),
  context_type = c(
    "School","Childcare",
    "Household","Household","Household","Household","Household",
    "Community","Place of worship","Healthcare","Healthcare",
    "Workplace","Community","Transport","School"
  ),
  context_notes = c(
    "Reception class affected; head teacher is the contact.",
    "Two rooms share staff.",
    "Index case household.",
    "", "", "Multi-generational household.", "",
    "Weekly toddler group on Tuesdays.",
    "Large Sunday service.",
    "Paediatric ward; IPC team notified.",
    "",
    "Open-plan office.",
    "Busy Saturday market.",
    "Commuter hub.",
    ""
  ),
  stringsAsFactors = FALSE
)

case_contexts_d <- data.frame(
  case_id = c(
    "C-001","C-001",
    "C-002","C-002",
    "C-003","C-003",
    "C-004","C-004",
    "C-005","C-005",
    "C-006","C-006",
    "C-007","C-007","C-007",
    "C-008","C-008",
    "C-009","C-009",
    "C-010",
    "C-011","C-011",
    "C-012","C-012",
    "C-013","C-013","C-013",
    "C-014","C-014",
    "C-015","C-015",
    "C-016","C-016","C-016",
    "C-017",
    "C-018",
    "C-019","C-019",
    "C-020","C-020"
  ),
  context_id = c(
    "Ctxt-001","Ctxt-003",
    "Ctxt-001","Ctxt-004",
    "Ctxt-003","Ctxt-011",
    "Ctxt-001","Ctxt-005",
    "Ctxt-008","Ctxt-009",
    "Ctxt-002","Ctxt-006",
    "Ctxt-002","Ctxt-007","Ctxt-013",
    "Ctxt-001","Ctxt-010",
    "Ctxt-001","Ctxt-009",
    "Ctxt-004",
    "Ctxt-008","Ctxt-012",
    "Ctxt-009","Ctxt-015",
    "Ctxt-001","Ctxt-009","Ctxt-014",
    "Ctxt-005","Ctxt-014",
    "Ctxt-002","Ctxt-006",
    "Ctxt-008","Ctxt-013","Ctxt-015",
    "Ctxt-002",
    "Ctxt-010",
    "Ctxt-011","Ctxt-012",
    "Ctxt-007","Ctxt-015"
  ),
  exposure_relevance = c(
    "Infectious period","Both",
    "Exposure window","Both",
    "Exposure window","Neither",
    "Exposure window","Both",
    "Exposure window","Infectious period",
    "Exposure window","Both",
    "Exposure window","Both","Infectious period",
    "Exposure window","Infectious period",
    "Exposure window","Infectious period",
    "Exposure window",
    "Exposure window","Both",
    "Exposure window","Infectious period",
    "Exposure window","Exposure window","Infectious period",
    "Exposure window","Exposure window",
    "Exposure window","Exposure window",
    "Exposure window","Both","Infectious period",
    "Exposure window",
    "Exposure window",
    "Exposure window","Exposure window",
    "Exposure window","Infectious period"
  ),
  stringsAsFactors = FALSE
)

# Generate visit_dates from epi windows (measles defaults: inc 7-21d, inf -4 to +4d)
onset_lookup <- setNames(onset_dates, paste0("C-", formatC(1:20, width = 3, flag = "0")))

weekday_seq <- function(start, end) {
  if (end < start) return(as.Date(character(0)))
  d <- seq(start, end, by = "day")
  d[!weekdays(d) %in% c("Saturday", "Sunday")]
}

visit_list <- lapply(seq_len(nrow(case_contexts_d)), function(i) {
  onset <- onset_lookup[[case_contexts_d$case_id[i]]]
  exp   <- weekday_seq(onset - 21, onset - 7)
  inf   <- weekday_seq(onset - 4,  onset + 4)
  dates <- switch(case_contexts_d$exposure_relevance[i],
    "Exposure window"   = { if (length(exp) > 4) tail(exp, 4) else exp },
    "Infectious period" = { if (length(inf) > 4) head(inf, 4) else inf },
    "Both"              = c(tail(exp, 3), head(inf, 3)),
    as.Date(character(0))
  )
  if (length(dates) == 0) return(NULL)
  data.frame(case_id    = case_contexts_d$case_id[i],
             context_id = case_contexts_d$context_id[i],
             visit_date = sort(dates),
             stringsAsFactors = FALSE)
})
visit_dates_d <- do.call(rbind, Filter(Negate(is.null), visit_list))
rownames(visit_dates_d) <- NULL

# primary_context_type: the context type of each case's first linked context.
# Derived here only to give the demo plausible values; the app stores it but
# does not yet use it.
demo_ids <- paste0("C-", formatC(1:20, width = 3, flag = "0"))
cases_d$primary_context_type <- vapply(demo_ids, function(cid) {
  ctx <- case_contexts_d$context_id[case_contexts_d$case_id == cid]
  if (length(ctx) == 0) return("")
  n <- as.integer(sub("Ctxt-", "", ctx[1]))
  contexts_d$context_type[n]
}, character(1), USE.NAMES = FALSE)


# ---- cases ------------------------------------------------------------------
# Simplified 10-column sheet (ADR-008): the 8 fields the network tool reads,
# plus two locked epi-window helper columns. All read columns have MAROON
# headers. Column letters below drive the formulas and conditional formatting.
#   A  case_id              — MAROON, manual UID (C-001…), pattern+unique validated
#   B  onset_date           — MAROON, date; drives the timeline and both epi windows
#   C  age_group            — MAROON, dropdown (UKHSA bands on the Dropdowns tab)
#   D  gender               — MAROON, dropdown
#   E  vaccination_status   — MAROON, dropdown
#   F  case_status          — MAROON, dropdown (shown as "Case confidence")
#   G  primary_context_type — MAROON, dropdown (Dropdowns Setting Types); stored, not yet used
#   H  likely_index_case    — MAROON, dropdown: any case_id in this table
#   I  exposure_window      — helper formula range from onset (−21 to −7), locked
#   J  infectious_period    — helper formula range from onset (−4 to +4), locked

add_sheet(
  wb, "cases",
  headers     = names(cases_d),
  example     = as.list(cases_d[1, ]),
  col_widths  = c(10, 14, 14, 12, 18, 16, 22, 16, 26, 26),
  nrows       = 1000,
  has_example = FALSE,
  date_cols   = 2,
  dropdowns   = list(
    list(col = 3, formula = "OFFSET(Dropdowns!$E$2,0,0,COUNTA(Dropdowns!$E$2:$E$100),1)"),
    list(col = 4, formula = "OFFSET(Dropdowns!$C$2,0,0,COUNTA(Dropdowns!$C$2:$C$100),1)"),
    list(col = 5, formula = "OFFSET(Dropdowns!$D$2,0,0,COUNTA(Dropdowns!$D$2:$D$100),1)"),
    list(col = 6, formula = "OFFSET(Dropdowns!$B$2,0,0,COUNTA(Dropdowns!$B$2:$B$100),1)"),
    list(col = 7, formula = "OFFSET(Dropdowns!$A$2,0,0,COUNTA(Dropdowns!$A$2:$A$100),1)"),
    list(col = 8, formula = 'OFFSET(cases!$A$2,0,0,COUNTIF(cases!$A$2:$A$1001,"?*"),1)')
  ),
  validations = list(
    list(col = 2, type = "date", operator = "between",
         value = as.Date(c("2000-01-01", "2100-01-01")))
  )
)
# Write remaining 19 cases (row 2 already written via example above)
writeData(wb, "cases", cases_d[-1, ], startRow = 3, startCol = 1, colNames = FALSE)

# Maroon headers — the columns the network tool reads (A–H)
addStyle(wb, "cases", maroon_hdr_style,
         rows = 1, cols = 1:8,
         gridExpand = TRUE, stack = TRUE)

# case_id (A) is a manually-entered unique ID (ADR-007) — no formula. Pattern
# and uniqueness are flagged by conditional formatting (openxlsx has no custom
# data validation); a row is greyed out until its ID is entered (see below).

# exposure_window (I): date range from onset_date (B) — inc period 21 to 7 days
# before onset. Text so it reads as a range; uses the fixed measles defaults.
exp_formulas <- paste0(
  'IF(B', 2:1001, '="","",TEXT(B', 2:1001, '-21,"DD/MM/YYYY")&" – "&TEXT(B',
  2:1001, '-7,"DD/MM/YYYY"))'
)
writeFormula(wb, "cases", exp_formulas, startRow = 2, startCol = 9)

# infectious_period (J): date range from onset_date (B) — 4 days before to 4
# days after onset (fixed measles defaults).
inf_formulas <- paste0(
  'IF(B', 2:1001, '="","",TEXT(B', 2:1001, '-4,"DD/MM/YYYY")&" – "&TEXT(B',
  2:1001, '+4,"DD/MM/YYYY"))'
)
writeFormula(wb, "cases", inf_formulas, startRow = 2, startCol = 10)

# Locked (blue): the two helper formula columns — never edited
# exposure_window (9), infectious_period (10)
addStyle(wb, "cases", locked_style,
         rows = 2:1001, cols = c(9, 10), gridExpand = TRUE, stack = TRUE)

# Unlocked: all editable columns (includes case_id, col 1 — manual UID)
addStyle(wb, "cases", unlocked_style,
         rows = 2:1001, cols = 1:8, gridExpand = TRUE, stack = TRUE)

# Grey out the rest of a row until its case_id (col A) is entered — prompts the
# user to fill the essential UID first (ADR-007).
conditionalFormatting(wb, "cases",
                      cols  = 2:10,
                      rows  = 2:1001,
                      type  = "expression",
                      rule  = '$A2=""',
                      style = blank_row_style)

# Red highlight on a bad case_id (col A): a duplicate, OR not matching the C-###
# pattern. openxlsx cannot write custom data validation, so uniqueness/format are
# flagged here rather than rejected on entry (ADR-007).
conditionalFormatting(wb, "cases",
                      cols  = 1,
                      rows  = 2:1001,
                      type  = "expression",
                      rule  = 'AND(LEN($A2)>0,OR(COUNTIF($A$2:$A$1001,$A2)>1,NOT(AND(LEFT($A2,2)="C-",LEN($A2)>=5,ISNUMBER(VALUE(MID($A2,3,20)))))))',
                      style = self_ref_style)

# Red highlight on likely_index_case (col H) if it matches the case's own case_id.
# LEN()>0 used instead of <>"" because openxlsx may not XML-escape <> in CF rules.
conditionalFormatting(wb, "cases",
                      cols  = 8,
                      rows  = 2:1001,
                      type  = "expression",
                      rule  = "AND(LEN($H2)>0,$H2=$A2)",
                      style = self_ref_style)

# Protection: formula columns stay locked, but row/column resizing, sorting and
# filtering are allowed. Sorting is safe now IDs are manual (ADR-007) rather than
# row-position based. Row-deletion stays blocked (keeps the list gap-free,
# which the ID dropdowns rely on).
protectWorksheet(wb, "cases", protect = TRUE,
                 lockSelectingLockedCells = FALSE,
                 lockInsertingRows        = FALSE,
                 lockFormattingRows       = FALSE,
                 lockFormattingColumns    = FALSE,
                 lockAutoFilter           = FALSE,
                 lockSorting              = FALSE)

# Freeze the header row and the case_id column so both stay visible when scrolling.
freezePane(wb, "cases", firstActiveRow = 2, firstActiveCol = 2)


# ---- contexts ---------------------------------------------------------------
# context_id (col 1) is a manually-entered unique ID (ADR-007), pattern Ctxt-###.
# context_type validated against the Setting Types list on the Dropdowns tab.

add_sheet(
  wb, "contexts",
  headers     = c("context_id", "context_name", "context_type", "context_notes"),
  example     = list(contexts_d$context_id[1], contexts_d$context_name[1],
                     contexts_d$context_type[1], contexts_d$context_notes[1]),
  col_widths  = c(12, 35, 20, 45),
  nrows       = 1000,
  has_example = FALSE,
  dropdowns   = list(
    list(col = 3, formula = "OFFSET(Dropdowns!$A$2,0,0,COUNTA(Dropdowns!$A$2:$A$100),1)")
  )
)
writeData(wb, "contexts", contexts_d[-1, ], startRow = 3, startCol = 1, colNames = FALSE)

# context_id is manual — no formula; all four columns editable.
addStyle(wb, "contexts", unlocked_style,
         rows = 2:1001, cols = 1:4, gridExpand = TRUE, stack = TRUE)

# Grey the rest of a row until its context_id is entered.
conditionalFormatting(wb, "contexts",
                      cols  = 2:4,
                      rows  = 2:1001,
                      type  = "expression",
                      rule  = '$A2=""',
                      style = blank_row_style)

# Red highlight on a bad context_id: a duplicate, OR not matching the Ctxt-###
# pattern (flagged, not rejected — openxlsx has no custom validation; ADR-007).
conditionalFormatting(wb, "contexts",
                      cols  = 1,
                      rows  = 2:1001,
                      type  = "expression",
                      rule  = 'AND(LEN($A2)>0,OR(COUNTIF($A$2:$A$1001,$A2)>1,NOT(AND(LEFT($A2,5)="Ctxt-",LEN($A2)>=8,ISNUMBER(VALUE(MID($A2,6,20)))))))',
                      style = self_ref_style)

# Sorting and filtering allowed (IDs are manual, ADR-007); row-deletion blocked.
protectWorksheet(wb, "contexts", protect = TRUE,
                 lockSelectingLockedCells = FALSE,
                 lockInsertingRows        = FALSE,
                 lockFormattingRows       = FALSE,
                 lockFormattingColumns    = FALSE,
                 lockAutoFilter           = FALSE,
                 lockSorting              = FALSE)


# ---- case_contexts ----------------------------------------------------------
# exposure_relevance: practitioner judgement on each case-context link —
# Infectious period, Exposure window, Both, Neither, or Unknown.
# The app reads this directly (it is not derived from visit dates).

add_sheet(
  wb, "case_contexts",
  headers     = c("case_id", "context_id", "exposure_relevance"),
  example     = as.list(case_contexts_d[1, ]),
  col_widths  = c(12, 14, 20),
  has_example = FALSE,
  dropdowns   = list(
    list(col = 1, formula = 'OFFSET(cases!$A$2,0,0,COUNTIF(cases!$A$2:$A$1001,"?*"),1)'),
    list(col = 2, formula = 'OFFSET(contexts!$A$2,0,0,COUNTIF(contexts!$A$2:$A$1001,"?*"),1)'),
    list(col = 3, formula = '"Infectious period,Exposure window,Both,Neither,Unknown"')
  )
)
writeData(wb, "case_contexts", case_contexts_d[-1, ], startRow = 3, startCol = 1, colNames = FALSE)


# ---- visit_dates ------------------------------------------------------------

add_sheet(
  wb, "visit_dates",
  headers     = c("case_id", "context_id", "visit_date"),
  example     = list(visit_dates_d$case_id[1], visit_dates_d$context_id[1],
                     visit_dates_d$visit_date[1]),
  col_widths  = c(12, 14, 15),
  has_example = FALSE,
  date_cols   = 3,
  dropdowns   = list(
    list(col = 1, formula = 'OFFSET(cases!$A$2,0,0,COUNTIF(cases!$A$2:$A$1001,"?*"),1)'),
    list(col = 2, formula = 'OFFSET(contexts!$A$2,0,0,COUNTIF(contexts!$A$2:$A$1001,"?*"),1)')
  ),
  validations = list(
    list(col = 3, type = "date", operator = "between",
         value = as.Date(c("2000-01-01", "2100-01-01")))
  )
)
writeData(wb, "visit_dates", visit_dates_d[-1, ], startRow = 3, startCol = 1, colNames = FALSE)



# ---- Named ranges -----------------------------------------------------------
# All main tables are already named Excel Tables (accessible as cases[col], etc.).
# These additional named regions register the data extents in the Name Manager
# for reference in formulas outside the tables.
# ContextTypes is the key operational named range — used by the contexts
# sheet to validate context_type entries against the Dropdowns tab.

createNamedRegion(wb, sheet = "cases",         rows = 1:1001, cols = 1:10, name = "CasesRange")
createNamedRegion(wb, sheet = "contexts",      rows = 1:1001, cols = 1:4,  name = "ContextsRange")
createNamedRegion(wb, sheet = "case_contexts", rows = 1:2001, cols = 1:3,  name = "CaseContextsRange")
createNamedRegion(wb, sheet = "visit_dates",   rows = 1:2001, cols = 1:3,  name = "VisitDatesRange")
createNamedRegion(wb, sheet = "Dropdowns",     rows = 2:100,  cols = 1,    name = "ContextTypes")


# ---- Save -------------------------------------------------------------------

saveWorkbook(wb, OUT_PATH, overwrite = TRUE)
message("Template saved to: ", normalizePath(OUT_PATH))
