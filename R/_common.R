# ---------------------------------------------------------------------------
# Loaded by every page. Data, theme, and the formatting helpers used inline.
# ---------------------------------------------------------------------------
suppressMessages({
  library(data.table)
  library(fixest)
  library(ggplot2)
  library(scales)
})

pal <- list(
  ink = "#1a1a1a", main = "#045a8d", accent = "#b2182b",
  mid = "#8c96a0", light = "#d9e3ea", grid = "#e8e8e6"
)

theme_book <- function(base_size = 12) {
  theme_minimal(base_size = base_size) +
    theme(
      text = element_text(colour = pal$ink),
      plot.title = element_text(
        face = "bold", size = rel(1.12), hjust = 0,
        margin = margin(b = 3)
      ),
      plot.subtitle = element_text(
        colour = "grey35", size = rel(0.95), hjust = 0,
        margin = margin(b = 10)
      ),
      plot.caption = element_text(
        colour = "grey45", size = rel(0.8), hjust = 0,
        margin = margin(t = 10)
      ),
      plot.title.position = "plot", plot.caption.position = "plot",
      panel.grid.minor = element_blank(),
      panel.grid.major = element_line(colour = pal$grid, linewidth = 0.35),
      axis.title = element_text(colour = "grey25", size = rel(0.92)),
      axis.text = element_text(colour = "grey30"),
      strip.text = element_text(face = "bold", hjust = 0, size = rel(0.95)),
      legend.position = "top", legend.justification = "left",
      plot.margin = margin(6, 12, 6, 6)
    )
}
theme_set(theme_book())

panel <- function(path = "data/card_panel.csv.gz") {
  if (!file.exists(path)) {
    stop("Missing ", path, " — run: Rscript R/00-download.R && Rscript R/01-build.R",
      call. = FALSE
    )
  }
  d <- fread(path)
  # The treatment: this account, this month, is running on a limit that has
  # already been raised.
  d[, raised := as.integer(treated == 1L & post == 1L)]
  d[]
}

# Inline formatting. Every number in the prose comes through one of these.
n1 <- function(x, dg = 3) formatC(x, format = "f", digits = dg, flag = "+")
n0 <- function(x, dg = 3) formatC(x, format = "f", digits = dg)
nk <- function(x) format(x, big.mark = ",", scientific = FALSE)
est <- function(m) 100 * coef(m)[["raised"]]
sef <- function(m) 100 * se(m)[["raised"]]
tst <- function(m) coef(m)[["raised"]] / se(m)[["raised"]]

# Every page ends with this. No links out — the repository may be read from
# anywhere, and a hard-coded host would rot.
source_note <- function(file) {
  cat(sprintf(
    "::: {.callout-note collapse=\"true\"}\n## Where this chapter's code lives\nEverything above runs from `%s`. Shared setup — the data loader, the plot theme and the inline formatters — is in `R/_common.R`. The panel itself is built by `R/01-build.R`.\n:::\n",
    file
  ))
}
