#!/usr/bin/env Rscript

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 2) stop("Usage: Rscript src/volcano.R DE_RESULTS OUTPUT")

results <- read.csv(args[1], check.names = FALSE)
if (!all(c("id", "name", "log2FoldChange", "padj") %in% names(results)) ||
    !is.numeric(results$log2FoldChange) || !is.numeric(results$padj)) {
  stop("Results must contain id, name, and numeric log2FoldChange and padj columns.")
}
valid <- is.finite(results$log2FoldChange) & is.finite(results$padj) &
  results$padj >= 0 & results$padj <= 1
if (!any(valid)) stop("No genes have a finite fold change and adjusted p-value.")
results <- results[valid, , drop = FALSE]

# Protect against log10(0) if a p-value is too small to represent in R.
neg_log_padj <- -log10(pmax(results$padj, .Machine$double.xmin))
significant <- results$padj < 0.05
colors <- rep("#A6ADB4", nrow(results))
colors[significant & results$log2FoldChange < 0] <- "#005B8E"
colors[significant & results$log2FoldChange > 0] <- "#AA4B00"

dir.create(dirname(args[2]), recursive = TRUE, showWarnings = FALSE)
png(args[2], width = 1500, height = 1200, res = 150)
par(mar = c(5, 5, 4, 2))
plot(results$log2FoldChange, neg_log_padj, pch = 19, cex = 0.65,
     col = colors, xlab = "log2 fold change (NaP / NT)",
     ylab = expression(-log[10]("adjusted p-value")),
     main = "Differential expression: NaP vs NT")
abline(h = -log10(0.05), lty = 2, col = "#555555")
abline(v = 0, lty = 3, col = "#777777")
# Label the most extreme fold changes among the plotted genes.
extremes <- unique(c(which.min(results$log2FoldChange),
                     which.max(results$log2FoldChange)))
for (i in extremes) {
  gene <- results$name[i]
  if (is.na(gene) || !nzchar(gene)) gene <- results$id[i]
  label <- sprintf("%s (%.2f)", gene, results$log2FoldChange[i])
  direction <- if (i == extremes[1]) 1 else -1
  x <- results$log2FoldChange[i]
  y <- neg_log_padj[i]
  bounds <- par("usr")
  label_x <- x + direction * diff(bounds[1:2]) * 0.02
  label_y <- min(y + diff(bounds[3:4]) * 0.04, bounds[4] - diff(bounds[3:4]) * 0.04)
  segments(x, y, label_x, label_y, col = "#555555")
  text(label_x, label_y, labels = label, pos = if (direction > 0) 4 else 2,
       cex = 0.8, offset = 0.2)
}
# Label the five most significant genes, without duplicating extreme labels.
top_significant <- which(significant)
top_significant <- head(top_significant[order(results$padj[top_significant])], 5)
for (i in setdiff(top_significant, extremes)) {
  gene <- results$name[i]
  if (is.na(gene) || !nzchar(gene)) gene <- results$id[i]
  label <- sprintf("%s (%.2f)", gene, results$log2FoldChange[i])
  x <- results$log2FoldChange[i]
  y <- neg_log_padj[i]
  direction <- if (x <= 0) 1 else -1
  label_x <- x + direction * diff(par("usr")[1:2]) * 0.02
  segments(x, y, label_x, y, col = "#555555")
  text(label_x, y, labels = label, pos = if (direction > 0) 4 else 2,
       cex = 0.8, offset = 0.2)
}
legend("topright", legend = c("Higher in NaP", "Higher in NT", "Not significant"),
       col = c("#AA4B00", "#005B8E", "#A6ADB4"), pch = 19, bty = "n",
       title = "Adjusted p < 0.05")
dev.off()
cat("Plotted", nrow(results), "genes; omitted", sum(!valid),
    "without a usable fold change or adjusted p-value.\n")