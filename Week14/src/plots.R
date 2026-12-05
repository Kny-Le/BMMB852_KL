#!/usr/bin/env Rscript

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 4 || !args[4] %in% c("heatmap", "pca")) {
  stop("Usage: Rscript src/plots.R COUNT_MATRIX DESIGN OUTPUT {heatmap|pca}")
}

counts <- read.csv(args[1], check.names = FALSE, stringsAsFactors = FALSE)
design <- read.csv(args[2], check.names = FALSE, stringsAsFactors = FALSE)
if (!all(c("id", "name") %in% names(counts)) ||
    !all(c("sample", "group", "color") %in% names(design))) {
  stop("Count matrix must contain id and name; design must contain sample, group, and color.")
}
if (anyNA(design$sample) || anyDuplicated(design$sample) ||
    anyNA(design$group) || anyNA(design$color) ||
    !all(design$sample %in% names(counts)) || nrow(design) < 2) {
  stop("Design must contain at least two unique samples present in the count matrix, with groups and colors.")
}

# Match the sample columns to the design, rather than relying on CSV column order.
sample_counts <- counts[, design$sample, drop = FALSE]
if (!all(vapply(sample_counts, is.numeric, logical(1)))) {
  stop("All sample count columns must be numeric.")
}
sample_counts <- as.matrix(sample_counts)
if (anyNA(sample_counts) || any(!is.finite(sample_counts)) || any(sample_counts < 0)) {
  stop("Counts must be finite, non-negative numbers.")
}
library_sizes <- colSums(sample_counts)
if (any(library_sizes == 0)) stop("Every sample must have a nonzero count total.")

# Remove very low-count genes and transform counts per million for visualization.
keep <- rowSums(sample_counts) >= 10
sample_counts <- sample_counts[keep, , drop = FALSE]
gene_labels <- counts$name[keep]
gene_labels[is.na(gene_labels) | gene_labels == ""] <- counts$id[keep][is.na(gene_labels) | gene_labels == ""]
rownames(sample_counts) <- make.unique(gene_labels)
log_cpm <- log2(sweep(sample_counts, 2, library_sizes, "/") * 1e6 + 1)
gene_variance <- apply(log_cpm, 1, var)
variable_genes <- order(gene_variance, decreasing = TRUE)
variable_genes <- variable_genes[is.finite(gene_variance[variable_genes]) & gene_variance[variable_genes] > 0]
if (length(variable_genes) < 2) stop("At least two variable genes with sufficient counts are needed.")

dir.create(dirname(args[3]), recursive = TRUE, showWarnings = FALSE)
if (args[4] == "heatmap") {
  selected <- log_cpm[head(variable_genes, 50), , drop = FALSE]
  # Standardize each gene so colors show relative expression across samples.
  z_scores <- t(scale(t(selected)))
    palette <- colorRampPalette(c("#2456A6", "#F7F7F7", "#B72532"))(100)
    limit <- max(abs(z_scores))
    breaks <- seq(-limit, limit, length.out = length(palette) + 1)
  png(args[3], width = 1600, height = 1800, res = 150)
  heatmap(z_scores, scale = "none", ColSideColors = design$color,
      col = palette, breaks = breaks,
          margins = c(7, 12), cexRow = 0.6, cexCol = 0.9,
          main = "Most variable genes (row z-scores)")
    # Add a color key in the empty upper-left area of the heatmap.
    par(fig = c(0.02, 0.19, 0.78, 0.96), mar = c(3, 0.5, 2, 0.5), new = TRUE)
    plot.new()
    plot.window(xlim = c(-limit, limit), ylim = c(0, 1), xaxs = "i", yaxs = "i")
    rect(breaks[-length(breaks)], 0, breaks[-1], 1, col = palette, border = NA)
    box()
    axis(1, at = c(-limit, 0, limit), labels = sprintf("%.1f", c(-limit, 0, limit)),
         cex.axis = 0.7)
    title(main = "Row z-score", cex.main = 0.8)
  dev.off()
} else {
  selected <- log_cpm[head(variable_genes, 500), , drop = FALSE]
  pca <- prcomp(t(selected), center = TRUE, scale. = FALSE)
  variance <- 100 * pca$sdev^2 / sum(pca$sdev^2)
  png(args[3], width = 1500, height = 1200, res = 150)
  par(mar = c(5, 5, 4, 2))
    y_range <- range(pca$x[, 2])
    y_padding <- max(diff(y_range) * 0.12, 1)
  plot(pca$x[, 1], pca$x[, 2], col = design$color, pch = 19, cex = 2,
      ylim = y_range + c(-y_padding, y_padding),
       xlab = sprintf("PC1 (%.1f%% variance)", variance[1]),
       ylab = sprintf("PC2 (%.1f%% variance)", variance[2]),
       main = "PCA of log2 counts per million")
  text(pca$x[, 1], pca$x[, 2], labels = design$sample, pos = 3, offset = 0.8)
  groups <- !duplicated(design$group)
  legend("topright", legend = design$group[groups], col = design$color[groups],
         pch = 19, bty = "n")
  dev.off()
}