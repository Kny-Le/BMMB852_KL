# Assignment 15

## Set up

Download data, paste into terminal:

```bash
curl -sSL https://data.biostarhandbook.com/data/rnaseq.airway.2026.tar.gz | tar xzvf -
```

Ensure you have imported the countmatrix.csv and that the design.csv, fasta, fastq, and gtf files are in your directory.

paste contents of the src and makefile into your own crs and makefiles then run:

```bash
make
```

`make clean` removes the generated `results/` and `plots/` directories.

### Requirements: 
In R, you should have the following packages installed:

DESeq2, ggplot2, AnnotationDbi, org.Hs.eg.db and GO.db. 

Install
the Bioconductor packages with BiocManager, and ggplot2 from CRAN if necessary.
Package versions are recorded in the generated session information files.

## Results

Both up- and down-regulated
DE genes are included. The full term table includes zero-overlap terms; the
plot shows up to 20 significant terms, or an explanatory message if none pass.

The combined figure contains two separate panels: a heat map of up to 20 DE
genes ranked by adjusted p-value and a GO dot plot of up to 20 significant
terms. The heat map shows row z-scores of log2(normalized counts + 1), with
clustered gene rows, control samples together, and Dex samples together. Donors
appear in the same order within each group. In the dot plot, the x-axis
is the term size in the tested background, dot size is the number of DE genes,
and color is −log10 of the adjusted p-value. The panels display different
entities, so their rows are not aligned to each other.



![alt text](<screenshots/Screenshot 2026-12-11 at 10.17.50 AM.png>)

![alt text](<screenshots/Screenshot 2026-12-11 at 10.22.03 AM.png>)

![alt text](<screenshots/Screenshot 2026-12-11 at 10.23.18 AM.png>)

![alt text](<screenshots/Screenshot 2026-12-11 at 10.28.19 AM.png>)


Results include differential expression, normalized counts, the enrichment
table and its actual gene universe. Plots include sample PCA, a volcano plot,
and the enrichment dot plot. The analysis uses the supplied count matrix as
given, regardless of the separate chromosome 16 reference files.

1,423 genes were differentially expressed at FDR < 0.05.

852 GO terms were enriched at FDR < 0.05; related terms can overlap.

