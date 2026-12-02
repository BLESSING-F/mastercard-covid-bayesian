# Did 2020 make big down days more likely for Mastercard? A Beta-Binomial analysis

I estimate how much the chance of a daily drop of more than 2% in Mastercard (NYSE: MA) stock rose during the 2020 COVID shock compared with 2006–2020, and how sure I can be, using an exact conjugate Bayesian model in base R.

![R](https://img.shields.io/badge/R-%E2%89%A54.3-276DC3?logo=r&logoColor=white)
![Bayesian statistics](https://img.shields.io/badge/Bayesian%20statistics-Beta--Binomial-6f42c1)
![No packages](https://img.shields.io/badge/packages-base%20R%20only-lightgrey)

## Question

Did the chance of a big down day for Mastercard stock (a close more than 2% below the day before) rise during the 2020 COVID shock, compared with 2006–2020? And how sure can I be about the size of the rise?

## Data

- **Source:** [MasterCard Stock Data - Latest and Updated](https://www.kaggle.com/datasets/kalilurrahman/mastercard-stock-data-latest-and-updated) by Kalilur Rahman on Kaggle. The dataset owner downloaded it from Yahoo! Finance. Accessed 8 November 2026.
- **License:** [CC0 1.0 Public Domain Dedication](https://creativecommons.org/publicdomain/zero/1.0/).
- **File:** [`data/Mastercard_stock_history.csv`](data/Mastercard_stock_history.csv) (0.5 MB). It has 4,733 trading days from 2006-05-25 to 2025-03-18, which give 4,732 daily returns. The columns are `Date`, `Open`, `High`, `Low`, `Close`, `Volume`, `Dividends` and `Stock Splits`. The analysis uses `Date` and `Close` (adjusted for splits and dividends); `Dividends` and `Stock Splits` are used only to check that adjustment. There are no missing values.
- **The two periods:**
  - Earlier period, 26 May 2006 – 19 Feb 2020 (3,456 returns). This baseline includes the 2008 crisis.
  - COVID window, 20 Feb – 31 Dec 2020 (220 returns). I chose the end date; see Limitations.
- **Why −2%:** a drop of more than 2% is large but common, about 1 trading day in 10 before 2020 (9.8%). −1% is routine (21% of earlier days), and −5% leaves only 10 drop days in the 2020 window. −3% is used as a robustness check.

The script also checks the data. It finds no duplicate dates and no zero prices. The 2014 10-for-1 split doesn't show up as a −90% return, which confirms the prices are split-adjusted. Adding dividends back changes the drop status of only one day (2025-01-10), which falls outside both study periods.

## Method

**Why this model:** each trading day is a yes/no event (drop day or not), so the number of drop days follows a binomial distribution. With a Beta prior, the Bayesian posterior has an exact formula, so the answer needs no simulation sampler.

**Terms:** θ (theta) is the chance that a trading day is a drop day. The *prior* is what I assume about θ before seeing the data; the *posterior* is the updated estimate after seeing it. A *95% credible interval* is the range that contains θ with 95% probability under the model.

Each trading day is a yes/no trial: did the stock close more than 2% below the previous close? For each period, with k drop days out of n trading days:

$$
k \mid \theta \sim \text{Binomial}(n, \theta), \qquad
\theta \sim \text{Beta}(a, b)
\quad\Longrightarrow\quad
\theta \mid k \sim \text{Beta}(a + k,\; b + n - k)
$$

The posterior is exact, so no sampler is needed. To get the rise δ = θ₂₀₂₀ − θ_earlier, the script takes 100,000 draws from each posterior and subtracts them pairwise (`set.seed(207)`).

**Priors:**
- **Prior A, Beta(1, 1), main:** flat, worth only 2 pseudo-days, so each period is judged on its own data. Both periods use it.
- **Prior B, Beta(9.75, 90.25), check only:** an empirical-Bayes prior for 2020, centred on the earlier share (0.0975) with a strength of 100 pseudo-days. It uses the earlier data twice (once in the prior and once as the baseline), which pulls θ₂₀₂₀ toward θ_earlier. That's why it serves as a sensitivity check rather than the main result. With prior B: θ₂₀₂₀ mean 15.2% (11.5% – 19.4%), P(δ > 0) = 0.998, P(δ > 5 pts) = 0.58.

**Assumptions:** trading days are independent, θ is constant within each period, and a −2% close-to-close move is a fair sign of a "bad day".

## Main result

**In plain words:** in 2020 Mastercard had about **8 more drop days per 100 trading days** than before (95% interval: 3 to 14). That's roughly 21 extra drop days in a 252-day trading year.

**What this does *not* show:** that COVID *caused* the drops (I compare periods, not causes), or how *deep* the drops were (only how often they happened). The higher risk also didn't last: from 2021 to 2025 the drop share fell to 7%.

![Posterior densities of the daily drop probability](figures/fig3_posteriors.png)
*Posterior of θ, the daily drop probability. The earlier period (blue) is narrow and sits near 0.10. Both 2020 posteriors lie clearly to the right; prior B (orange) pulls 2020 a little back toward the past.*

| Period | Drop days / trading days | Posterior of θ (main prior) | Mean | 95% credible interval |
|---|---|---|---|---|
| Earlier: 26 May 2006 – 19 Feb 2020 | 337 / 3,456 | Beta(338, 3,120) | 9.8% | 8.8% – 10.8% |
| COVID window: 20 Feb – 31 Dec 2020 | 39 / 220 | Beta(40, 182) | 18.0% | 13.3% – 23.3% |

For the rise δ = θ₂₀₂₀ − θ_earlier (main prior):

| | Probability |
|---|---|
| P(δ > 0): 2020 had a higher drop chance at all | 0.9998 |
| P(δ > 2 percentage points) | 0.995 |
| **P(δ > 5 percentage points)** | **≈ 0.90** |
| P(δ > 10 percentage points) | 0.25 |

## What I learned

Fitting the model was the easy part; checking it mattered more. The posterior predictive check showed that drop days cluster (11 of them in March 2020 alone), so my intervals are too narrow. I also learned that the answer depends on choices like the time window, so I report it together with robustness checks.

## More figures

![Share of drop days by year](figures/fig1_drop_share_by_year.png)
*Share of trading days with a drop below −2%, by calendar year. 2020 (red) is the highest year since 2009. The dashed line is the 2006–2020 average. 2006 and 2025 are partial years.*

![Daily returns 2006–2025](figures/fig2_daily_returns.png)
*Daily returns. The red dashed line is the −2% threshold and the blue lines mark the 2020 window. Large swings return in 2020 for the first time since 2008–2011.*

![Posterior of the rise delta](figures/fig3b_delta.png)
*100,000 posterior draws of the rise δ (main prior). Almost no mass lies below 0 (dashed); about 90% lies above the 5-point line (red).*

![Posterior predictive check of the busiest month](figures/fig4_ppc_busiest_month.png)
*Posterior predictive check: drop days in the busiest month of the 2020 window, simulated from the model. The observed value (11 in March 2020, red) is in the far right tail; fewer than 1% of simulations reach it. See [Limitations](#limitations).*

## Verification and robustness

**Is the posterior computed correctly?** (Part 6B of the script)
- **Beta parameterisation:** prior B has mean 0.0975 and strength 100, as intended.
- **Grid approximation:** likelihood × prior on 10,001 grid points, without the conjugate formula, matches the exact Beta posterior to 4 decimals.
- **SD of δ:** the simulated SD (0.02626) matches the formula Var(θ₂₀₂₀) + Var(θ_earlier) (0.02623).
- **Exact probabilities:** numerical integration gives P(δ > 0) = 0.9998 and P(δ > 5 pts) = 0.8958, against 0.9999 and 0.8965 from simulation. The Monte Carlo error is at most 0.0016.

**Does the answer survive other choices?** (Part 7B)

| Variant | δ (points), 95% interval | P(δ > 5 pts) |
|---|---|---|
| Main (prior A, −2%) | 8.3 (3.4 – 13.6) | 0.90 |
| Threshold −3% | 7.4 (3.3 – 12.1) | 0.86 |
| Baseline without 2008 | 9.6 (4.7 – 15.0) | 0.97 |
| Baseline without the 2007–09 NBER recession | 10.4 (5.5 – 15.8) | 0.99 |
| Informative prior, strength 100 (= prior B) | 5.4 (1.6 – 9.7) | 0.57 |
| Informative prior, strength 350 | 3.1 (0.2 – 6.1) | 0.10 |
| Window: first 3 months only | 28.7 (17.2 – 40.9) | 1.00 |
| Window: through 2025 | −0.9 (−2.7 – 1.0) | 0.00 |

The direction of the rise holds in every variant that looks at 2020 itself. Its size depends on the prior and on how the window is defined. A prior as strong as all 3,456 earlier days would erase it, which is expected.

**Other checks:**
- **Prior-data conflict:** given the earlier data, the model predicts 21.5 ± 4.6 drop days in a 220-day window. The observed count is 39, and P(predicted ≥ 39) = 0.0003.
- **Independence:** the lag-1 autocorrelation of the drop indicator is small (0.083 earlier, 0.033 in 2020). There are 8 pairs of back-to-back drop days in 2020, against 7.3 expected. But drop days cluster at the month level (see Limitations).
- **5-point benchmark (Part 8):** before 2020 the yearly drop share has an SD of 6.7 points (4.5 without 2008), and 4 of 13 full years were more than 5 points from the baseline. So 5 points, about 12.6 drop days in a year, is roughly one typical year-to-year swing. That's why it's used as the "practically meaningful" threshold.

## Limitations

- **Not causal.** The model compares two periods and doesn't separate COVID from anything else that happened in 2020.
- **Frequency, not depth.** A −2.1% day and a −12.7% day (16 March 2020) count the same.
- **Independence is an approximation, and the constant-θ assumption doesn't hold inside the 2020 window.** The posterior predictive check fails: March 2020 had 11 drop days, and the model reproduces that in fewer than 1% of simulations (P = 0.009, and P = 0.002 for the month-to-month spread). Drop days are over-dispersed between months: the dispersion is 3.6 in 2020, so the 220 days carry about as much information as 60 independent days. A "less certain" version that accounts for this still gives a likely rise, P(δ > 0) = 0.97, but a much wider interval for its size: 8.7 points (−0.6 to 19.7). Treat the main intervals as too narrow.
- **The effect faded.** The drop share was 7.0% in 2021–2025, below the earlier baseline. Over Feb 2020 – Mar 2025 as a whole, there is no rise (δ = −0.9 points).
- **One stock, one threshold, one window.** The window end (31 Dec 2020) was a judgement call; the first 3 months alone show a much larger rise.

A natural next step would be a hierarchical model that lets θ vary by month, to show when the risk rose and when it fell back.

## How to reproduce

You need R ≥ 4.3 and no packages; the script uses base R only. The course version ran on R 4.3.3, and the commands below were tested on R 4.5.2 with identical results. The run takes a few seconds.

The script reads `Mastercard_stock_history.csv` from the **working directory**, so run it from inside `data/`:

```bash
git clone https://github.com/BLESSING-F/mastercard-covid-bayesian.git
cd mastercard-covid-bayesian/data
Rscript ../mastercard_drop_analysis.R
```

Or from an R console started in the repository folder:

```r
setwd("data")
source("../mastercard_drop_analysis.R")
```

In RStudio, use *Session → Set Working Directory → Choose Directory…*, pick `data/`, then run `source("../mastercard_drop_analysis.R")`. *"To Source File Location"* won't work here, because the script and the CSV are in different folders. If the working directory is wrong, the script stops with a message saying so.

To also save the five figures, set `save_figures <- TRUE` in Part 0. The PNGs are written to the working directory (`data/`); the copies in `figures/` came from such a run. When you run with `Rscript`, R also writes an `Rplots.pdf` there. Both are gitignored.

**Expected output, to check that it ran correctly:**

- Part 4: `earlier 337 3456 0.0975` and `win2020 39 220 0.1773`.
- Part 6: main prior `mean_exact 0.180`, interval `0.133 – 0.233`; δ mean `0.0826`, `P_gt_0 0.9999`, `P_gt_2 0.9946`, `P_gt_5 0.8965`, `P_gt_10 0.2467`.
- Part 6B: exact `P(δ > 0) = 0.9998`, `P(δ > 0.05) = 0.8958`.

## Repository structure

```
mastercard-covid-bayesian/
├── README.md
├── LICENSE                       # MIT for code; the data stays CC0
├── .gitignore
├── mastercard_drop_analysis.R    # the full analysis, as submitted (Parts 0–9)
├── data/
│   └── Mastercard_stock_history.csv
├── figures/                      # the 5 figures produced by the script
└── docs/
    └── course_README.txt         # the original README submitted with the course project
```

The script prints a header for each part: 0 settings, 1 data, 2 data checks, 3 periods and threshold, 4 counts, 5 exploration (fig1, fig2), 6 model and posteriors (fig3, fig3b), 6B verification, 7 posterior predictive check (fig4), 7B robustness, 7C independence checks, 8 year-to-year benchmark, 9 R version.

## Author

Shamshimetova Feruza: sole author of the analysis, code, figures and slides.

Submitted as the Group 5 final project in SDS 207 Applied Bayesian Statistics (SDU, 2026). The names on the slides are the group as registered for the course; all work in this repository is mine.

[`docs/course_README.txt`](docs/course_README.txt) is the original README submitted with the course project. It and `mastercard_drop_analysis.R` are kept exactly as submitted; the script was only renamed (from `Group5_Analysis.R`, the name the course README uses). The presentation slides are not included in this repository.

## AI use

Claude was used to help plan the analysis and debug code. I chose the research question, dataset, threshold, priors and analysis choices, reproduced every result by running mastercard_drop_analysis.R, and understand all of the code.

## License

The code and my own materials are released under the [MIT License](LICENSE). The data (`data/Mastercard_stock_history.csv`) is not covered by the MIT License; it remains under its original [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) dedication.
