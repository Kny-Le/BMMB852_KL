RSCRIPT ?= Rscript

.NOTPARALLEL:
.PHONY: all clean

all: results/differential_expression.csv results/normalized_counts.csv \
     results/deseq2_session_info.txt plots/pca.png plots/volcano.png \
     results/go_bp_enrichment.csv results/go_bp_universe.csv \
	results/enrichment_session_info.txt plots/go_bp_enrichment.png \
	plots/heatmap_go_set_size.png

results/differential_expression.csv: src/differential_expression.R countmatrix.csv design.csv
	$(RSCRIPT) src/differential_expression.R

results/normalized_counts.csv results/deseq2_session_info.txt plots/pca.png plots/volcano.png: results/differential_expression.csv
	@test -f $@ || $(RSCRIPT) src/differential_expression.R

results/go_bp_enrichment.csv: src/enrichment.R results/differential_expression.csv
	$(RSCRIPT) src/enrichment.R

results/go_bp_universe.csv results/enrichment_session_info.txt plots/go_bp_enrichment.png: results/go_bp_enrichment.csv
	@test -f $@ || $(RSCRIPT) src/enrichment.R

plots/heatmap_go_set_size.png: src/combined_plot.R results/differential_expression.csv results/normalized_counts.csv results/go_bp_enrichment.csv design.csv
	$(RSCRIPT) src/combined_plot.R

clean:
	rm -rf results plots