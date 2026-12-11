#!/usr/bin/env Rscript

library(ggplot2)
library(grid)

de <- read.csv("results/differential_expression.csv", stringsAsFactors = FALSE)
normalized <- read.csv("results/normalized_counts.csv", row.names = 1,
                       check.names = FALSE)
design <- read.csv("design.csv", stringsAsFactors = FALSE)
go <- read.csv("results/go_bp_enrichment.csv", stringsAsFactors = FALSE)

# Group samples by treatment and use the same donor order within each group.
design$group <- factor(design$group, levels = c("Ctrl", "Dex"))
design <- design[order(design$group, design$celltype), ]
stopifnot(all(design$sample %in% names(normalized)))
de <- de[!is.na(de$padj) & de$padj < 0.05, , drop = FALSE]
de <- head(de[order(de$padj), , drop = FALSE], 20)

empty_plot <- function(title, message) {
  ggplot() + annotate("text", x = 0, y = 0, label = message) +
    labs(title = title) + theme_void(base_size = 11) +
    theme(plot.title = element_text(face = "bold"))
}

if (nrow(de)) {
  stopifnot(all(de$id %in% rownames(normalized)))
  expression <- log2(as.matrix(normalized[de$id, design$sample, drop = FALSE]) + 1)
  row_sd <- apply(expression, 1, sd)
  keep <- is.finite(row_sd) & row_sd > 0
  de <- de[keep, , drop = FALSE]
  expression <- expression[keep, , drop = FALSE]
}
if (nrow(de)) {
  expression <- t(scale(t(expression)))
  gene_labels <- ifelse(is.na(de$gene) | de$gene == "", de$id, de$gene)
  duplicate <- duplicated(gene_labels) | duplicated(gene_labels, fromLast = TRUE)
  gene_labels[duplicate] <- paste(gene_labels[duplicate], de$id[duplicate])
  gene_labels <- make.unique(gene_labels)
  rownames(expression) <- gene_labels
  row_order <- if (nrow(expression) > 1) hclust(dist(expression))$order else 1
  heat <- as.data.frame(as.table(expression))
  names(heat) <- c("gene", "sample", "z_score")
  heat$gene <- factor(heat$gene, levels = rev(gene_labels[row_order]))
  heat$sample <- factor(heat$sample, levels = design$sample)
  heatmap <- ggplot(heat, aes(sample, gene, fill = z_score)) +
    geom_tile() +
    scale_fill_gradient2(low = "#2864a0", mid = "white", high = "#b12d4b", midpoint = 0) +
    labs(title = "A  |  Differential expression", subtitle = "Top 20 genes by FDR; samples grouped by treatment",
         x = NULL, y = NULL, fill = "Row z-score") +
    theme_minimal(base_size = 10) +
    theme(panel.grid = element_blank(), plot.title = element_text(face = "bold"),
          axis.text.x = element_text(angle = 45, hjust = 1))
} else {
  heatmap <- empty_plot("A  |  Differential expression", "No variable significant genes")
}

top <- head(go[!is.na(go$padj) & go$padj < 0.05 & go$overlap > 0, , drop = FALSE], 20)
if (nrow(top)) {
  top$label <- factor(paste0(top$term, " (", top$GO_ID, ")"),
                      levels = rev(paste0(top$term, " (", top$GO_ID, ")")))
  dotplot <- ggplot(top, aes(term_size, label, size = overlap,
                             colour = -log10(pmax(padj, .Machine$double.xmin)))) +
    geom_point() + scale_colour_gradient(low = "#4086aa", high = "#b12d4b") +
    labs(title = "B  |  GO biological process enrichment",
         subtitle = "Top 20 terms by FDR", x = "Gene set size (tested background)",
         y = NULL, size = "DE genes", colour = "−log10 FDR") +
    theme_minimal(base_size = 10) + theme(plot.title = element_text(face = "bold"))
} else {
  dotplot <- empty_plot("B  |  GO biological process enrichment", "No significant GO terms")
}

dir.create("plots", showWarnings = FALSE, recursive = TRUE)
png("plots/heatmap_go_set_size.png", width = 2700, height = 1500, res = 150)
grid.newpage()
pushViewport(viewport(layout = grid.layout(1, 2, widths = unit(c(0.42, 0.58), "npc"))))
print(heatmap, vp = viewport(layout.pos.row = 1, layout.pos.col = 1))
print(dotplot, vp = viewport(layout.pos.row = 1, layout.pos.col = 2))
dev.off()