# Run from the project root: Rscript analysis/ecommerce/reproduce.R
funnel_dir <- "analysis/ecommerce"
result <- read.csv(file.path(funnel_dir, "results.csv"))
fields <- c("views", "carts", "checkouts", "purchases")
total <- result[result$segment == "ALL", ]
devices <- result[result$segment != "ALL", ]
stopifnot(nrow(total) == 1, !anyDuplicated(result$segment),
          all(colSums(devices[fields]) == unlist(total[fields])),
          all(result$views >= result$carts & result$carts >= result$checkouts &
              result$checkouts >= result$purchases & result$purchases >= 0),
          total$observed_days == 92,
          total$raw_stage_events - total$excluded_events >= total$distinct_valid_stage_rows,
          total$purchases <= total$purchasing_sessions,
          total$purchasing_sessions <= total$purchase_events)
stage_labels <- c("Product view", "Add to cart", "Checkout", "Purchase")
stage_counts <- as.numeric(total[1, fields])
previous <- c(NA, head(stage_counts, -1))
funnel_steps <- data.frame(
  stage = stage_labels, sessions = stage_counts,
  step_rate = stage_counts / previous,
  cumulative_rate = stage_counts / stage_counts[1],
  lost_sessions = previous - stage_counts,
  dropoff_rate = 1 - stage_counts / previous
)
devices$view_to_cart <- devices$carts / devices$views
devices$cart_to_checkout <- devices$checkouts / devices$carts
devices$checkout_to_purchase <- devices$purchases / devices$checkouts
devices$completion <- devices$purchases / devices$views

if (sys.nframe() == 0L) {
  png(file.path(funnel_dir, "funnel.png"), width = 1350, height = 555, res = 150,
      type = if (Sys.info()[["sysname"]] == "Darwin") "quartz" else "cairo")
  par(mar = c(4, 8.5, 1, 3), family = "sans", fg = "#243448", col.axis = "#243448")
  locations <- barplot(rev(stage_counts), names.arg = rev(stage_labels), horiz = TRUE,
                       las = 1, col = "#176b68", border = NA, xlim = c(0, 94000),
                       xlab = "Sessions reaching each ordered stage")
  text(rev(stage_counts), locations, format(rev(stage_counts), big.mark = ","),
       pos = 4, col = "#243448")
  invisible(dev.off())
  print(funnel_steps)
  print(devices[c("segment", "views", "completion")])
}
