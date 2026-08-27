# ---------------------------------------------------------------------------
# Download the source data from Kaggle.
#
# The data is NOT in this repository and cannot be — the competition licence
# does not permit redistribution. You build it locally, once.
#
#   Rscript R/00-download.R
#
# Requires a Kaggle account that has accepted the competition rules, plus
# credentials in one of two places:
#   * KAGGLE_API_TOKEN       (the kaggle.json contents, or the key on its own)
#   * KAGGLE_USERNAME + KAGGLE_KEY
#   * ~/.kaggle/kaggle.json  (fields "username" and "key")
# ---------------------------------------------------------------------------
suppressMessages({
  library(curl)
  library(jsonlite)
})

COMPETITION <- "home-credit-default-risk"
DEST <- "kaggle/raw"
REQUIRED <- c(
  "credit_card_balance.csv",
  "HomeCredit_columns_description.csv"
)

kaggle_creds <- function() {
  # 1. KAGGLE_API_TOKEN. Two shapes are in circulation: the whole kaggle.json
  #    blob in one variable, or just the key with the username set separately.
  tok <- Sys.getenv("KAGGLE_API_TOKEN")
  if (nzchar(tok)) {
    if (startsWith(trimws(tok), "{")) {
      j <- try(jsonlite::fromJSON(tok), silent = TRUE)
      if (!inherits(j, "try-error") && !is.null(j$username) && !is.null(j$key)) {
        return(list(username = j$username, key = j$key))
      }
      stop("KAGGLE_API_TOKEN looks like JSON but has no \"username\" and \"key\".",
        call. = FALSE
      )
    }
    u <- Sys.getenv("KAGGLE_USERNAME")
    if (!nzchar(u)) u <- json_username()
    if (nzchar(u)) {
      return(list(username = u, key = tok))
    }
    stop("KAGGLE_API_TOKEN is set, but the API also needs the username.\n",
      "Set KAGGLE_USERNAME, or keep ~/.kaggle/kaggle.json in place, or put the\n",
      "whole kaggle.json contents into KAGGLE_API_TOKEN.",
      call. = FALSE
    )
  }

  # 2. The pair the official Kaggle clients use.
  u <- Sys.getenv("KAGGLE_USERNAME")
  k <- Sys.getenv("KAGGLE_KEY")
  if (nzchar(u) && nzchar(k)) {
    return(list(username = u, key = k))
  }

  # 3. The token file on disk.
  j <- json_creds()
  if (!is.null(j)) {
    return(j)
  }

  stop("No Kaggle credentials found. Set one of:\n",
    "  KAGGLE_API_TOKEN  (the kaggle.json contents, or the key alone)\n",
    "  KAGGLE_USERNAME + KAGGLE_KEY\n",
    "  ~/.kaggle/kaggle.json\n",
    "Get a token at https://www.kaggle.com/settings -> Create New Token.",
    call. = FALSE
  )
}

json_creds <- function(path_ = path.expand("~/.kaggle/kaggle.json")) {
  if (!file.exists(path_)) {
    return(NULL)
  }
  j <- try(jsonlite::fromJSON(path_), silent = TRUE)
  if (inherits(j, "try-error") || is.null(j$username) || is.null(j$key)) {
    return(NULL)
  }
  list(username = j$username, key = j$key)
}

json_username <- function() {
  j <- json_creds()
  if (is.null(j)) "" else j$username
}

download_competition <- function(competition = COMPETITION, dest = DEST) {
  dir.create(dest, recursive = TRUE, showWarnings = FALSE)

  missing_files <- REQUIRED[!file.exists(file.path(dest, REQUIRED))]
  if (length(missing_files) == 0) {
    message("Data already present in ", dest, " — skipping download.")
    return(invisible(dest))
  }

  cr <- kaggle_creds()
  url <- sprintf(
    "https://www.kaggle.com/api/v1/competitions/data/download-all/%s",
    competition
  )
  zip <- tempfile(fileext = ".zip")

  h <- new_handle()
  handle_setopt(h, username = cr$username, password = cr$key, followlocation = TRUE)

  message("Downloading ", competition, " (~600 MB on first run)…")
  curl_download(url, zip, handle = h, quiet = FALSE)

  message("Unpacking into ", dest, "…")
  utils::unzip(zip, exdir = dest)
  unlink(zip)

  still_missing <- REQUIRED[!file.exists(file.path(dest, REQUIRED))]
  if (length(still_missing)) {
    stop("Still missing after unpacking: ", paste(still_missing, collapse = ", "),
      "\nHave the competition rules been accepted on the Kaggle account?",
      call. = FALSE
    )
  }

  for (f in REQUIRED) {
    message(sprintf("  %-42s %6.0f MB", f, file.size(file.path(dest, f)) / 1e6))
  }
  message("\nNext: Rscript R/01-build.R")
  invisible(dest)
}

if (sys.nframe() == 0) download_competition()
