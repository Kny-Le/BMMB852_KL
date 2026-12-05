# Assignment 14

## Generating the plots

Run `make` to create `results/heatmap.png`, `results/pca.png`, `results/volcano.png`, and `results/differential_expression.csv`. 

Run `make plots` to generate the plots (including the differential-expression results needed for the volcano plot), or `make differential-expression` to generate just the results table.

R is required. Plotting uses only standard R packages, but differential expression and the volcano plot require the Bioconductor package DESeq2. If needed, install BiocManager with `install.packages("BiocManager")` in R, then install DESeq2 with
`BiocManager::install("DESeq2")`.

Run `make clean` to remove the generated plots. The plots are rebuilt when the script or either input CSV changes.

The sample names, groups, and colors come from `design.csv`. Counts are normalized by each sample's total across the supplied count matrix and transformed as log2(CPM + 1); genes with fewer than 10 total counts are excluded. The heatmap shows row z-scores for up to 50 of the most variable genes, with the column color strip indicating sample group. PCA uses up to 500
of the most variable genes and reports the variance explained by each axis. These are exploratory visualizations, not a differential-expression test.

The heatmap color key shows each gene's expression relative to its own mean
across samples: blue is below the mean, white is near the mean, and red is
above it. Z-scores are measured in standard deviations, not raw counts.

The volcano plot shows log2 fold change against minus log10 adjusted p-value. Genes with `padj < 0.05` are colored by the direction of change, with no additional fold-change cutoff. Genes without a usable adjusted p-value or fold change are omitted.

## Plots

![Heatmap with color legend](<screenshots/Screenshot 2026-12-04 at 7.01.19 PM.png>)

![PCA plot](<screenshots/Screenshot 2026-12-04 at 6.43.08 PM.png>)

![Volcano plot](<screenshots/Screenshot 2026-12-04 at 6.50.32 PM.png>)

## analysis

This appears to be a successful experiment as I see that the different treatments pass the "straight line test" and cluster with each other. However, I would like to note that NT3 appears to be an outlier compared to NT1 and NT2. 

As for the volcano plot, we can see genes that are differentially expressed between the 2 treatment groups, such as hyl and thrS. Both of these genes are related to cellular functions of bacteria such as hyaluronidase to aid in virulence and threonyl-tRNA synthetase for tRNA activity respectively.

The data shown on the heatmap corresponds with the heatmap. However, there is surprisinly one outlier in the last row (SAUSA300_RS13085) where NaP2 is highly expressed, where as NaP1 and NaP3 are not highly expressed

