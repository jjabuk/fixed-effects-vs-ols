# ---------------------------------------------------------------------------
# Build the analysis panel from the raw Kaggle file.
#
#   Rscript R/01-build.R
#
# Run R/00-download.R first. The output lands in data/, which is gitignored:
# the competition licence does not allow the data to be redistributed, so
# everyone builds their own copy from the same source and the same code.
#
# Source: Home Credit Default Risk, credit_card_balance.csv (Kaggle).
# One row = one credit card account in one month.
#
#   SK_ID_PREV       account id
#   MONTHS_BALANCE   calendar month, counted back from the application date
#   k                months from this account's own limit increase (NA = never)
#   treated          1 if the account's limit was ever raised by >5%
#   post             1 for months after that increase
#   dpd30            1 if more than 30 days past due in that month
#   multiple         size of the increase as a multiple of the old limit (NA = never)
#   utilization      balance / limit, capped at 2
#
# The event is the FIRST increase of at least 5%. Accounts whose limit never
# rose are the never-treated group. Treated accounts are trimmed to the window
# k in [-6, 8]; control accounts keep their full history, because they are what
# pins down the calendar-month effects.
# ---------------------------------------------------------------------------
suppressMessages({
  library(data.table)
  library(arrow)
})

RAW <- "kaggle/raw/credit_card_balance.csv"
OUT <- "data/card_panel.csv.gz"
WINDOW <- c(-6L, 8L)
MIN_PRE <- 3L
MIN_POST <- 3L
MIN_CONTROL <- 8L

cc <- fread(RAW, select = c(
  "SK_ID_PREV", "MONTHS_BALANCE",
  "AMT_CREDIT_LIMIT_ACTUAL", "AMT_BALANCE", "SK_DPD"
))
setorder(cc, SK_ID_PREV, MONTHS_BALANCE)

cc[, limit_prev := shift(AMT_CREDIT_LIMIT_ACTUAL), by = SK_ID_PREV]
cc[, increase := !is.na(limit_prev) & limit_prev > 0 &
  AMT_CREDIT_LIMIT_ACTUAL > limit_prev * 1.05]

events <- cc[increase == TRUE, .(
  m_event  = min(MONTHS_BALANCE),
  # How big the increase was, as a multiple of the previous limit. Used in
  # chapter 4 to check that a larger dose produces a larger effect.
  multiple = (AMT_CREDIT_LIMIT_ACTUAL / limit_prev)[which.min(MONTHS_BALANCE)]
), by = SK_ID_PREV]
spans <- cc[, .(n = .N, from_m = min(MONTHS_BALANCE), to_m = max(MONTHS_BALANCE)),
  by = SK_ID_PREV
]
events <- merge(events, spans, by = "SK_ID_PREV")[
  m_event - from_m >= MIN_PRE & to_m - m_event >= MIN_POST
]
controls <- spans[!SK_ID_PREV %in% cc[increase == TRUE]$SK_ID_PREV &
  n >= MIN_CONTROL, .(SK_ID_PREV)]

d <- cc[SK_ID_PREV %in% c(events$SK_ID_PREV, controls$SK_ID_PREV)]
d <- merge(d, events[, .(SK_ID_PREV, m_event, multiple)], by = "SK_ID_PREV", all.x = TRUE)
d[, k := MONTHS_BALANCE - m_event]
d <- d[is.na(k) | k %between% WINDOW]
d[, treated := as.integer(!is.na(m_event))]
d[, post := as.integer(!is.na(k) & k >= 1L)]
d[, dpd30 := as.integer(SK_DPD > 30)]
# Utilisation is capped at both ends. The ceiling at 2 keeps a handful of
# over-limit accounts from dominating; the floor at 0 handles credit balances
# (the customer overpaid), which divided by a small limit produce values as
# extreme as -500. Either way the customer is using none of their limit.
d[, utilization := round(pmax(pmin(AMT_BALANCE / pmax(AMT_CREDIT_LIMIT_ACTUAL, 1), 2), 0), 4)]

dir.create("data", showWarnings = FALSE)
fwrite(d[, .(SK_ID_PREV, MONTHS_BALANCE, k, treated, post, multiple, dpd30, utilization)], OUT)
message(sprintf("%s rows -> %s", format(nrow(d), big.mark = " "), OUT))
message("\nNext: Rscript R/02-compare.R")
