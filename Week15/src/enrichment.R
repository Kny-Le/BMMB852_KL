#!/usr/bin/env Rscript

suppressPackageStartupMessages({
  library(AnnotationDbi)
  library(org.Hs.eg.db)
  library(GO.db)
  library(ggplot2)
})

dir.create("results", showWarnings = FALSE, recursive = TRUE)
dir.create("plots", showWarnings = FALSE, recursive = TRUE)
de <- read.csv("results/differential_expression.csv", stringsAsFactors = FALSE)
de <- de[!is.na(de$padj), , drop = FALSE]
de$ensembl <- sub("\\.[0-9]+$", "", de$id)
stopifnot(!anyDuplicated(de$ensembl))
significant <- unique(de$ensembl[de$padj < 0.05])

# GOALL includes annotations propagated to ancestor terms. Use Ensembl genes
# directly, avoiding one-to-many Entrez mappings that can inflate gene counts.
annotations <- suppressMessages(AnnotationDbi::select(
  org.Hs.eg.db, keys = unique(de$ensembl), keytype = "ENSEMBL",
  columns = c("GOALL", "ONTOLOGYALL")))
annotations <- unique(annotations[!is.na(annotations$GOALL) &
                                    !is.na(annotations$ONTOLOGYALL) &
                                    annotations$ONTOLOGYALL == "BP",
                                  c("ENSEMBL", "GOALL")])
universe <- unique(annotations$ENSEMBL)
selected <- intersect(significant, universe)
if (!length(universe)) stop("No tested genes have GO biological process annotations")
terms <- split(annotations$ENSEMBL, annotations$GOALL)
terms <- lapply(terms, unique)
terms <- terms[lengths(terms) >= 10 & lengths(terms) <= 500]
if (!length(terms)) stop("No GO terms satisfy the term size limits")

overlap <- lapply(terms, intersect, y = selected)
k <- lengths(overlap)
term_size <- lengths(terms)
p <- if (length(selected)) {
  phyper(k - 1, term_size, length(universe) - term_size,
         length(selected), lower.tail = FALSE)
} else rep(1, length(terms))
labels <- AnnotationDbi::select(GO.db, keys = names(terms), keytype = "GOID", columns = "TERM")
out <- data.frame(GO_ID = names(terms),
                  term = labels$TERM[match(names(terms), labels$GOID)],
                  overlap = k, term_size = term_size,
                  selected_size = length(selected), universe_size = length(universe),
                  fold_enrichment = if (length(selected)) (k / length(selected)) /
                    (term_size / length(universe)) else NA_real_,
                  pvalue = p, padj = p.adjust(p, method = "BH"),
                  genes = vapply(overlap, paste, collapse = ";", FUN.VALUE = character(1)),
                  row.names = NULL)
out <- out[order(out$padj, out$pvalue, -out$overlap), ]
write.csv(out, "results/go_bp_enrichment.csv", row.names = FALSE, na = "")
write.csv(data.frame(ensembl = universe, selected = universe %in% selected),
          "results/go_bp_universe.csv", row.names = FALSE)

top <- head(out[out$padj < 0.05 & out$overlap > 0, ], 20)
if (nrow(top)) {
  top$label <- paste0(top$term, " (", top$GO_ID, ")")
  top$label <- factor(top$label, levels = rev(top$label))
  enrichment_plot <- ggplot(top, aes(x = fold_enrichment, y = label,
                                     size = overlap, colour = -log10(pmax(padj, .Machine$double.xmin)))) +
    geom_point() + scale_colour_gradient(low = "#4086aa", high = "#b12d4b") +
    labs(title = "GO biological process enrichment", subtitle = "BH-adjusted p < 0.05; top 20 terms",
         x = "Fold enrichment", y = NULL, size = "DE genes", colour = "−log10 FDR") +
    theme_minimal(base_size = 11)
} else {
  enrichment_plot <- ggplot() + annotate("text", x = 0, y = 0,
    label = "No GO biological process terms passed FDR < 0.05") +
    labs(title = "GO biological process enrichment") + theme_void(base_size = 12)
}
ggsave("plots/go_bp_enrichment.png", enrichment_plot, width = 12, height = 8, dpi = 150, limitsize = FALSE)
writeLines(capture.output(sessionInfo()), "results/enrichment_session_info.txt")
cat(sprintf("GO BP background: %d genes; selected: %d; tested terms: %d; FDR < 0.05: %d\n",
            length(universe), length(selected), nrow(out), sum(out$padj < 0.05)))