# =============================================================================
# TCGA pan-cancer matched tumor-normal autophagy analysis
#
# Three outputs are generated for every cancer with >=10 strictly matched
# primary-tumor (01) / solid-normal (11) patients:
#   1. Paired differential-expression heatmap for the predefined 82-gene set.
#   2. Paired GSVA heatmap for a fixed 25-pathway GO/KEGG autophagy panel.
#   3. Paired immune landscape (28 immune-cell signatures, 3 ESTIMATE scores,
#      and 14 immune checkpoints).
#
# Statistical contract:
#   - Patient is the unit of analysis throughout.
#   - Expression/pathway tests: limma with patient fixed effects.
#   - Immune tests: two-sided paired Wilcoxon signed-rank tests.
#   - BH correction is performed within each prespecified feature family.
#   - Immune display requires FDR < 0.05 and |paired rank-biserial r| >= 0.33.
#   - Significance stars for immune panels additionally require |r| >= 0.33.
#
# =============================================================================

suppressPackageStartupMessages({
  library(data.table)
  library(dplyr)
  library(tidyr)
  library(tibble)
  library(stringr)
  library(ggplot2)
  library(patchwork)
  library(limma)
  library(GSVA)
  library(ComplexHeatmap)
  library(circlize)
  library(AnnotationDbi)
  library(org.Hs.eg.db)
  library(estimate)
  library(svglite)
  library(ragg)
  library(grid)
})

# ----------------------------- 1. Configuration ----------------------------
# Run from the project root. Using a relative project path avoids Windows/R
# locale conversion failures caused by non-ASCII directory names.
project_dir <- "."
tcga_dir <- "D:/TCGA_20220305/TCGA/mRNA_exp_TPM_only_TCGA"
output_dir <- file.path(project_dir, "output")

gene_manifest_file <- file.path(
  project_dir, "01_custom_gene_set_manifest.csv"
)
pathway_manifest_file <- file.path(
  project_dir, "paired_selected_25_pathways.csv"
)
kegg_term2gene_file <- file.path(
  project_dir, "KEGG_TERM2GENE_snapshot.csv"
)
immune_marker_file <- file.path(project_dir, "data", "mmc3_28_immune_cell_markers.csv")

min_pairs <- 10L
gene_fdr_cutoff <- 0.05
gene_abs_log2fc_cutoff <- 0.50
pathway_fdr_cutoff <- 0.05
immune_fdr_cutoff <- 0.05
immune_effect_cutoff <- 0.33
z_clip <- 2.5
min_set_size <- 5L
max_set_size <- 500L

dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(file.path(output_dir, "audit"), recursive = TRUE, showWarnings = FALSE)

args <- commandArgs(trailingOnly = TRUE)
stop_on_error <- "--stop-on-error" %in% args
heatmaps_only <- "--heatmaps-only" %in% args
cancer_arg <- grep("^--cancers=", args, value = TRUE)
requested_cancers <- NULL
if (length(cancer_arg)) {
  requested_cancers <- strsplit(sub("^--cancers=", "", cancer_arg[[1]]), ",", fixed = TRUE)[[1]]
  requested_cancers <- toupper(trimws(requested_cancers))
}

required_files <- c(gene_manifest_file, pathway_manifest_file,
                    kegg_term2gene_file, immune_marker_file)
if (any(!file.exists(required_files))) {
  stop("Missing required input(s):\n", paste(required_files[!file.exists(required_files)], collapse = "\n"))
}

palette_tissue <- c("Normal" = "#3C8DBC", "Tumor" = "#E66B61")
palette_direction <- c("Normal-high" = "#3C78A8", "Tumor-high" = "#C95D58")
palette_phase <- c(
  "Initiation" = "#D76C63",
  "Nucleation/elongation/maturation" = "#D99B45",
  "Fusion" = "#4F9E91",
  "Degradation" = "#7B6BA8"
)

theme_publication <- function(base_size = 8.5) {
  theme_classic(base_size = base_size, base_family = "Arial") +
    theme(
      axis.line = element_line(linewidth = 0.35, colour = "#222222"),
      axis.ticks = element_line(linewidth = 0.35, colour = "#222222"),
      axis.text = element_text(colour = "#222222"),
      axis.title = element_text(face = "bold", colour = "#222222"),
      plot.title = element_text(face = "bold", size = base_size + 2, colour = "#222222"),
      plot.subtitle = element_text(size = base_size, colour = "#4F5D6B"),
      strip.text = element_text(face = "bold", colour = "#222222"),
      legend.title = element_text(face = "bold"),
      panel.grid = element_blank(),
      plot.margin = margin(5, 7, 5, 7)
    )
}

write_csv_safe <- function(x, path) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  data.table::fwrite(x, path, na = "", quote = TRUE)
}

clip_matrix <- function(x, limit = z_clip) pmax(pmin(x, limit), -limit)

row_zscore <- function(x) {
  z <- t(scale(t(x)))
  z[!is.finite(z)] <- 0
  clip_matrix(z)
}

star_from_fdr <- function(fdr, effect = NULL, cutoff = immune_effect_cutoff) {
  ok <- is.null(effect) || abs(effect) >= cutoff
  if (!ok || is.na(fdr) || fdr >= 0.05) return("")
  if (fdr < 0.001) return("***")
  if (fdr < 0.01) return("**")
  "*"
}

paired_rank_biserial <- function(tumor, normal) {
  d <- tumor - normal
  d <- d[is.finite(d) & d != 0]
  if (!length(d)) return(0)
  ranks <- rank(abs(d), ties.method = "average")
  (sum(ranks[d > 0]) - sum(ranks[d < 0])) / sum(ranks)
}

save_grid_figure <- function(draw_fun, stem, width_in, height_in) {
  dir.create(dirname(stem), recursive = TRUE, showWarnings = FALSE)
  grDevices::cairo_pdf(paste0(stem, ".pdf"), width = width_in, height = height_in,
                       family = "Arial", onefile = TRUE)
  draw_fun()
  grDevices::dev.off()
  svglite::svglite(paste0(stem, ".svg"), width = width_in, height = height_in,
                   system_fonts = list(Arial = "Arial"))
  draw_fun()
  grDevices::dev.off()
  grDevices::tiff(paste0(stem, ".tiff"), width = width_in, height = height_in,
                  units = "in", res = 600, compression = "lzw", type = "cairo")
  draw_fun()
  grDevices::dev.off()
}

save_gg_figure <- function(plot, stem, width_in, height_in) {
  dir.create(dirname(stem), recursive = TRUE, showWarnings = FALSE)
  ggsave(paste0(stem, ".pdf"), plot, width = width_in, height = height_in,
         device = cairo_pdf, family = "Arial", limitsize = FALSE)
  ggsave(paste0(stem, ".svg"), plot, width = width_in, height = height_in,
         device = svglite::svglite, limitsize = FALSE)
  grDevices::tiff(paste0(stem, ".tiff"), width = width_in, height = height_in,
                  units = "in", res = 600, compression = "lzw", type = "cairo")
  print(plot)
  grDevices::dev.off()
}

# ----------------------------- 2. Fixed study panels ------------------------
gene_manifest <- read.csv(gene_manifest_file, stringsAsFactors = FALSE, check.names = FALSE) %>%
  filter(Set == "All 82 genes") %>%
  distinct(Gene, .keep_all = TRUE) %>%
  transmute(
    Gene = trimws(Gene),
    Phase = recode(
      Phase,
      "Nucleation-Elongation-Maturation" = "Nucleation/elongation/maturation"
    )
  )
if (nrow(gene_manifest) != 82L) stop("The predefined core-autophagy set does not contain 82 unique genes.")

pathway_manifest <- read.csv(pathway_manifest_file, stringsAsFactors = FALSE, check.names = FALSE) %>%
  distinct(ID, .keep_all = TRUE) %>%
  transmute(ID, Source, Description)
if (nrow(pathway_manifest) != 25L || any(table(pathway_manifest$Source) != c(GO = 18L, KEGG = 7L))) {
  stop("The fixed pathway panel must contain 18 GO and 7 KEGG pathways.")
}

# Build GO gene sets from the current local annotation package.
go_ids <- pathway_manifest$ID[pathway_manifest$Source == "GO"]
go_map <- suppressMessages(AnnotationDbi::select(
  org.Hs.eg.db,
  keys = go_ids,
  keytype = "GOALL",
  columns = c("SYMBOL", "ONTOLOGYALL")
)) %>%
  filter(ONTOLOGYALL == "BP", !is.na(SYMBOL), nzchar(SYMBOL)) %>%
  distinct(GOALL, SYMBOL)
go_sets <- split(go_map$SYMBOL, go_map$GOALL)

# Build KEGG gene sets from the study's frozen TERM2GENE snapshot.
kegg_ids <- pathway_manifest$ID[pathway_manifest$Source == "KEGG"]
kegg_t2g <- read.csv(kegg_term2gene_file, stringsAsFactors = FALSE) %>%
  filter(PathwayID %in% kegg_ids) %>%
  mutate(EntrezID = as.character(EntrezID))
kegg_symbol_map <- suppressMessages(AnnotationDbi::select(
  org.Hs.eg.db,
  keys = unique(kegg_t2g$EntrezID),
  keytype = "ENTREZID",
  columns = "SYMBOL"
)) %>%
  transmute(EntrezID = as.character(ENTREZID), SYMBOL) %>%
  filter(!is.na(SYMBOL), nzchar(SYMBOL)) %>%
  distinct()
kegg_map <- inner_join(kegg_t2g, kegg_symbol_map, by = "EntrezID") %>%
  distinct(PathwayID, SYMBOL)
kegg_sets <- split(kegg_map$SYMBOL, kegg_map$PathwayID)
fixed_pathway_sets <- c(go_sets, kegg_sets)
fixed_pathway_sets <- fixed_pathway_sets[pathway_manifest$ID]
if (any(vapply(fixed_pathway_sets, is.null, logical(1)))) stop("One or more fixed pathways lack gene mappings.")

marker_df <- read.csv(immune_marker_file, stringsAsFactors = FALSE, check.names = FALSE)
names(marker_df) <- sub("^\\xEF\\xBB\\xBF", "", names(marker_df))
if (length(names(marker_df)) && grepl("Metagene$", names(marker_df)[1])) names(marker_df)[1] <- "Metagene"
if (!all(c("Metagene", "Cell type") %in% names(marker_df))) {
  stop("The immune marker file is missing Metagene or Cell type columns.")
}
immune_sets <- split(marker_df$Metagene, marker_df$`Cell type`)
immune_sets <- lapply(immune_sets, function(x) unique(trimws(x[nzchar(trimws(x))])))
if (length(immune_sets) != 28L) stop("The immune marker file must define 28 cell types.")

checkpoint_map <- c(
  "PD-L1 (CD274)" = "CD274", "PD-1 (PDCD1)" = "PDCD1", "CTLA-4 (CTLA4)" = "CTLA4",
  "LAG-3 (LAG3)" = "LAG3", "TIGIT" = "TIGIT", "TIM-3 (HAVCR2)" = "HAVCR2",
  "IDO1" = "IDO1", "SIGLEC15" = "SIGLEC15", "B7-H3 (CD276)" = "CD276",
  "B7-H4 (VTCN1)" = "VTCN1", "4-1BB (TNFRSF9)" = "TNFRSF9", "ICOS" = "ICOS",
  "PD-L2 (PDCD1LG2)" = "PDCD1LG2", "VISTA (VSIR)" = "VSIR"
)

# Prespecified genes must not disappear merely because they are lowly expressed
# in a particular tissue. The TPM prevalence filter is therefore applied only
# to background genes; all genes needed by the three predefined panels are
# retained whenever they exist in the source matrix.
forced_feature_genes <- unique(c(
  gene_manifest$Gene,
  unname(checkpoint_map),
  unlist(immune_sets, use.names = FALSE),
  unlist(fixed_pathway_sets, use.names = FALSE)
))

# ----------------------------- 3. Sample audit ------------------------------
expression_files <- list.files(
  tcga_dir,
  pattern = "^TCGA-[A-Z0-9]+\\.gene_expression_TPM\\.tsv$",
  full.names = TRUE
)
if (!length(expression_files)) stop("No TCGA TPM matrices were found in: ", tcga_dir)

audit_one_file <- function(path) {
  cancer <- sub("^TCGA-([A-Z0-9]+)\\.gene_expression_TPM\\.tsv$", "\\1", basename(path))
  header <- names(data.table::fread(path, nrows = 0L, check.names = FALSE, showProgress = FALSE))
  samples <- setdiff(header, "ID")
  samples <- gsub("\\.", "-", samples)
  sample_type <- substr(samples, 14L, 15L)
  patient <- substr(samples, 1L, 12L)
  tumor_patients <- unique(patient[sample_type == "01"])
  normal_patients <- unique(patient[sample_type == "11"])
  tibble(
    Cancer = cancer,
    Total_samples = length(samples),
    Primary_tumor_samples = sum(sample_type == "01"),
    Solid_normal_samples = sum(sample_type == "11"),
    Matched_patients = length(intersect(tumor_patients, normal_patients)),
    Eligible = Matched_patients >= min_pairs,
    Expression_file = normalizePath(path, winslash = "/", mustWork = TRUE)
  )
}

sample_audit <- bind_rows(lapply(expression_files, audit_one_file)) %>% arrange(Cancer)
write_csv_safe(sample_audit, file.path(output_dir, "audit", "01_TCGA_matched_pair_availability.csv"))

eligible_cancers <- sample_audit$Cancer[sample_audit$Eligible]
if (!is.null(requested_cancers)) {
  unknown <- setdiff(requested_cancers, sample_audit$Cancer)
  if (length(unknown)) stop("Unknown cancer code(s): ", paste(unknown, collapse = ", "))
  ineligible_requested <- requested_cancers[!requested_cancers %in% eligible_cancers]
  if (length(ineligible_requested)) {
    warning("Requested cancer(s) skipped because matched pairs < ", min_pairs, ": ",
            paste(ineligible_requested, collapse = ", "))
  }
  eligible_cancers <- intersect(requested_cancers, eligible_cancers)
}
if (!length(eligible_cancers)) stop("No requested cancer meets the >=10-pair criterion.")

message("Eligible cancers: ", paste(eligible_cancers, collapse = ", "))

# ----------------------------- 4. Core functions ----------------------------
prepare_paired_expression <- function(path, cancer) {
  dt <- data.table::fread(path, data.table = FALSE, check.names = FALSE, showProgress = FALSE)
  if (!"ID" %in% names(dt)) stop("Expression matrix lacks an ID column.")
  original_names <- names(dt)
  names(dt) <- gsub("\\.", "-", names(dt))
  samples <- setdiff(names(dt), "ID")
  meta <- tibble(
    Sample = samples,
    Patient = substr(samples, 1L, 12L),
    SampleType = substr(samples, 14L, 15L)
  ) %>%
    filter(SampleType %in% c("01", "11")) %>%
    mutate(Group = ifelse(SampleType == "01", "Tumor", "Normal")) %>%
    arrange(Patient, factor(Group, levels = c("Normal", "Tumor")), Sample) %>%
    distinct(Patient, Group, .keep_all = TRUE)

  paired_patients <- meta %>% count(Patient) %>% filter(n == 2L) %>% pull(Patient) %>% sort()
  meta <- meta %>%
    filter(Patient %in% paired_patients) %>%
    mutate(
      Group = factor(Group, levels = c("Normal", "Tumor")),
      Patient = factor(Patient, levels = paired_patients)
    ) %>%
    arrange(Patient, Group)
  if (length(paired_patients) < min_pairs) stop("Fewer than 10 matched patients after duplicate resolution.")

  numeric_matrix <- as.matrix(dt[, meta$Sample, drop = FALSE])
  storage.mode(numeric_matrix) <- "double"
  gene_id <- trimws(as.character(dt$ID))
  valid <- !is.na(gene_id) & nzchar(gene_id)
  numeric_matrix <- numeric_matrix[valid, , drop = FALSE]
  gene_id <- gene_id[valid]
  counts <- table(gene_id)
  tpm <- rowsum(numeric_matrix, group = gene_id, reorder = FALSE)
  tpm <- tpm / as.numeric(counts[rownames(tpm)])
  tpm <- tpm[, meta$Sample, drop = FALSE]
  min_expressed <- max(4L, ceiling(0.10 * ncol(tpm)))
  keep <- rowSums(tpm >= 1, na.rm = TRUE) >= min_expressed |
    rownames(tpm) %in% forced_feature_genes
  expr_log <- log2(tpm[keep, , drop = FALSE] + 1)
  if (any(!is.finite(expr_log))) stop("Non-finite expression values remain after preprocessing.")

  sample_manifest <- meta %>%
    mutate(Cancer = cancer, Pair_order = as.integer(Patient)) %>%
    dplyr::select(Cancer, Patient, Group, Sample, SampleType, Pair_order)
  list(expr = expr_log, meta = meta, manifest = sample_manifest)
}

paired_limma <- function(matrix, meta) {
  design <- model.matrix(~ Patient + Group, data = meta)
  fit <- limma::lmFit(matrix[, meta$Sample, drop = FALSE], design)
  fit <- limma::eBayes(fit, trend = TRUE, robust = TRUE)
  limma::topTable(fit, coef = "GroupTumor", number = Inf, sort.by = "none", adjust.method = "BH") %>%
    rownames_to_column("Feature")
}

make_expression_heatmap <- function(cancer, expr, meta, cancer_dir) {
  present <- intersect(gene_manifest$Gene, rownames(expr))
  if (length(present) < 75L) warning(cancer, ": only ", length(present), "/82 genes are present after expression filtering.")
  stats <- paired_limma(expr[present, , drop = FALSE], meta) %>%
    transmute(
      Gene = Feature,
      Paired_log2FC = logFC,
      P_value = P.Value,
      FDR = p.adjust(P.Value, method = "BH")
    ) %>%
    left_join(gene_manifest, by = "Gene") %>%
    mutate(
      Direction = ifelse(Paired_log2FC >= 0, "Tumor-high", "Normal-high"),
      Robust = FDR < gene_fdr_cutoff & abs(Paired_log2FC) >= gene_abs_log2fc_cutoff
    ) %>%
    arrange(factor(Phase, levels = names(palette_phase)), FDR, desc(abs(Paired_log2FC)))

  table_dir <- file.path(cancer_dir, "tables")
  plot_dir <- file.path(cancer_dir, "plots")
  write_csv_safe(stats, file.path(table_dir, "01_82gene_paired_differential_expression.csv"))
  robust <- stats %>% filter(Robust)
  write_csv_safe(robust, file.path(table_dir, "02_robust_82gene_paired_DE.csv"))
  if (nrow(robust) < 3L) return(list(status = "skipped_fewer_than_3_robust_genes", n = nrow(robust)))

  row_order <- robust$Gene
  normal_samples <- meta$Sample[meta$Group == "Normal"]
  tumor_samples <- meta$Sample[meta$Group == "Tumor"]
  z <- row_zscore(expr[row_order, c(normal_samples, tumor_samples), drop = FALSE])
  normal_z <- z[, normal_samples, drop = FALSE]
  tumor_z <- z[, tumor_samples, drop = FALSE]
  # The two matrices contain the same patients in the same patient order.
  # Assign an identical physical width so each paired Normal/Tumor column has
  # the same width; row labels and FDR annotations must not resize either side.
  paired_panel_width_mm <- min(90, max(68, ncol(normal_z) * 1.3))
  paired_panel_width <- unit(paired_panel_width_mm, "mm")
  row_phase <- factor(robust$Phase, levels = names(palette_phase))
  names(row_phase) <- row_order
  row_direction <- robust$Direction
  names(row_direction) <- row_order
  neglog_fdr <- -log10(pmax(robust$FDR, .Machine$double.xmin))
  names(neglog_fdr) <- row_order

  write_csv_safe(data.frame(Gene = row_order, z, check.names = FALSE),
                 file.path(table_dir, "03_expression_heatmap_Z_scores.csv"))

  top_anno_normal <- HeatmapAnnotation(
    Tissue = rep("Normal", ncol(normal_z)),
    col = list(Tissue = palette_tissue), show_annotation_name = FALSE,
    show_legend = FALSE, simple_anno_size = unit(3, "mm")
  )
  top_anno_tumor <- HeatmapAnnotation(
    Tissue = rep("Tumor", ncol(tumor_z)),
    col = list(Tissue = palette_tissue), show_annotation_name = FALSE,
    show_legend = FALSE, simple_anno_size = unit(3, "mm")
  )
  left_anno <- rowAnnotation(
    Direction = row_direction[row_order],
    col = list(Direction = palette_direction),
    show_annotation_name = FALSE,
    width = unit(3, "mm")
  )
  right_anno <- rowAnnotation(
    Gene = anno_text(row_order, just = "left", gp = gpar(fontsize = 7.5)),
    `-log10 FDR` = anno_barplot(
      neglog_fdr[row_order], baseline = 0, gp = gpar(fill = "#4C78A8", col = NA),
      border = FALSE, axis_param = list(gp = gpar(fontsize = 7))
    ),
    annotation_width = unit.c(unit(24, "mm"), unit(22, "mm")),
    annotation_name_gp = gpar(fontsize = 8, fontface = "bold")
  )
  col_fun <- circlize::colorRamp2(c(-z_clip, 0, z_clip), c("#2C6AA0", "#F7F7F7", "#C94C4C"))
  ht <- left_anno +
    Heatmap(
      normal_z, name = "Z-score", col = col_fun,
      top_annotation = top_anno_normal,
      column_title = sprintf("Normal (n = %d)", ncol(normal_z)),
      row_split = row_phase[row_order], cluster_rows = FALSE, cluster_columns = FALSE,
      show_row_names = FALSE, show_column_names = FALSE,
      column_gap = unit(0.5, "mm"), row_gap = unit(1.2, "mm"),
      width = paired_panel_width,
      use_raster = ncol(normal_z) > 80,
      heatmap_legend_param = list(title = "Z-score", direction = "horizontal",
                                  at = c(-z_clip, 0, z_clip),
                                  legend_width = unit(28, "mm"))
    ) +
    Heatmap(
      tumor_z, name = "Tumor Z-score", col = col_fun,
      top_annotation = top_anno_tumor,
      column_title = sprintf("Tumor (n = %d)", ncol(tumor_z)),
      cluster_rows = FALSE, cluster_columns = FALSE,
      show_row_names = FALSE,
      show_column_names = FALSE, use_raster = ncol(tumor_z) > 80,
      width = paired_panel_width,
      show_heatmap_legend = FALSE
    ) + right_anno

  height <- max(6.3, min(13, 1.8 + 0.17 * nrow(robust)))
  stem <- file.path(plot_dir, sprintf("01_%s_82gene_paired_expression_heatmap", cancer))
  save_grid_figure(
    function() draw(
      ht,
      column_title = sprintf("%s: paired differential expression of core autophagy genes", cancer),
      column_title_gp = gpar(fontsize = 13, fontface = "bold"),
      heatmap_legend_side = "bottom", annotation_legend_side = "bottom",
      merge_legends = TRUE
    ), stem, width_in = (2 * paired_panel_width_mm + 76) / 25.4, height_in = height
  )
  list(status = "plotted", n = nrow(robust))
}

make_pathway_heatmap <- function(cancer, expr, meta, cancer_dir) {
  coverage <- bind_rows(lapply(names(fixed_pathway_sets), function(id) {
    requested <- unique(fixed_pathway_sets[[id]])
    retained <- intersect(requested, rownames(expr))
    tibble(ID = id, Requested_genes = length(requested), Retained_genes = length(retained),
           Coverage = length(retained) / length(requested))
  })) %>% left_join(pathway_manifest, by = "ID")
  table_dir <- file.path(cancer_dir, "tables")
  plot_dir <- file.path(cancer_dir, "plots")
  write_csv_safe(coverage, file.path(table_dir, "04_fixed_pathway_gene_coverage.csv"))

  eligible <- coverage$ID[coverage$Retained_genes >= min_set_size & coverage$Retained_genes <= max_set_size]
  sets <- lapply(fixed_pathway_sets[eligible], intersect, y = rownames(expr))
  if (length(sets) < 20L) return(list(status = "skipped_insufficient_pathway_coverage", n = length(sets)))

  param <- GSVA::gsvaParam(
    exprData = expr,
    geneSets = sets,
    minSize = min_set_size,
    maxSize = max_set_size,
    kcdf = "Gaussian",
    tau = 1,
    maxDiff = TRUE,
    absRanking = FALSE,
    sparse = FALSE
  )
  scores <- GSVA::gsva(param, verbose = FALSE)
  stats <- paired_limma(scores, meta) %>%
    transmute(
      ID = Feature,
      Paired_mean_difference = logFC,
      P_value = P.Value,
      FDR = p.adjust(P.Value, method = "BH")
    ) %>%
    left_join(pathway_manifest, by = "ID") %>%
    mutate(
      Direction = ifelse(Paired_mean_difference >= 0, "Tumor-high", "Normal-high"),
      Significant = FDR < pathway_fdr_cutoff
    ) %>%
    arrange(factor(Source, levels = c("GO", "KEGG")), FDR, Description)
  write_csv_safe(stats, file.path(table_dir, "05_fixed_25_pathway_paired_GSVA_statistics.csv"))
  selected <- stats %>% filter(Significant)
  write_csv_safe(selected, file.path(table_dir, "06_FDR_significant_pathways.csv"))
  if (nrow(selected) < 3L) return(list(status = "skipped_fewer_than_3_significant_pathways", n = nrow(selected)))

  row_order <- selected$ID
  normal_samples <- meta$Sample[meta$Group == "Normal"]
  tumor_samples <- meta$Sample[meta$Group == "Tumor"]
  z <- row_zscore(scores[row_order, c(normal_samples, tumor_samples), drop = FALSE])
  normal_z <- z[, normal_samples, drop = FALSE]
  tumor_z <- z[, tumor_samples, drop = FALSE]
  # Enforce symmetric paired panels. Equal sample counts alone do not guarantee
  # equal rendered widths in a HeatmapList when right-side annotations exist.
  paired_panel_width_mm <- min(90, max(68, ncol(normal_z) * 1.3))
  paired_panel_width <- unit(paired_panel_width_mm, "mm")
  row_source <- factor(selected$Source, levels = c("GO", "KEGG")); names(row_source) <- row_order
  neglog_fdr <- -log10(pmax(selected$FDR, .Machine$double.xmin)); names(neglog_fdr) <- row_order
  row_labels <- stringr::str_wrap(selected$Description, width = 48); names(row_labels) <- row_order
  write_csv_safe(data.frame(PathwayID = row_order, z, check.names = FALSE),
                 file.path(table_dir, "07_pathway_heatmap_Z_scores.csv"))

  top_normal <- HeatmapAnnotation(
    Tissue = rep("Normal", ncol(normal_z)), col = list(Tissue = palette_tissue),
    show_annotation_name = FALSE, show_legend = FALSE, simple_anno_size = unit(3, "mm")
  )
  top_tumor <- HeatmapAnnotation(
    Tissue = rep("Tumor", ncol(tumor_z)), col = list(Tissue = palette_tissue),
    show_annotation_name = FALSE, show_legend = FALSE, simple_anno_size = unit(3, "mm")
  )
  right_anno <- rowAnnotation(
    Pathway = anno_text(row_labels[row_order], just = "left", gp = gpar(fontsize = 7.1)),
    FDR = anno_text(format(selected$FDR, scientific = TRUE, digits = 2),
                    gp = gpar(fontsize = 7), just = "right"),
    `-log10 FDR` = anno_barplot(
      neglog_fdr[row_order], baseline = 0, gp = gpar(fill = "#4C78A8", col = NA),
      border = FALSE, axis_param = list(gp = gpar(fontsize = 7))
    ),
    annotation_width = unit.c(unit(73, "mm"), unit(15, "mm"), unit(20, "mm")),
    annotation_name_gp = gpar(fontsize = 8, fontface = "bold")
  )
  col_fun <- circlize::colorRamp2(c(-2, 0, 2), c("#2C6AA0", "#F7F7F7", "#C94C4C"))
  ht <- Heatmap(
    normal_z, name = "Z-score", col = col_fun,
    top_annotation = top_normal,
    column_title = sprintf("Normal (n = %d)", ncol(normal_z)),
    row_split = row_source[row_order], cluster_rows = FALSE, cluster_columns = FALSE,
    show_row_names = FALSE, show_column_names = FALSE, row_gap = unit(1.5, "mm"),
    width = paired_panel_width,
    use_raster = ncol(normal_z) > 80,
    heatmap_legend_param = list(title = "Z-score", direction = "horizontal",
                                legend_width = unit(28, "mm"))
  ) + Heatmap(
    tumor_z, name = "Tumor Z-score", col = col_fun,
    top_annotation = top_tumor,
    column_title = sprintf("Tumor (n = %d)", ncol(tumor_z)),
    cluster_rows = FALSE, cluster_columns = FALSE,
    show_row_names = FALSE, show_column_names = FALSE,
    show_heatmap_legend = FALSE, use_raster = ncol(tumor_z) > 80,
    width = paired_panel_width
  ) + right_anno

  height <- max(6.2, min(10.5, 2.0 + 0.27 * nrow(selected)))
  stem <- file.path(plot_dir, sprintf("02_%s_paired_autophagy_pathway_GSVA_heatmap", cancer))
  save_grid_figure(
    function() draw(
      ht,
      column_title = sprintf("%s: paired autophagy-related pathway activity", cancer),
      column_title_gp = gpar(fontsize = 13, fontface = "bold"),
      heatmap_legend_side = "bottom", annotation_legend_side = "bottom"
    ), stem, width_in = (2 * paired_panel_width_mm + 136) / 25.4, height_in = height
  )
  list(status = "plotted", n = nrow(selected))
}

run_ssgsea <- function(expr, gene_sets) {
  retained <- lapply(gene_sets, intersect, y = rownames(expr))
  retained <- retained[vapply(retained, length, integer(1)) >= 3L]
  param <- GSVA::ssgseaParam(
    exprData = expr, geneSets = retained,
    minSize = 3L, maxSize = 500L, alpha = 0.25,
    normalize = TRUE, checkNA = "auto", use = "everything"
  )
  GSVA::gsva(param, verbose = FALSE)
}

run_estimate <- function(expr, cancer) {
  tmp_dir <- tempfile(pattern = paste0("estimate_", cancer, "_"))
  dir.create(tmp_dir, recursive = TRUE)
  on.exit(unlink(tmp_dir, recursive = TRUE, force = TRUE), add = TRUE)
  input <- file.path(tmp_dir, "expression.gct")
  output <- file.path(tmp_dir, "scores.gct")
  estimate::outputGCT(as.data.frame(expr), input)
  invisible(capture.output(estimate::estimateScore(input, output, platform = "illumina")))
  score_df <- read.delim(output, skip = 2, row.names = 1, check.names = FALSE)
  score <- as.matrix(score_df[, setdiff(names(score_df), "Description"), drop = FALSE])
  storage.mode(score) <- "double"
  colnames(score) <- gsub("\\.", "-", colnames(score))
  score <- score[c("ImmuneScore", "StromalScore", "ESTIMATEScore"), , drop = FALSE]
  rownames(score) <- c("ImmuneScore", "StromalScore", "MicroenvironmentScore")
  score
}

make_immune_plot <- function(cancer, expr, meta, cancer_dir) {
  table_dir <- file.path(cancer_dir, "tables")
  plot_dir <- file.path(cancer_dir, "plots")
  scores_cell <- run_ssgsea(expr, immune_sets)
  missing_checkpoints <- setdiff(unname(checkpoint_map), rownames(expr))
  if (length(missing_checkpoints)) stop("Missing immune checkpoint genes: ", paste(missing_checkpoints, collapse = ", "))
  scores_checkpoint <- expr[unname(checkpoint_map), meta$Sample, drop = FALSE]
  rownames(scores_checkpoint) <- names(checkpoint_map)
  scores_estimate <- run_estimate(expr[, meta$Sample, drop = FALSE], cancer)
  scores_estimate <- scores_estimate[, meta$Sample, drop = FALSE]
  scores <- rbind(
    scores_cell[, meta$Sample, drop = FALSE],
    scores_estimate,
    scores_checkpoint
  )
  feature_class <- c(
    setNames(rep("Immune cell", nrow(scores_cell)), rownames(scores_cell)),
    setNames(rep("Microenvironment", nrow(scores_estimate)), rownames(scores_estimate)),
    setNames(rep("Immune checkpoint", nrow(scores_checkpoint)), rownames(scores_checkpoint))
  )
  z <- row_zscore(scores)
  normal_by_patient <- setNames(meta$Sample[meta$Group == "Normal"], as.character(meta$Patient[meta$Group == "Normal"]))
  tumor_by_patient <- setNames(meta$Sample[meta$Group == "Tumor"], as.character(meta$Patient[meta$Group == "Tumor"]))
  patients <- levels(meta$Patient)

  stats <- bind_rows(lapply(rownames(scores), function(feature) {
    normal <- as.numeric(z[feature, normal_by_patient[patients]])
    tumor <- as.numeric(z[feature, tumor_by_patient[patients]])
    test <- suppressWarnings(wilcox.test(tumor, normal, paired = TRUE, exact = FALSE, correct = FALSE))
    tibble(
      Feature = feature,
      Feature_class = unname(feature_class[feature]),
      Paired_N = length(patients),
      Median_Normal_Z = median(normal),
      Median_Tumor_Z = median(tumor),
      Median_paired_difference_Z = median(tumor - normal),
      Paired_rank_biserial_r = paired_rank_biserial(tumor, normal),
      P_value = test$p.value
    )
  })) %>%
    mutate(
      FDR = p.adjust(P_value, method = "BH"),
      Direction = ifelse(Paired_rank_biserial_r >= 0, "Tumor-high", "Normal-high"),
      Separable = FDR < immune_fdr_cutoff & abs(Paired_rank_biserial_r) >= immune_effect_cutoff,
      Significance = mapply(star_from_fdr, FDR, Paired_rank_biserial_r)
    ) %>%
    arrange(factor(Feature_class, levels = c("Immune cell", "Microenvironment", "Immune checkpoint")),
            FDR, desc(abs(Paired_rank_biserial_r)))

  write_csv_safe(data.frame(Feature = rownames(scores), scores, check.names = FALSE),
                 file.path(table_dir, "08_immune_feature_raw_scores.csv"))
  write_csv_safe(data.frame(Feature = rownames(z), z, check.names = FALSE),
                 file.path(table_dir, "09_immune_feature_Z_scores.csv"))
  write_csv_safe(stats, file.path(table_dir, "10_paired_immune_statistics.csv"))
  selected <- stats %>% filter(Separable)
  write_csv_safe(selected, file.path(table_dir, "11_FDR_and_effect_significant_immune_features.csv"))
  if (nrow(selected) < 2L) return(list(status = "skipped_fewer_than_2_separable_immune_features", n = nrow(selected)))

  long <- as.data.frame(z[selected$Feature, meta$Sample, drop = FALSE], check.names = FALSE) %>%
    rownames_to_column("Feature") %>%
    pivot_longer(-Feature, names_to = "Sample", values_to = "Z_score") %>%
    left_join(meta %>% transmute(Sample, Group = as.character(Group)), by = "Sample") %>%
    left_join(selected %>% dplyr::select(Feature, Feature_class, FDR, Paired_rank_biserial_r, Significance),
              by = "Feature")
  write_csv_safe(long, file.path(table_dir, "12_immune_plot_source_data.csv"))

  make_class_panel <- function(class_name) {
    s <- selected %>% filter(Feature_class == class_name)
    if (!nrow(s)) return(NULL)
    ord <- s$Feature
    d <- long %>% filter(Feature_class == class_name) %>%
      mutate(Feature = factor(Feature, levels = ord), Group = factor(Group, levels = c("Normal", "Tumor")))
    ann <- s %>% mutate(Feature = factor(Feature, levels = ord), y = 2.82)
    ggplot(d, aes(Feature, Z_score, fill = Group)) +
      geom_violin(aes(group = interaction(Feature, Group)), position = position_dodge(width = 0.82),
                  width = 0.78, scale = "width", trim = TRUE, linewidth = 0.35, alpha = 0.90) +
      geom_boxplot(aes(group = interaction(Feature, Group)), position = position_dodge(width = 0.82),
                   width = 0.17, outlier.shape = NA, linewidth = 0.38, fill = "white", alpha = 0.72) +
      geom_text(data = ann, aes(Feature, y, label = Significance), inherit.aes = FALSE,
                size = 3.1, fontface = "bold") +
      scale_fill_manual(values = palette_tissue, drop = FALSE) +
      coord_cartesian(ylim = c(-2.75, 3.05), clip = "off") +
      labs(title = class_name, x = NULL, y = if (class_name == "Immune cell") "Standardized feature score (Z-score)" else NULL) +
      theme_publication(8.2) +
      theme(
        axis.text.x = element_text(angle = 52, hjust = 1, vjust = 1, size = 7.2),
        plot.title = element_text(hjust = 0.5,
                                  colour = ifelse(class_name == "Immune cell", "#4C8D0C", "#147EA8"),
                                  face = "bold", size = 9,
                                  margin = margin(3, 3, 3, 3)),
        plot.title.position = "plot",
        plot.background = element_rect(fill = "white", colour = NA),
        panel.background = element_rect(fill = "white", colour = NA),
        legend.position = if (class_name == "Immune cell") "top" else "none",
        legend.direction = "horizontal",
        legend.title = element_text(size = 8, face = "bold"),
        legend.text = element_text(size = 7.5)
      )
  }

  class_order <- c("Immune cell", "Microenvironment", "Immune checkpoint")
  panels <- lapply(class_order, make_class_panel)
  keep <- !vapply(panels, is.null, logical(1))
  panels <- panels[keep]
  widths <- pmax(1.4, vapply(class_order[keep], function(cl) sum(selected$Feature_class == cl), numeric(1)))
  combined <- wrap_plots(panels, nrow = 1, widths = widths) +
    plot_annotation(
      title = sprintf("%s: paired tumor-normal immune landscape", cancer),
      subtitle = sprintf("%d matched patients; paired Wilcoxon tests; displayed: FDR < 0.05 and |rank-biserial r| >= 0.33",
                         length(patients)),
      caption = "* FDR < 0.05; ** FDR < 0.01; *** FDR < 0.001. Stars additionally require |r| >= 0.33.",
      theme = theme(
        plot.title = element_text(face = "bold", size = 13, family = "Arial"),
        plot.subtitle = element_text(size = 9, colour = "#4F5D6B", family = "Arial"),
        plot.caption = element_text(size = 7.5, hjust = 0, family = "Arial")
      )
    )
  width <- max(9.5, min(24, 2.6 + 0.72 * nrow(selected)))
  stem <- file.path(plot_dir, sprintf("03_%s_paired_immune_landscape_violin_boxplots", cancer))
  save_gg_figure(combined, stem, width_in = width, height_in = 7.2)
  list(status = "plotted", n = nrow(selected))
}

# ----------------------------- 5. Batch execution ---------------------------
run_one_cancer <- function(cancer) {
  message("\n==================== ", cancer, " ====================")
  cancer_dir <- file.path(output_dir, cancer)
  dir.create(file.path(cancer_dir, "tables"), recursive = TRUE, showWarnings = FALSE)
  dir.create(file.path(cancer_dir, "plots"), recursive = TRUE, showWarnings = FALSE)
  file <- sample_audit$Expression_file[match(cancer, sample_audit$Cancer)]
  prepared <- prepare_paired_expression(file, cancer)
  write_csv_safe(prepared$manifest, file.path(cancer_dir, "tables", "00_matched_sample_manifest.csv"))
  message("  Matched patients: ", nlevels(prepared$meta$Patient))

  message("  [1/3] Core-gene paired expression...")
  gene_result <- make_expression_heatmap(cancer, prepared$expr, prepared$meta, cancer_dir)
  message("        ", gene_result$status, " (n=", gene_result$n, ")")

  message("  [2/3] Fixed-panel paired GSVA...")
  pathway_result <- make_pathway_heatmap(cancer, prepared$expr, prepared$meta, cancer_dir)
  message("        ", pathway_result$status, " (n=", pathway_result$n, ")")

  message("  [3/3] Paired immune landscape...")
  if (heatmaps_only) {
    immune_table <- file.path(cancer_dir, "tables", "11_FDR_and_effect_significant_immune_features.csv")
    if (file.exists(immune_table)) {
      immune_result <- list(status = "plotted", n = nrow(data.table::fread(immune_table, showProgress = FALSE)))
      message("        unchanged (heatmaps-only mode)")
    } else {
      immune_result <- list(status = "not_run", n = NA_integer_)
      message("        missing existing immune output")
    }
  } else {
    immune_result <- make_immune_plot(cancer, prepared$expr, prepared$meta, cancer_dir)
  }
  message("        ", immune_result$status, " (n=", immune_result$n, ")")

  tibble(
    Cancer = cancer,
    Matched_patients = nlevels(prepared$meta$Patient),
    Gene_figure_status = gene_result$status,
    Robust_DE_genes = gene_result$n,
    Pathway_figure_status = pathway_result$status,
    Significant_pathways = pathway_result$n,
    Immune_figure_status = immune_result$status,
    Separable_immune_features = immune_result$n,
    Completed_at = format(Sys.time(), "%Y-%m-%d %H:%M:%S")
  )
}

results <- vector("list", length(eligible_cancers))
for (i in seq_along(eligible_cancers)) {
  cancer <- eligible_cancers[[i]]
  if (stop_on_error) {
    results[[i]] <- run_one_cancer(cancer)
  } else {
    results[[i]] <- tryCatch(
      run_one_cancer(cancer),
      error = function(e) {
      message("  ERROR: ", conditionMessage(e))
      tibble(
        Cancer = cancer,
        Matched_patients = sample_audit$Matched_patients[match(cancer, sample_audit$Cancer)],
        Gene_figure_status = paste0("error: ", conditionMessage(e)),
        Robust_DE_genes = NA_integer_,
        Pathway_figure_status = "not_run",
        Significant_pathways = NA_integer_,
        Immune_figure_status = "not_run",
        Separable_immune_features = NA_integer_,
        Completed_at = format(Sys.time(), "%Y-%m-%d %H:%M:%S")
      )
      }
    )
  }
  write_csv_safe(bind_rows(results[seq_len(i)]),
                 file.path(output_dir, "audit", "02_batch_analysis_status.csv"))
  invisible(gc())
}

batch_summary <- bind_rows(results)
write_csv_safe(batch_summary, file.path(output_dir, "audit", "02_batch_analysis_status.csv"))

session_info <- capture.output(sessionInfo())
writeLines(session_info, file.path(output_dir, "audit", "03_R_sessionInfo.txt"), useBytes = TRUE)

cat("\nPan-cancer matched-pair pipeline completed.\n")
cat("Output:", normalizePath(output_dir, winslash = "/", mustWork = TRUE), "\n")
print(batch_summary, n = Inf, width = Inf)

