#!/usr/bin/env Rscript

suppressPackageStartupMessages({
  library(DESeq2)
  library(ggplot2)
})

dir.create("results", showWarnings = FALSE, recursive = TRUE)
dir.create("plots", showWarnings = FALSE, recursive = TRUE)

counts <- read.csv("countmatrix.csv", check.names = FALSE, stringsAsFactors = FALSE)
design <- read.csv("design.csv", stringsAsFactors = FALSE)
stopifnot(all(c("id", "name") %in% names(counts)),
          all(c("sample", "group", "celltype") %in% names(design)),
          !anyDuplicated(counts$id), !anyDuplicated(design$sample),
          setequal(names(counts)[-(1:2)], design$sample),
          setequal(unique(design$group), c("Ctrl", "Dex")))
design <- design[match(names(counts)[-(1:2)], design$sample), , drop = FALSE]
stopifnot(!anyNA(design), all(table(design$celltype, design$group) == 1))
rownames(design) <- design$sample
design$celltype <- factor(design$celltype)
design$group <- factor(design$group, levels = c("Ctrl", "Dex"))
count_matrix <- as.matrix(counts[, design$sample, drop = FALSE])
stopifnot(is.numeric(count_matrix), !anyNA(count_matrix),
          all(count_matrix >= 0), all(count_matrix == floor(count_matrix)))
rownames(count_matrix) <- counts$id

# Require at least 10 reads in at least four samples, the size of one group.
keep <- rowSums(count_matrix >= 10) >= 4
dds <- DESeqDataSetFromMatrix(count_matrix[keep, , drop = FALSE], design,
                              design = ~ celltype + group)
dds <- DESeq(dds, quiet = TRUE)
# Disable independent filtering so the FDR and ORA background use the same
# prefiltered genes with valid tests. Cook's-distance exclusions remain NA.
res <- results(dds, contrast = c("group", "Dex", "Ctrl"),
               alpha = 0.05, independentFiltering = FALSE)
out <- data.frame(id = rownames(res),
                  gene = counts$name[match(rownames(res), counts$id)],
                  as.data.frame(res), check.names = FALSE)
out <- out[order(out$padj, na.last = TRUE), ]
write.csv(out, "results/differential_expression.csv", row.names = FALSE, na = "")
write.csv(as.data.frame(counts(dds, normalized = TRUE)),
          "results/normalized_counts.csv", row.names = TRUE)

vsd <- varianceStabilizingTransformation(dds, blind = FALSE)
pca_data <- plotPCA(vsd, intgroup = "celltype", returnData = TRUE)
percent_var <- round(100 * attr(pca_data, "percentVar"))
pca_data$treatment <- design[pca_data$name, "group"]
pca <- ggplot(pca_data, aes(PC1, PC2)) +
  geom_path(aes(group = celltype), colour = "grey65", linewidth = 0.5) +
  geom_point(aes(colour = treatment, shape = celltype), size = 3) +
  labs(title = "Sample PCA", subtitle = "Lines connect matched donors",
       x = paste0("PC1: ", percent_var[1], "% variance"),
       y = paste0("PC2: ", percent_var[2], "% variance"),
       colour = "Treatment", shape = "Donor") +
  theme_minimal(base_size = 12)
ggsave("plots/pca.png", pca, width = 8, height = 6, dpi = 150)

out$significant <- !is.na(out$padj) & out$padj < 0.05
volcano_data <- subset(out, !is.na(padj) & !is.na(log2FoldChange))
volcano <- ggplot(volcano_data, aes(log2FoldChange, -log10(pmax(padj, .Machine$double.xmin)),
                                    colour = significant)) +
  geom_point(alpha = 0.6, size = 1.2) +
  geom_hline(yintercept = -log10(0.05), linetype = "dashed", colour = "grey45") +
  scale_colour_manual(values = c(`FALSE` = "grey65", `TRUE` = "#d1495b"),
                      labels = c(`FALSE` = "Not significant", `TRUE` = "FDR < 0.05")) +
  labs(title = "Differential expression: dexamethasone vs control",
       x = "log2 fold change (Dex / Ctrl)", y = "−log10 adjusted p-value", colour = NULL) +
  theme_minimal(base_size = 12)
ggsave("plots/volcano.png", volcano, width = 8, height = 6, dpi = 150)
writeLines(capture.output(sessionInfo()), "results/deseq2_session_info.txt")
cat(sprintf("Prefiltered genes: %d; valid adjusted p-values: %d; FDR < 0.05: %d\n",
            nrow(out), sum(!is.na(out$padj)), sum(out$significant)))