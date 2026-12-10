# Input is one privacy-reviewed, portfolio-scoped GA4 aggregate row for one period.
# Required CSV columns: start_date,end_date,users,new_users,sessions,engaged_sessions,views
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L) stop("Supply a path to the authorized GA4 aggregate CSV.")
x <- read.csv(args[1])
required <- c("start_date", "end_date", "users", "new_users", "sessions", "engaged_sessions", "views")
stopifnot(nrow(x) == 1L, all(required %in% names(x)))
start <- as.Date(x$start_date, format = "%Y-%m-%d")
end <- as.Date(x$end_date, format = "%Y-%m-%d")
counts <- unlist(x[required[-(1:2)]], use.names = FALSE)
stopifnot(!is.na(start), !is.na(end), start <= end, is.numeric(counts),
          all(is.finite(counts) & counts >= 0 & counts == trunc(counts)),
          x$engaged_sessions <= x$sessions)
x$engagement_rate <- if (x$sessions > 0) x$engaged_sessions / x$sessions else NA_real_
write.csv(x[c(required, "engagement_rate")], stdout(), row.names = FALSE)
