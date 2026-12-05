#!/usr/bin/env Rscript

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 3) {
  stop("Usage: Rscript src/differential_expression.R COUNT_MATRIX DESIGN OUTPUT")
}
if (!requireNamespace("DESeq2", quietly = TRUE)) {
  stop("DESeq2 is required. Install it with BiocManager::install('DESeq2').")
}

counts <- read.csv(args[1], check.names = FALSE, stringsAsFactors = FALSE)
design <- read.csv(args[2], check.names = FALSE, stringsAsFactors = FALSE)
if (!all(c("id", "name") %in% names(counts)) ||
    !all(c("sample", "group") %in% names(design))) {
  stop("Count matrix must contain id and name; design must contain sample and group.")
}
if (anyNA(counts$id) || any(counts$id == "") || anyDuplicated(counts$id)) {
  stop("Gene IDs must be present and unique.")
}
if (anyNA(design$sample) || any(design$sample == "") ||
    anyDuplicated(design$sample) || anyNA(design$group) ||
    !setequal(unique(design$group), c("NT", "NaP")) ||
    !all(design$sample %in% names(counts))) {
  stop("Design must have unique samples in the count matrix and exactly the groups NT and NaP.")
}
if (any(table(design$group) < 2)) stop("Each group must have at least two replicates.")

# Match raw counts to the order of samples in the experimental design.
sample_counts <- counts[, design$sample, drop = FALSE]
if (!all(vapply(sample_counts, is.numeric, logical(1)))) {
  stop("Sample counts must be numeric integers.")
}
sample_counts <- as.matrix(sample_counts)
if (anyNA(sample_counts) || any(!is.finite(sample_counts)) ||
    any(sample_counts < 0) || any(sample_counts != floor(sample_counts)) ||
    any(sample_counts > .Machine$integer.max) || any(colSums(sample_counts) == 0)) {
  stop("Counts must be finite, non-negative integers, and sample totals must be nonzero.")
}

# Filter low-count genes before fitting the negative binomial model.
keep <- rowSums(sample_counts) >= 10
if (!any(keep)) stop("No genes have at least 10 total counts.")
sample_counts <- sample_counts[keep, , drop = FALSE]
storage.mode(sample_counts) <- "integer"
rownames(sample_counts) <- counts$id[keep]
col_data <- data.frame(group = factor(design$group, levels = c("NT", "NaP")),
                       row.names = design$sample)
dds <- DESeq2::DESeqDataSetFromMatrix(countData = sample_counts,
                                     colData = col_data, design = ~ group)
dds <- DESeq2::DESeq(dds)
res <- as.data.frame(DESeq2::results(dds, contrast = c("group", "NaP", "NT")))
res <- data.frame(id = rownames(res), name = counts$name[keep], res,
                  row.names = NULL, check.names = FALSE)
res <- res[order(res$padj, res$pvalue, na.last = TRUE), ]

dir.create(dirname(args[3]), recursive = TRUE, showWarnings = FALSE)
write.csv(res, args[3], row.names = FALSE, na = "NA")
cat("Wrote", nrow(res), "genes to", args[3], "\n")