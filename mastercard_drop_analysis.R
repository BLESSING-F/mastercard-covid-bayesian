# =====================================================================
# SDS 207 Bayesian project - Group 5 - ANALYSIS SCRIPT
# Question: how much did the probability of a daily drop of more than 2%
# in Mastercard's stock rise during the 2020 COVID shock compared with its
# earlier history, and how sure are we?
#
# HOW TO RUN (everyone):
#   1. Put this script and Mastercard_stock_history.csv in the SAME folder.
#   2. In RStudio: Session > Set Working Directory > To Source File Location
#   3. Session > Restart R, then click "Source".
# Uses base R only - no packages to install.
#
# HOW TO FIND YOUR WAY:
#   - Every part prints a big header in the Console, e.g. "PART 4. COUNTS".
#   - In RStudio, Ctrl+Shift+O (Cmd+Shift+O on Mac) opens an outline of all
#     parts; click a part to jump to it.
#   - To run ONE part only: put the cursor inside it and press Ctrl+Alt+T.
#     (Run Parts 0-4 first: the later parts need their results.)
# =====================================================================


# ---- PART 0. Settings (change settings HERE only) ---------------------
set.seed(207)
data_file      <- "Mastercard_stock_history.csv"
drop_threshold <- -0.02                  # main threshold: drop day = return below -2%
split_date     <- as.Date("2020-02-20")  # start of the COVID shock window
window_end     <- as.Date("2020-12-31")  # end of the window (a group decision)
save_figures   <- FALSE               # TRUE = also save the figures as PNG files

# Two small helpers that make the Console output easy to read
part <- function(title) {                # big header for each part
  cat("\n\n", strrep("=", 70), "\n", title, "\n", strrep("=", 70), "\n", sep = "")
}
label <- function(text) {                # small header for each table or result
  cat("\n--- ", text, " ---\n", sep = "")
}


# ---- PART 1. Read the data and compute daily returns ------------------
part("PART 1. READ THE DATA")

if (!file.exists(data_file)) {
  stop("Data file not found. Put the CSV in the same folder as this script ",
       "and set the working directory to it. Current folder: ", getwd())
}
mc <- read.csv(data_file)                # 'mc' = Mastercard table (not 'df': that is a built-in function)

mc$Date <- as.Date(substr(mc$Date, 1, 10))   # keep only the day, e.g. "2006-05-25"
mc <- mc[order(mc$Date), ]                   # oldest -> newest (returns need this order)

# Daily return = (today - yesterday) / yesterday
mc$prev <- c(NA, head(mc$Close, -1))         # yesterday's closing price
mc$ret  <- mc$Close / mc$prev - 1            # first day has no yesterday -> NA
mc      <- mc[-1, ]                          # R: -1 means "remove row 1" (not "last row" as in Python)

label("Rows and dates")
cat("Daily returns:", nrow(mc), "\n")
cat("From", format(min(mc$Date)), "to", format(max(mc$Date)), "\n")


# ---- PART 2. Data checks: missing values and price adjustment ---------
part("PART 2. DATA CHECKS")

label("Missing values and duplicate dates")
cat("Missing values:", sum(is.na(mc[, c("Date", "Close", "ret")])), "\n")
cat("Duplicate dates:", sum(duplicated(mc$Date)), "\n")
cat("Zero or negative prices:", sum(mc$Close <= 0), "\n")
cat("Days with zero volume:", sum(mc$Volume == 0), "\n")

label("Eligible consecutive returns: gaps between trading days (in calendar days)")
# Each return must compare a day with the PREVIOUS TRADING DAY. Gaps of 1 day are
# normal weekdays, 3 days are weekends, 2 and 4 days are holidays. A larger gap
# could mean missing trading days.
prev_date <- c(as.Date("2006-05-25"), head(mc$Date, -1))   # date of the previous trading day
gap_days  <- as.numeric(mc$Date - prev_date)                # gap before each return
print(table(gap_days))
cat("Returns after a gap of more than 4 days:\n")
print(mc[gap_days > 4, c("Date", "prev", "Close", "ret")], row.names = FALSE)
cat("Eligible returns: total", nrow(mc),
    "| earlier", sum(mc$Date < split_date),
    "| 2020 window", sum(mc$Date >= split_date & mc$Date <= window_end), "\n")

label("Split check (2014 split): a return near -90% would mean prices are NOT split-adjusted")
print(mc[mc$Stock.Splits > 0, c("Date", "Close", "prev", "ret", "Stock.Splits")], row.names = FALSE)

label("Dividend check: add each dividend back and see if any drop day changes")
div <- mc[mc$Dividends > 0, ]
div$ret_alt <- (div$Close + div$Dividends) / div$prev - 1
cat("Dividend days:", nrow(div), "\n")
cat("Largest dividend as % of price:", round(100 * max(div$Dividends / div$Close), 3), "\n")
cat("Days whose drop status would change:\n")
print(div[(div$ret < drop_threshold) != (div$ret_alt < drop_threshold),
          c("Date", "ret", "ret_alt")], row.names = FALSE)

# ---- PART 3. Periods and threshold table -------------------------------
part("PART 3. PERIODS AND THRESHOLD")

earlier <- mc[mc$Date <  split_date, ]                         # 2006 to 2020-02-19
win2020 <- mc[mc$Date >= split_date & mc$Date <= window_end, ] # 2020-02-20 to 2020-12-31

label("Threshold table: evidence for the threshold choice (does not change drop_threshold)")
thr <- c(-0.01, -0.02, -0.03, -0.05)
thr_tab <- data.frame(
  threshold     = thr,
  earlier_days  = sapply(thr, function(t) sum(earlier$ret < t)),
  earlier_share = round(sapply(thr, function(t) mean(earlier$ret < t)), 3),
  win2020_days  = sapply(thr, function(t) sum(win2020$ret < t)),
  win2020_share = round(sapply(thr, function(t) mean(win2020$ret < t)), 3)
)
print(thr_tab, row.names = FALSE)
cat("Share of all days with a small move (|return| < 1%):",
    round(mean(abs(mc$ret) < 0.01), 3), "\n")
cat("Alternative considered: 5th percentile of earlier returns (95% one-day VaR):",
    round(100 * quantile(earlier$ret, 0.05), 2), "%\n")


# ---- PART 4. Drop days and counts --------------------------------------
part("PART 4. DROP DAYS AND COUNTS")

mc$drop      <- as.integer(mc$ret < drop_threshold)   # 1 = drop day, 0 = otherwise
earlier$drop <- as.integer(earlier$ret < drop_threshold)
win2020$drop <- as.integer(win2020$ret < drop_threshold)
mc$year      <- as.integer(format(mc$Date, "%Y"))

label("Counts: x = drop days, n = trading days")
counts <- data.frame(
  period = c("earlier", "win2020"),
  x      = c(sum(earlier$drop), sum(win2020$drop)),
  n      = c(nrow(earlier),     nrow(win2020))
)
counts$share <- round(counts$x / counts$n, 4)
print(counts, row.names = FALSE)
cat("Reference: earlier 337/3456, win2020 39/220\n")


# ---- PART 5. Exploring the data -----------------------------------------
part("PART 5. DATA EXPLORATION")

label("Daily returns by period (in %)")
summ <- function(r) c(days   = length(r),       mean   = 100 * mean(r),
                      median = 100 * median(r), sd     = 100 * sd(r),
                      min    = 100 * min(r),    max    = 100 * max(r),
                      drops  = sum(r < drop_threshold),
                      share  = 100 * mean(r < drop_threshold))
desc <- rbind(earlier    = summ(earlier$ret),
              win2020    = summ(win2020$ret),
              after_2020 = summ(mc$ret[mc$Date > window_end]),
              all_days   = summ(mc$ret))
print(round(desc, 2))

label("Unusual observations")
cat("Five worst days:\n")
worst <- head(mc[order(mc$ret), c("Date", "ret")], 5)
worst$ret <- round(100 * worst$ret, 1)
print(worst, row.names = FALSE)
cat("Three best days:\n")
best <- head(mc[order(-mc$ret), c("Date", "ret")], 3)
best$ret <- round(100 * best$ret, 1)
print(best, row.names = FALSE)
cat("Days with a move larger than 10%:", sum(abs(mc$ret) > 0.10), "\n")
cat("Days with exactly 0% return:", sum(mc$ret == 0), "\n")

label("Share of drop days by year (%)")
yr_share <- tapply(mc$drop, mc$year, mean)
print(round(100 * yr_share, 1))

# Figure 1: share of drop days per year
if (save_figures) png("fig1_drop_share_by_year.png", width = 1600, height = 1000, res = 200)
barplot(100 * yr_share, names.arg = names(yr_share), las = 2,
        col = ifelse(names(yr_share) == "2020", "red", "grey"),
        ylab = "Drop days (% of trading days)",
        main = "Share of days with a drop below -2%, by year")
abline(h = 100 * mean(earlier$drop), lty = 2)   # dashed line = earlier-period share
if (save_figures) dev.off()

# Figure 2: daily returns over time
if (save_figures) png("fig2_daily_returns.png", width = 1600, height = 1000, res = 200)
plot(mc$Date, 100 * mc$ret, type = "h", col = "grey40",
     xlab = "Date", ylab = "Daily return (%)",
     main = "Mastercard daily returns, 2006-2025")
abline(h = -2, col = "red", lty = 2)                               # drop threshold
abline(v = as.Date(c("2020-02-20", "2020-12-31")), col = "blue")   # 2020 window
if (save_figures) dev.off()


# ---- PART 6. Core model: Beta-Binomial posteriors ----------------------
part("PART 6. MODEL AND POSTERIORS")
# Likelihood: drop days ~ Binomial(n, theta). Prior: theta ~ Beta(a, b).
# Posterior (conjugate): theta | data ~ Beta(a + x, b + n - x).
x0 <- counts$x[counts$period == "earlier"]; n0 <- counts$n[counts$period == "earlier"]
x1 <- counts$x[counts$period == "win2020"]; n1 <- counts$n[counts$period == "win2020"]

# Priors:
#   Earlier period: Beta(1, 1) (with 3,456 days the prior hardly matters)
#   2020 window, A: Beta(1, 1)        MAIN analysis (flat, each period uses only its own data)
#   2020 window, B: Beta(9.75, 90.25) EMPIRICAL-BAYES SENSITIVITY CHECK: mean 0.0975 from the
#                   earlier period, strength 100. It uses the earlier data twice, which pulls
#                   theta_2020 toward theta_earlier.
priors <- data.frame(name = c("A: Beta(1, 1) main", "B: Beta(9.75, 90.25) emp. Bayes"),
                     a    = c(1, 9.75),
                     b    = c(1, 90.25))
n_sim <- 100000
set.seed(207)                                     # makes this part repeatable on its own

theta_earlier <- rbeta(n_sim, 1 + x0, 1 + n0 - x0)

draws_2020 <- list()                              # posterior draws of theta for 2020, one per prior
theta_tab  <- data.frame()                        # summary of theta (2020)
delta_tab  <- data.frame()                        # summary of the rise: delta = theta_2020 - theta_earlier
for (k in 1:nrow(priors)) {
  a_post <- priors$a[k] + x1                      # a + x
  b_post <- priors$b[k] + n1 - x1                 # b + n - x
  th     <- rbeta(n_sim, a_post, b_post)          # draws from the posterior of theta (2020)
  delta  <- th - theta_earlier                    # one draw of the rise per pair of draws
  draws_2020[[k]] <- th

  theta_tab <- rbind(theta_tab, data.frame(
    prior      = priors$name[k],
    mean_sim   = mean(th),
    mean_exact = a_post / (a_post + b_post),      # exact posterior mean, to check the simulation
    lo95       = as.numeric(quantile(th, 0.025)),
    hi95       = as.numeric(quantile(th, 0.975)),
    lo95_exact = qbeta(0.025, a_post, b_post),
    hi95_exact = qbeta(0.975, a_post, b_post)))

  delta_tab <- rbind(delta_tab, data.frame(
    prior   = priors$name[k],
    mean    = mean(delta),
    lo95    = as.numeric(quantile(delta, 0.025)),
    hi95    = as.numeric(quantile(delta, 0.975)),
    P_gt_0  = mean(delta > 0),                    # P(rise > 0)
    P_gt_2  = mean(delta > 0.02),                 # P(rise > 2 percentage points)
    P_gt_5  = mean(delta > 0.05),                 # P(rise > 5 percentage points)
    P_gt_10 = mean(delta > 0.10)))                # P(rise > 10 percentage points)
}

label("Posterior of theta (2020): simulated vs exact")
print(cbind(prior = theta_tab$prior, round(theta_tab[, -1], 3)), row.names = FALSE)

label("Posterior of the rise delta = theta_2020 - theta_earlier (0.05 = 5 percentage points)")
print(cbind(prior = delta_tab$prior, round(delta_tab[, -1], 4)), row.names = FALSE)

label("Extra summaries: theta_earlier, medians, risk ratio R = theta_2020 / theta_earlier")
cat("theta_earlier: mean", round(mean(theta_earlier), 4),
    "| 95% CI", round(quantile(theta_earlier, c(0.025, 0.975)), 4), "\n")
for (k in 1:nrow(priors)) {
  r <- draws_2020[[k]] / theta_earlier          # ratio per draw (not a ratio of means)
  cat(priors$name[k],
      "| median theta_2020:", round(median(draws_2020[[k]]), 4),
      "| median R:", round(median(r), 2),
      "| 95% CI R:", round(quantile(r, c(0.025, 0.975)), 2), "\n")
}

# Figure 3: posterior densities of theta
if (save_figures) png("fig3_posteriors.png", width = 1600, height = 1000, res = 200)
plot(density(theta_earlier), col = "blue", lwd = 2, xlim = c(0.04, 0.30),
     main = "Posterior of the drop probability", xlab = "theta (probability of a drop day)")
lines(density(draws_2020[[1]]), col = "red",    lwd = 2)
lines(density(draws_2020[[2]]), col = "orange", lwd = 2)
legend("topright", legend = c("Earlier period", "2020, prior A (main)", "2020, prior B (emp. Bayes)"),
       col = c("blue", "red", "orange"), lwd = 2, bty = "n")
if (save_figures) dev.off()


label("How much weight the 2020 data get: w = n / (alpha + beta + n) (Week 4.4)")
# Posterior mean = w * (y/n) + (1 - w) * prior mean
for (k in 1:nrow(priors)) {
  w <- n1 / (priors$a[k] + priors$b[k] + n1)
  cat(priors$name[k], "| data weight w:", round(w, 3), "| prior weight:", round(1 - w, 3), "\n")
}

label("Monte Carlo error vs posterior uncertainty for the mean rise (Week 11)")
for (k in 1:nrow(priors)) {
  d <- draws_2020[[k]] - theta_earlier
  cat(priors$name[k], "| E(delta|y):", round(mean(d), 4),
      "| posterior SD:", round(sd(d), 4),
      "| MCSE = SD/sqrt(M):", round(sd(d) / sqrt(n_sim), 5), "\n")
}
# Posterior SD = uncertainty about the market; MCSE = computer error only.
# MCSE shrinks as n_sim grows, the posterior SD does not.

# Figure 3b: posterior of the rise delta (main prior A), lines at 0 and 5 points
d_main <- draws_2020[[1]] - theta_earlier
if (save_figures) png("fig3b_delta.png", width = 1600, height = 1000, res = 200)
hist(100 * d_main, breaks = 60, col = "grey85", border = "white",
     main = "Posterior of the rise in drop probability (prior A)",
     xlab = "delta = theta_2020 - theta_earlier (percentage points)")
abline(v = 0, lty = 2)                    # no change
abline(v = 5, col = "red", lwd = 2)       # practical threshold: 5 points
if (save_figures) dev.off()


# ---- PART 6B. Verify the calculations and parameterisations ------------
part("PART 6B. VERIFICATION OF THE MODEL FIT")
# Four independent checks that the posterior in Part 6 is computed correctly.

# Check 1: parameterisation. R's dbeta/rbeta use shape1 = alpha, shape2 = beta,
# so the mean of Beta(alpha, beta) must be alpha / (alpha + beta).
label("Check 1: Beta parameterisation (Week 4 and Week 6)")
cat("Prior B mean  m = alpha/(alpha+beta):", 9.75 / (9.75 + 90.25), "(should be 0.0975)\n")
cat("Prior B concentration kappa = alpha+beta:", 9.75 + 90.25, "(should be 100)\n")
cat("Mean of 100,000 rbeta(9.75, 90.25) draws:", round(mean(rbeta(n_sim, 9.75, 90.25)), 4), "\n")

# Check 2: grid approximation (Week 3: posterior proportional to likelihood x prior).
# We do NOT use the conjugate formula here: we multiply likelihood and prior on a
# grid of theta values and normalise. It must match the exact Beta posterior.
label("Check 2: grid approximation vs exact conjugate posterior (theta_2020)")
grid <- seq(0, 1, length.out = 10001)
grid_tab <- data.frame()
for (k in 1:nrow(priors)) {
  unnorm <- dbinom(x1, n1, grid) * dbeta(grid, priors$a[k], priors$b[k])  # p(y|theta) p(theta)
  post   <- unnorm / sum(unnorm)                                        # normalise
  cdf    <- cumsum(post)
  a_post <- priors$a[k] + x1; b_post <- priors$b[k] + n1 - x1
  grid_tab <- rbind(grid_tab, data.frame(
    prior      = priors$name[k],
    mean_grid  = sum(grid * post),
    mean_exact = a_post / (a_post + b_post),
    lo95_grid  = grid[which(cdf >= 0.025)[1]],
    lo95_exact = qbeta(0.025, a_post, b_post),
    hi95_grid  = grid[which(cdf >= 0.975)[1]],
    hi95_exact = qbeta(0.975, a_post, b_post)))
}
print(cbind(prior = grid_tab$prior, round(grid_tab[, -1], 4)), row.names = FALSE)

# Check 3: the spread of delta. The two posteriors are independent (Week 10), so
# Var(delta) = Var(theta_2020) + Var(theta_earlier), with
# Var of Beta(a, b) = a b / ((a + b)^2 (a + b + 1)).
label("Check 3: SD of delta, simulated vs formula (Week 10)")
beta_var <- function(a, b) a * b / ((a + b)^2 * (a + b + 1))
v_earlier <- beta_var(1 + x0, 1 + n0 - x0)
for (k in 1:nrow(priors)) {
  a_post <- priors$a[k] + x1; b_post <- priors$b[k] + n1 - x1
  cat(priors$name[k], "| simulated SD:", round(sd(draws_2020[[k]] - theta_earlier), 5),
      "| formula SD:", round(sqrt(beta_var(a_post, b_post) + v_earlier), 5), "\n")
}

# Check 4: exact probabilities by numerical integration, plus Monte Carlo error.
# P(theta_2020 - theta_earlier > c) = integral of p(theta_2020 | y) * P(theta_earlier < theta_2020 - c | y)
label("Check 4: P(rise > c), exact integral vs simulation, and Monte Carlo SE (Week 11)")
for (k in 1:nrow(priors)) {
  a_post <- priors$a[k] + x1; b_post <- priors$b[k] + n1 - x1
  for (c0 in c(0, 0.05)) {
    exact <- integrate(function(t) dbeta(t, a_post, b_post) *
                         pbeta(t - c0, 1 + x0, 1 + n0 - x0), 0, 1)$value
    p_sim <- mean(draws_2020[[k]] - theta_earlier > c0)
    mcse  <- sqrt(p_sim * (1 - p_sim) / n_sim)
    cat(priors$name[k], "| c =", c0, "| exact:", round(exact, 4),
        "| simulated:", round(p_sim, 4), "| MCSE:", round(mcse, 4), "\n")
  }
}


# ---- PART 7. Posterior predictive check by month -----------------------
part("PART 7. POSTERIOR PREDICTIVE CHECK")
# Idea: if one constant theta fitted the whole window, data simulated from the
# posterior should look like the real data. We compare two features by month.
n_draws     <- 10000
theta_draws <- draws_2020[[1]][1:n_draws]     # main-prior posterior draws of theta (2020) from Part 6

win2020$month <- format(win2020$Date, "%Y-%m")
month_x <- tapply(win2020$drop, win2020$month, sum)      # drop days per month (observed)
month_n <- tapply(win2020$drop, win2020$month, length)   # trading days per month

label("Observed drop days per month (2020 window)")
print(rbind(drop_days = month_x, days = month_n))

obs_max <- max(month_x)                       # feature 1: drop days in the busiest month
obs_var <- var(month_x / month_n)             # feature 2: spread of the monthly shares

sim_max <- numeric(n_draws)
sim_var <- numeric(n_draws)
for (i in 1:n_draws) {
  # simulate monthly drop counts using one theta draw (days treated as independent)
  y_rep      <- rbinom(length(month_n), size = month_n, prob = theta_draws[i])
  sim_max[i] <- max(y_rep)
  sim_var[i] <- var(y_rep / month_n)
}

label("Check results (a very small probability = the model does NOT reproduce this feature)")
cat("Busiest month: observed", obs_max, "| simulated mean", round(mean(sim_max), 1), "\n")
cat("P(simulated busiest month >= observed):", round(mean(sim_max >= obs_max), 4), "\n")
cat("P(simulated spread >= observed spread):", round(mean(sim_var >= obs_var), 4), "\n")

# Figure 4: predictive check
if (save_figures) png("fig4_ppc_busiest_month.png", width = 1600, height = 1000, res = 200)
hist(sim_max, breaks = seq(-0.5, max(sim_max, obs_max) + 0.5, by = 1),
     main = "Posterior predictive check: busiest month",
     xlab = "Drop days in the busiest month (simulated)")
abline(v = obs_max, col = "red", lwd = 2)     # red line = observed value
if (save_figures) dev.off()


# ---- PART 7B. Robustness: priors and data choices ----------------------
part("PART 7B. ROBUSTNESS")

# One function for every variant: returns the key results for the rise delta
rob <- function(name, e_ret, w_ret, thr = drop_threshold, a = 1, b = 1) {
  ex <- sum(e_ret < thr); en <- length(e_ret)
  wx <- sum(w_ret < thr); wn <- length(w_ret)
  t0 <- rbeta(n_sim, 1 + ex, 1 + en - ex)       # earlier: flat prior
  t1 <- rbeta(n_sim, a + wx, b + wn - wx)       # 2020: prior Beta(a, b)
  d  <- t1 - t0
  data.frame(variant = name, earlier = paste0(ex, "/", en), window = paste0(wx, "/", wn),
             mean_2020 = round((a + wx) / (a + b + wn), 3),
             delta = round(100 * mean(d), 1),
             lo95 = round(100 * quantile(d, 0.025), 1),
             hi95 = round(100 * quantile(d, 0.975), 1),
             P_gt_0 = round(mean(d > 0), 4), P_gt_5 = round(mean(d > 0.05), 3))
}
set.seed(207)

label("1. Prior sensitivity: centre m = 0.0975, concentration kappa varies")
m <- x0 / n0
prior_rob <- rbind(rob("A: Beta(1, 1) main", earlier$ret, win2020$ret),
                   do.call(rbind, lapply(c(2, 20, 100, 350, n0), function(k)
                     rob(paste("kappa =", k), earlier$ret, win2020$ret, a = m * k, b = (1 - m) * k))))
print(prior_rob, row.names = FALSE)

label("2. Data choices (all with prior A)")
nber   <- earlier$Date >= as.Date("2007-12-01") & earlier$Date <= as.Date("2009-06-30")
in_win <- function(end) mc$ret[mc$Date >= split_date & mc$Date <= as.Date(end)]
data_rob <- rbind(
  rob("Main", earlier$ret, win2020$ret),
  rob("Baseline without 2008", earlier$ret[format(earlier$Date, "%Y") != "2008"], win2020$ret),
  rob("Baseline without NBER recession", earlier$ret[!nber], win2020$ret),
  rob("Threshold -3%", earlier$ret, win2020$ret, thr = -0.03),
  rob("Window: first 3 months", earlier$ret, in_win("2020-05-19")),
  rob("Window: first 6 months", earlier$ret, in_win("2020-08-19")),
  rob("Window: through 2025", earlier$ret, in_win("2025-12-31")))
print(data_rob, row.names = FALSE)

label("3. Prior-data conflict: what the earlier data predict for the 2020 window")
pred <- rbinom(n_sim, n1, rbeta(n_sim, 1 + x0, 1 + n0 - x0))   # posterior predictive counts
cat("Predicted drop days: mean", round(mean(pred), 1), "| sd", round(sd(pred), 1),
    "| observed", x1, "| P(predicted >= observed):", round(mean(pred >= x1), 4), "\n")


# ---- PART 7C. Independence: clustering and dispersion -------------------
part("PART 7C. INDEPENDENCE CHECKS (DECISION LOG SECTION 6)")

label("1. Day-to-day dependence of the drop indicator")
lag1 <- function(d) cor(head(d, -1), tail(d, -1))   # correlation of today with yesterday
cat("Lag-1 autocorrelation: earlier", round(lag1(earlier$drop), 3),
    "| 2020 window", round(lag1(win2020$drop), 3), "\n")
obs_pairs <- sum(head(win2020$drop, -1) & tail(win2020$drop, -1))   # two drop days in a row
sim_pairs <- sapply(1:5000, function(i) {
  y <- rbinom(n1, 1, theta_draws[(i - 1) %% n_draws + 1])
  sum(head(y, -1) & tail(y, -1))
})
cat("Adjacent drop-day pairs in 2020: observed", obs_pairs,
    "| simulated mean", round(mean(sim_pairs), 1), "\n")


label("2. Dispersion between blocks (1 = Binomial fits; larger = more clustering)")
disp <- function(drop, block) {
  y <- tapply(drop, block, sum); n <- tapply(drop, block, length)
  p <- sum(y) / sum(n)
  X2 <- sum((y - n * p)^2 / (n * p * (1 - p)))
  X2 / (length(y) - 1)
}
phi_2020 <- disp(win2020$drop, format(win2020$Date, "%Y-%m"))
phi_e_yr <- disp(earlier$drop, format(earlier$Date, "%Y"))
phi_e_mo <- disp(earlier$drop, format(earlier$Date, "%Y-%m"))
cat("2020 window, by month:", round(phi_2020, 2), "| effective days:", round(n1 / phi_2020), "\n")
cat("Earlier, by year:     ", round(phi_e_yr, 2), "| effective days:", round(n0 / phi_e_yr), "\n")
cat("Earlier, by month:    ", round(phi_e_mo, 2), "| effective days:", round(n0 / phi_e_mo), "\n")


label("3. 'Less certain' row: data count as fewer days (flat priors, yearly blocks for earlier)")
lc_e <- rbeta(n_sim, 1 + x0 / phi_e_yr, 1 + (n0 - x0) / phi_e_yr)
lc_w <- rbeta(n_sim, 1 + x1 / phi_2020, 1 + (n1 - x1) / phi_2020)
lc_d <- lc_w - lc_e
cat("theta_2020: mean", round(mean(lc_w), 3),
    "| 95% CI", round(quantile(lc_w, c(0.025, 0.975)), 3), "\n")
cat("delta: mean", round(100 * mean(lc_d), 1), "points",
    "| 95% CI", round(100 * quantile(lc_d, c(0.025, 0.975)), 1), "\n")
cat("P(delta > 0):", round(mean(lc_d > 0), 3), "| P(delta > 0.05):", round(mean(lc_d > 0.05), 3),
    "| P(delta > 0.10):", round(mean(lc_d > 0.10), 3), "\n")


# ---- PART 8. Year-to-year variation before 2020 (5-point benchmark) ----
part("PART 8. YEAR-TO-YEAR BENCHMARK FOR THE 5-POINT THRESHOLD")
# Years before 2020 only, and only full years (more than 200 trading days),
# so 2020 is not used to judge 2020.
yr_x   <- tapply(mc$drop, mc$year, sum)       # drop days per year
yr_n   <- tapply(mc$drop, mc$year, length)    # trading days per year
yearly <- data.frame(year = as.integer(names(yr_x)), x = as.vector(yr_x), n = as.vector(yr_n))
yearly$share <- yearly$x / yearly$n
bench  <- yearly[yearly$year < 2020 & yearly$n > 200, ]
base_share <- x0 / n0

label("Yearly drop shares used")
print(data.frame(year = bench$year, share = round(bench$share, 3)), row.names = FALSE)

label("Summary")
cat("Median yearly share:", round(median(bench$share), 3), "\n")
cat("Middle half (25% to 75%):", round(quantile(bench$share, c(0.25, 0.75)), 3), "\n")
cat("SD across years:", round(sd(bench$share), 3),
    "| SD without 2008:", round(sd(bench$share[bench$year != 2008]), 3), "\n")
cat("Years more than 5 points from the baseline:",
    sum(abs(bench$share - base_share) > 0.05), "of", nrow(bench), "\n")
cat("5 points of a 252-day year =", 0.05 * 252, "drop days\n")


# ---- PART 9. Record the setup (for the README) --------------------------
part("PART 9. SETUP")
cat(R.version.string, "\n")

# =====================================================================
# DONE: data checks, exploration, model, verification, predictive check,
# robustness (priors and data choices) and independence checks.
# =====================================================================
