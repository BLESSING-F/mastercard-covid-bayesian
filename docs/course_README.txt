SDS 207 Applied Bayesian Project - Group 5
Mastercard: did the probability of a large daily drop rise during the 2020 COVID shock?
==========================================================================================

RESEARCH QUESTION
How much did the probability of a daily drop of more than 2% in Mastercard's stock
rise during the 2020 COVID shock compared with its earlier history, and how sure are we?

FILES IN THIS FOLDER
  Group5_Analysis.R                   The full analysis (data checks, exploration, model, checks)
  Mastercard_stock_history.csv        Mastercard daily stock data (renamed from Mastercard_stock_history.csv)
  README.txt                          This file
  Group5_Presentation.pdf             Presentation slides

DATA
  Source: Kaggle, MasterCard Stock Data - Latest and Updated by Kalilur Rahman, https://www.kaggle.com/datasets/kalilurrahman/mastercard-stock-data-latest-and-updated?select=Mastercard_stock_history.csv, licence: https://creativecommons.org/publicdomain/zero/1.0/.
          The dataset owner downloaded it from Yahoo! Finance with a Python script.
  Accessed: 8th November 2026
  Rows: 4,733 trading days, 2006-05-25 to 2025-03-18 (4,732 daily returns).
  Columns used: Date and Close (closing price, adjusted for splits and dividends).
  Dividends and Stock Splits are used only to check the price adjustment.
  No missing values. The data are real, not simulated.

HOW TO RUN
  1. Put Group5_Analysis.R and Mastercard_stock_history.csv in the SAME folder.
  2. Open Group5_Analysis.R in RStudio.
  3. Session > Set Working Directory > To Source File Location.
  4. Session > Restart R, then click "Source" to run the whole script.
  5. To also save the figures as PNG files, set save_figures <- TRUE in Part 0.
  The script stops with a clear message if the data file is not found.

SOFTWARE
  R version: R version 4.3.3 (2024-02-29) 
  Packages: none. The script uses base R only.
  Random seed: set.seed(207), so every run gives the same numbers.
  Running time: under a minute on a normal laptop.

WHAT THE SCRIPT DOES (each part prints its own header in the Console)
  Part 0   Settings: data file, -2% threshold, period dates, seed
  Part 1   Read the data and compute daily returns
  Part 2   Data checks: missing values, gaps between trading days, split and dividend checks
  Part 3   The two periods and the threshold table
  Part 4   Drop days and counts
  Part 5   Data exploration, Figures 1 and 2
  Part 6   Beta-Binomial model: posteriors, rise delta, probabilities, Figures 3 and 3b
  Part 6B  Verification: parameterisation, grid approximation, SD formula, exact integrals, MCSE
  Part 7   Posterior predictive check by month, Figure 4
  Part 7B  Robustness: prior concentration and data choices
  Part 7C  Independence checks: lag-1 correlation, dispersion, "less certain" row
  Part 8   Year-to-year benchmark for the 5-percentage-point threshold
  Part 9   R version

KEY RESULTS TO CHECK THAT THE SCRIPT RAN CORRECTLY
  Counts: earlier period 337 drop days / 3,456 days; 2020 window 39 / 220.
  Main prior Beta(1, 1): theta_2020 | y ~ Beta(40, 182), mean about 0.180.
  P(theta_2020 > theta_earlier | y) about 0.9998; P(rise > 5 points | y) about 0.90.

FIGURES (saved when save_figures <- TRUE)
  fig1_drop_share_by_year.png   Share of drop days by year
  fig2_daily_returns.png        Daily returns over time with the -2% threshold
  fig3_posteriors.png           Posterior densities of the drop probability
  fig3b_delta.png               Posterior of the rise delta
  fig4_ppc_busiest_month.png    Posterior predictive check


AI use:Claude was used to help plan the analysis and debug code. The research question, dataset, threshold, priors and analysis choices were
decided by the group. Every result in the report was
reproduced by running Group5_Analysis.R, and the group checks that it understands
all submitted code.
