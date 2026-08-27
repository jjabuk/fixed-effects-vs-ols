# Does raising a credit limit cause delinquency?

A limit increase goes to customers the lender already trusts, so the portfolio correlation says
the opposite of the truth. Ten short chapters on what changes when you stop comparing accounts
with each other and start comparing each account with itself — fixed effects against OLS, on
3.4 million account-months from the
[Home Credit Default Risk](https://www.kaggle.com/competitions/home-credit-default-risk)
competition.

**→ [Read the analysis](https://jjabuk.github.io/fixed-effects-vs-ols/)**

## Requirements

- R ≥ 4.4
- [Quarto](https://quarto.org/docs/get-started/) ≥ 1.7 — needed to re-render the site
- A Kaggle account with the
  [Home Credit Default Risk](https://www.kaggle.com/competitions/home-credit-default-risk)
  competition rules accepted

## Install

```r
install.packages(c("data.table", "fixest", "ggplot2", "scales", "ragg",
                   "curl", "jsonlite"))
```

## Kaggle credentials

The download needs an API token. Get one at Kaggle → Settings → Create New Token, then use any
one of these:

```bash
# the whole kaggle.json contents in one variable
export KAGGLE_API_TOKEN='{"username":"your_login","key":"your_token"}'

# or the key on its own, with the username separate
export KAGGLE_API_TOKEN="your_token"
export KAGGLE_USERNAME="your_login"

# or the pair the official Kaggle clients use
export KAGGLE_USERNAME="your_login"
export KAGGLE_KEY="your_token"
```

or leave the downloaded file at `~/.kaggle/kaggle.json`. They are checked in that order.

Nothing goes in the repository — `.env`, `*.env` and `.Renviron` are gitignored.

## Build and run

```bash
Rscript R/00-download.R   # ~600 MB from Kaggle, once
Rscript R/01-build.R      # -> data/card_panel.csv.gz
quarto render             # -> docs/
```

The estimation lives in the pages themselves, visible on each one. `R/` holds only what the
pages share: fetching the data, building the panel, and the theme and helpers in `_common.R`.

The data is not in this repository and cannot be — the competition licence does not allow
redistribution. `R/01-build.R` rebuilds the exact panel from the raw file, so everyone works
from the same construction.

## Publishing

There is no CI. The site is rendered here and the result is committed, because the data cannot
leave this machine — a build server would have nothing to compute from.

```bash
quarto render                       # -> docs/
git add docs && git commit -m "rebuild site"
git push
```

GitHub Pages serves `docs/` straight off the branch. Enable it once, under
**Settings → Pages → Source → Deploy from a branch → main → /docs**, and every push that
touches `docs/` updates the site.

Two things worth knowing about this arrangement:

- **The site is only as current as your last render.** Editing a `.qmd` and pushing without
  running `quarto render` changes the source and leaves the published page alone. Re-render
  before you push.
- **`docs/` produces noisy diffs.** Quarto rewrites the HTML on every render, so a one-word
  change to the prose still touches several files. That is the price of not running a build
  server, and for a site that changes a few times a year it is the cheaper side of the trade.

`_freeze/` is a local render cache and is gitignored. `freeze: auto` re-runs a chunk only when
its code changes, so prose edits re-render in seconds while the models are refitted only when
you actually touch them.

The empty `.nojekyll` file in the project root is not decoration. `quarto render` empties
`docs/` before writing to it, so a file dropped in there by hand disappears on the next render.
Declaring it under `project: resources:` in `_quarto.yml` makes Quarto copy it across every
time. Without it GitHub Pages runs the output through Jekyll before serving.

## Layout

```
R/00-download.R      fetch the raw competition data
R/01-build.R         build the account-month panel
R/_common.R          data loader, plot theme, inline formatters

index.qmd                  overview — the question and all four answers side by side
01-naive.qmd               the regression anyone would run first
02-not-comparable.qmd      why the two groups were never alike
03-what-a-control-does.qmd comparing like with like, one band at a time
04-trying-harder.qmd        five specifications, and no rule for when to stop
05-subtracting.qmd         what a fixed effect is underneath
06-which-accounts.qmd      which accounts carry the estimate
07-month-effects.qmd       the second fixed effect
08-convergence.qmd         the unbalanced panel and the loop that fixes it
09-why-believe.qmd         timing and dose checks
10-what-it-is.qmd          the effect on the treated, and its limits

_quarto.yml                book config
.nojekyll                  copied into docs/ on every render (see Publishing)
docs/                      the rendered site — committed, served by GitHub Pages
```

## Licence

Code: MIT. The data is not included and is subject to the Kaggle competition's terms.
