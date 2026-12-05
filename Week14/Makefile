RSCRIPT ?= Rscript
COUNTS := count-matrix.csv
DESIGN := design.csv
SCRIPT := src/plots.R
DE_SCRIPT := src/differential_expression.R
VOLCANO_SCRIPT := src/volcano.R

.PHONY: all plots differential-expression clean
all: plots differential-expression

plots: results/heatmap.png results/pca.png results/volcano.png

differential-expression: results/differential_expression.csv

results/heatmap.png: $(SCRIPT) $(COUNTS) $(DESIGN)
	$(RSCRIPT) $(SCRIPT) $(COUNTS) $(DESIGN) $@ heatmap

results/pca.png: $(SCRIPT) $(COUNTS) $(DESIGN)
	$(RSCRIPT) $(SCRIPT) $(COUNTS) $(DESIGN) $@ pca

results/differential_expression.csv: $(DE_SCRIPT) $(COUNTS) $(DESIGN)
	$(RSCRIPT) $(DE_SCRIPT) $(COUNTS) $(DESIGN) $@

results/volcano.png: $(VOLCANO_SCRIPT) results/differential_expression.csv
	$(RSCRIPT) $(VOLCANO_SCRIPT) results/differential_expression.csv $@

clean:
	rm -f results/heatmap.png results/pca.png results/volcano.png results/differential_expression.csv
