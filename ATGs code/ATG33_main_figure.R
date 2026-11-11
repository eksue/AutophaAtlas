# =============================================================================
# ATG33 家族主图
# =============================================================================

rm(list = ls())
options(stringsAsFactors = FALSE)

suppressPackageStartupMessages({
  library(data.table)
  library(dplyr)
  library(stringr)
  library(ggplot2)
  library(scales)
  library(survival)
  library(survminer)
  library(grid)
  library(gridExtra)
  library(Cairo)
  library(ragg)
})

# -----------------------------------------------------------------------------
# 0. 路径、配色、主题和导出函数
# -----------------------------------------------------------------------------
project_dir_env <- Sys.getenv("ATG33_PROJECT_DIR", unset = "")
project_dir <- if (nzchar(project_dir_env)) {
  gsub("\\\\", "/", project_dir_env)
} else {
  normalizePath(".", winslash = "/", mustWork = TRUE)
}

module_626 <- file.path(project_dir, "output", "6.26_ATG_family_HCC_main_figure")
module_629_env <- Sys.getenv("ATG33_RISK_MODULE_DIR", unset = "")
module_629 <- if (nzchar(module_629_env)) {
  gsub("\\\\", "/", module_629_env)
} else {
  file.path(project_dir, "output", "ATG33_RidgeCox_risk_groups")
}
module_632 <- file.path(project_dir, "output", "ATG33_locked_risk_downstream")

plot_dir_env <- Sys.getenv("ATG33_PLOT_DIR", unset = "")
plot_dir <- if (nzchar(plot_dir_env)) {
  plot_dir_env
} else {
  file.path(project_dir, "output", "6.41_ATG33_main_figure_plotting_code", "plots")
}
dir.create(plot_dir, recursive = TRUE, showWarnings = FALSE)

font_family <- "Helvetica"
blue <- "#3F78A8"
red <- "#D7655B"
ink <- "#263238"
grey <- "#7B8794"

theme_paper <- function(base_size = 8) {
  theme_classic(base_size = base_size, base_family = font_family) +
    theme(
      axis.line = element_line(linewidth = 0.35, colour = "#20252B"),
      axis.ticks = element_line(linewidth = 0.35, colour = "#20252B"),
      axis.text = element_text(colour = "#20252B"),
      axis.title = element_text(colour = "#20252B"),
      strip.background = element_rect(fill = "#F2F3F4", colour = NA),
      strip.text = element_text(face = "bold", colour = "#30343B"),
      legend.title = element_text(face = "bold"),
      plot.title = element_text(
        size = base_size + 1.5, face = "bold", colour = "#20252B", hjust = 0
      ),
      plot.subtitle = element_text(size = base_size - 0.2, colour = "#555B64"),
      plot.caption = element_text(
        size = base_size - 1.0, colour = "#666C75", hjust = 0
      ),
      plot.margin = margin(5, 7, 5, 6)
    )
}

save_gg_panel <- function(plot, stem, width_mm, height_mm) {
  pdf_file <- file.path(plot_dir, paste0(stem, ".pdf"))
  tiff_file <- file.path(plot_dir, paste0(stem, ".tiff"))

  ggsave(
    pdf_file, plot = plot, width = width_mm, height = height_mm, units = "mm",
    device = grDevices::cairo_pdf, bg = "white"
  )

  
  temp_tiff <- tempfile(pattern = paste0(stem, "_"), fileext = ".tiff")
  ragg::agg_tiff(
    temp_tiff, width = width_mm, height = height_mm, units = "mm",
    res = 600, compression = "lzw", background = "white"
  )
  print(plot)
  dev.off()
  if (!file.copy(temp_tiff, tiff_file, overwrite = TRUE)) {
    stop("TIFF ：", tiff_file)
  }
  unlink(temp_tiff)
}

# 生存曲线包含主图和风险表，使用 grid 绘制，因此单独设置导出函数。
save_grid_panel <- function(draw_fun, stem, width_in, height_in) {
  pdf_file <- file.path(plot_dir, paste0(stem, ".pdf"))
  tiff_file <- file.path(plot_dir, paste0(stem, ".tiff"))

  Cairo::CairoPDF(pdf_file, width = width_in, height = height_in, family = font_family)
  draw_fun()
  dev.off()

  temp_tiff <- tempfile(pattern = paste0(stem, "_"), fileext = ".tiff")
  ragg::agg_tiff(
    temp_tiff, width = width_in, height = height_in, units = "in",
    res = 600, compression = "lzw", background = "white"
  )
  draw_fun()
  dev.off()
  if (!file.copy(temp_tiff, tiff_file, overwrite = TRUE)) {
    stop("TIFF 文件复制失败：", tiff_file)
  }
  unlink(temp_tiff)
}

wrap_label <- function(x, width = 37L) {
  vapply(x, function(z) paste(strwrap(z, width = width), collapse = "\n"), character(1))
}

# -----------------------------------------------------------------------------
# A. Protein-domain architecture across the ATG set
# -----------------------------------------------------------------------------
property_file <- file.path(
  module_626, "tables", "01_ATG33_gene_protein_molecular_features.csv"
)
domain_file <- file.path(
  module_626, "tables", "02c_ATG33_InterPro_domain_plot_source.csv"
)

if (!file.exists(property_file) || !file.exists(domain_file)) {
  stop("Panel A 输入文件缺失。")
}

properties <- fread(property_file, data.table = FALSE, encoding = "UTF-8")
domains <- fread(domain_file, data.table = FALSE, encoding = "UTF-8")

subgroup_order <- c(
  "ULK kinases", "ATG2", "ATG4 proteases", "ATG8-like", "ATG9",
  "ATG16L", "WIPI", "Sorting nexins", "Singleton in set"
)

gene_levels <- properties %>%
  arrange(InputOrder) %>%
  pull(Gene) %>%
  rev()

properties <- properties %>%
  mutate(
    Gene = factor(Gene, levels = gene_levels),
    Subgroup = factor(Subgroup, levels = subgroup_order)
  )
domains <- domains %>%
  mutate(
    Gene = factor(Gene, levels = gene_levels),
    Subgroup = factor(Subgroup, levels = subgroup_order)
  )

# 把 InterPro 自由文本名称归并为图例中可读的功能类别；不改变原始注释表。
domain_class <- function(x) {
  case_when(
    str_detect(x, regex("protein kinase|Atg1-like", ignore_case = TRUE)) ~ "Kinase / Atg1",
    str_detect(x, regex("peptidase|cysteine protease|autophagin", ignore_case = TRUE)) ~ "Cysteine protease",
    str_detect(x, regex("WD40|WD repeat|PROPPIN", ignore_case = TRUE)) ~ "WD40 / PROPPIN",
    str_detect(x, regex("ubiquitin-like|ATG8|GABARAP|LC3", ignore_case = TRUE)) ~ "ATG8-like",
    str_detect(x, regex("PX|phox", ignore_case = TRUE)) ~ "PX domain",
    str_detect(x, regex("BAR", ignore_case = TRUE)) ~ "BAR domain",
    str_detect(x, regex("coiled-coil|ATG16", ignore_case = TRUE)) ~ "Coiled-coil / ATG16",
    str_detect(x, regex("ATG2|autophagy-related", ignore_case = TRUE)) ~ "ATG family region",
    TRUE ~ "Other annotated region"
  )
}

domain_palette <- c(
  "Kinase / Atg1" = "#355C7D",
  "Cysteine protease" = "#C06C84",
  "WD40 / PROPPIN" = "#4C78A8",
  "ATG8-like" = "#2A9D8F",
  "PX domain" = "#8C6BB1",
  "BAR domain" = "#B279A2",
  "Coiled-coil / ATG16" = "#E76F51",
  "ATG family region" = "#E9A23B",
  "Other annotated region" = "#A5ADB5"
)

domains <- domains %>% mutate(DomainClass = domain_class(InterProName))
protein_lines <- properties %>%
  transmute(Gene, Subgroup, StartAA = 1, EndAA = ProteinLength_aa)

p_A <- ggplot() +
  geom_segment(
    data = protein_lines,
    aes(x = StartAA, xend = EndAA, y = Gene, yend = Gene),
    linewidth = 1.05, colour = "#D5D9DD", lineend = "round"
  ) +
  geom_segment(
    data = domains,
    aes(x = StartAA, xend = EndAA, y = Gene, yend = Gene, colour = DomainClass),
    linewidth = 4.0, lineend = "butt"
  ) +
  geom_point(
    data = properties %>% filter(TransmembraneCount > 0),
    aes(x = ProteinLength_aa + 55, y = Gene),
    shape = 23, size = 2.0, fill = "#263238", colour = "white", stroke = 0.25
  ) +
  facet_grid(
    Subgroup ~ ., scales = "free_y", space = "free_y", switch = "y", drop = TRUE
  ) +
  scale_colour_manual(values = domain_palette, drop = FALSE) +
  scale_x_continuous(
    expand = expansion(mult = c(0.005, 0.08)), breaks = seq(0, 2000, 500)
  ) +
  labs(
    title = "Protein-domain architecture across the ATG set",
    x = "Protein position (amino acids)", y = NULL,
    colour = "InterPro feature class"
  ) +
  theme_paper(7.1) +
  theme(
    strip.placement = "outside",
    strip.text.y.left = element_text(angle = 0, hjust = 1, size = 6.2),
    axis.text.y = element_text(face = "italic", size = 6.3),
    legend.position = "bottom",
    legend.box = "vertical",
    legend.key.width = grid::unit(5.2, "mm")
  ) +
  guides(colour = guide_legend(nrow = 2, byrow = TRUE, override.aes = list(linewidth = 4)))

save_gg_panel(p_A, "A_ATG33_domain_architecture", 183, 220)

# -----------------------------------------------------------------------------
# B. Functional composition of the ATG set
# -----------------------------------------------------------------------------
enrichment_file <- file.path(
  module_626, "tables", "13_enrichment_terms_for_main_figure.csv"
)
if (!file.exists(enrichment_file)) stop("Panel B 输入文件缺失：", enrichment_file)

enrichment <- fread(enrichment_file, data.table = FALSE, encoding = "UTF-8") %>%
  mutate(
    Database = factor(Database, levels = c("GO BP", "GO CC", "GO MF", "KEGG")),
    DescriptionWrapped = wrap_label(Description, 37),
    DescriptionWrapped = reorder(DescriptionWrapped, FoldEnrichment)
  )

p_B <- ggplot(enrichment, aes(x = FoldEnrichment, y = DescriptionWrapped)) +
  geom_segment(
    aes(x = 1, xend = FoldEnrichment, yend = DescriptionWrapped),
    linewidth = 0.45, colour = "#D8DBDE"
  ) +
  geom_point(
    aes(size = Count, fill = MinusLog10FDR),
    shape = 21, colour = "white", stroke = 0.3
  ) +
  facet_grid(Database ~ ., scales = "free_y", space = "free_y", switch = "y") +
  scale_x_log10(
    breaks = c(5, 10, 25, 50, 100, 250, 500), labels = label_number()
  ) +
  scale_size_continuous(range = c(2.3, 6.0), breaks = c(5, 10, 20, 30)) +
  scale_fill_gradientn(
    colours = c("#DDE8EF", "#6BA3B8", "#214E68"),
    name = expression(-log[10](FDR))
  ) +
  labs(
    title = "Functional composition of the ATG set",
    x = "Fold enrichment (log scale)", y = NULL, size = "Gene count"
  ) +
  theme_paper(7.0) +
  theme(
    strip.placement = "outside",
    strip.text.y.left = element_text(angle = 0, hjust = 1, size = 6.3),
    axis.text.y = element_text(size = 6.0),
    panel.grid.major.x = element_line(linewidth = 0.25, colour = "#ECEEEF"),
    legend.position = "bottom"
  ) +
  guides(
    size = guide_legend(order = 1),
    fill = guide_colourbar(
      order = 2, barwidth = grid::unit(30, "mm"), barheight = grid::unit(3, "mm")
    )
  )

save_gg_panel(p_B, "B_ATG33_GO_KEGG_functional_composition", 174, 165)

# -----------------------------------------------------------------------------
# C–E. Ridge-Cox 模型交叉验证、全部系数和全队列 OS
# -----------------------------------------------------------------------------
model_file <- file.path(module_629, "tables", "ATG33_RidgeCox_model.rds")
coef_file <- file.path(
  module_629, "tables", "02_LOCKED_RidgeCox_33gene_coefficients.csv"
)
logrank_file <- file.path(module_629, "tables", "06_logrank_results.csv")

required_risk_files <- c(model_file, coef_file, logrank_file)
if (any(!file.exists(required_risk_files))) {
  stop(
    "Panel C–E 输入文件缺失：",
    paste(required_risk_files[!file.exists(required_risk_files)], collapse = "; ")
  )
}

model <- readRDS(model_file)
coef_tab <- fread(coef_file, data.table = FALSE, encoding = "UTF-8")
logrank <- fread(logrank_file, data.table = FALSE, encoding = "UTF-8")

dat <- model$data %>%
  mutate(
    RiskGroup = factor(RiskGroup, levels = c("Low-risk", "High-risk")),
    Cohort = factor(Cohort, levels = c("Training", "Internal validation"))
  )


cv <- model$cvfit
cvdat <- data.frame(
  Lambda = cv$lambda,
  LogLambda = log(cv$lambda),
  MeanDeviance = cv$cvm,
  Lower = cv$cvm - cv$cvsd,
  Upper = cv$cvm + cv$cvsd
)

p_C <- ggplot(cvdat, aes(LogLambda, MeanDeviance)) +
  geom_ribbon(aes(ymin = Lower, ymax = Upper), fill = "#B8CAD8", alpha = 0.40) +
  geom_line(colour = blue, linewidth = 0.85) +
  geom_point(colour = blue, size = 1.3) +
  geom_vline(
    xintercept = log(cv$lambda.min), linetype = 3, colour = grey, linewidth = 0.7
  ) +
  geom_vline(
    xintercept = log(cv$lambda.1se), linetype = 2, colour = red, linewidth = 0.8
  ) +
  annotate(
    "text", x = log(cv$lambda.min), y = max(cvdat$Upper), label = "lambda.min",
    hjust = 1.08, vjust = 1.1, size = 2.9, colour = grey, family = font_family
  ) +
  annotate(
    "text", x = log(cv$lambda.1se), y = max(cvdat$Upper), label = "lambda.1se",
    hjust = -0.08, vjust = 1.1, size = 3.0, colour = red, family = font_family
  ) +
  labs(
    title = "Training-set cross-validation for the 33-gene Ridge-Cox model",
    x = "ln(lambda)",
    y = "Cross-validated partial-likelihood deviance"
  ) +
  theme_paper(9)

save_gg_panel(p_C, "C_RidgeCox_cross_validation", 160, 112)


coef_plot <- coef_tab %>%
  arrange(Coefficient) %>%
  mutate(Gene = factor(Gene, levels = Gene))

p_D <- ggplot(coef_plot, aes(Coefficient, Gene, colour = Direction)) +
  geom_vline(xintercept = 0, linetype = 2, colour = "#9AA3AA", linewidth = 0.6) +
  geom_errorbar(
    aes(xmin = BootstrapLower95, xmax = BootstrapUpper95),
    orientation = "y", width = 0, linewidth = 0.55, alpha = 0.75
  ) +
  geom_point(size = 2.3) +
  scale_colour_manual(values = c("Higher risk" = red, "Lower risk" = blue)) +
  labs(
    title = "All 33 ATG genes retained in the Ridge-Cox model",
    x = "Ridge-Cox coefficient", y = NULL, colour = NULL
  ) +
  theme_paper(8.5) +
  theme(axis.text.y = element_text(face = "italic"), legend.position = "top")

save_gg_panel(p_D, "D_RidgeCox_all33_coefficients", 158, 188)


make_full_cohort_km <- function(df) {
  fit <- survfit(Surv(OS_years, OS) ~ RiskGroup, data = df)
  lr <- logrank %>% filter(Cohort == "Full cohort") %>% pull(PValue)
  counts <- df %>% count(RiskGroup)
  labels <- paste0(counts$RiskGroup, " (n=", counts$n, ")")
  p_text <- if (lr < 0.001) {
    paste0("Log-rank P = ", format(lr, scientific = TRUE, digits = 2))
  } else {
    paste0("Log-rank P = ", sprintf("%.4f", lr))
  }

  g <- ggsurvplot(
    fit,
    data = df,
    conf.int = TRUE,
    conf.int.alpha = 0.12,
    censor = TRUE,
    censor.shape = 124,
    censor.size = 2.0,
    risk.table = TRUE,
    risk.table.height = 0.24,
    risk.table.y.text = FALSE,
    risk.table.y.text.col = TRUE,
    break.time.by = 2,
    xlim = c(0, 12),
    xlab = "Overall survival (years)",
    ylab = "Overall survival probability",
    legend.title = NULL,
    legend.labs = labels,
    palette = c(blue, red),
    pval = p_text,
    pval.coord = c(0.35, 0.16),
    ggtheme = theme_paper(9),
    tables.theme = theme_cleantable(base_size = 8, base_family = font_family)
  )

  g$plot <- g$plot +
    labs(title = "Overall survival in the full cohort") +
    guides(colour = guide_legend(title = NULL), fill = guide_legend(title = NULL)) +
    theme(legend.position = c(0.79, 0.84), legend.background = element_blank())

  g$table <- g$table +
    labs(title = "Number at risk") +
    theme(plot.title = element_text(face = "bold", size = 8.5, hjust = 0))

  g
}

km_full <- make_full_cohort_km(dat)
draw_E <- function() {
  grid.newpage()
  grid.draw(
    arrangeGrob(km_full$plot, km_full$table, ncol = 1, heights = c(3.4, 1.15))
  )
}
save_grid_panel(draw_E, "E_full_cohort_OS_KM", 5.7, 5.2)

# -----------------------------------------------------------------------------
# F. Predicted drug-response differences between risk groups
# -----------------------------------------------------------------------------
drug_file <- file.path(
  module_632, "tables", "15_all198_predicted_drug_response_High_vs_Low.csv"
)
if (!file.exists(drug_file)) stop("Panel F 输入文件缺失：", drug_file)

drug <- fread(drug_file, data.table = FALSE, encoding = "UTF-8")
drug_top <- drug %>%
  arrange(desc(abs(CliffDelta))) %>%
  slice_head(n = 20) %>%
  mutate(
    Drug = sub("_[0-9]+$", "", DrugKey),
    Drug = factor(Drug, levels = Drug[order(CliffDelta)]),
    Direction = ifelse(
      CliffDelta > 0,
      "Higher predicted score in high-risk",
      "Lower predicted score in high-risk"
    ),
    # Star 已在原始差异分析中根据 198 种药物的 BH-FDR 生成。
    Label = ifelse(nzchar(Star), Star, "ns")
  )

p_F <- ggplot(drug_top, aes(CliffDelta, Drug)) +
  geom_vline(xintercept = 0, linewidth = 0.45, colour = "#98A0A8") +
  geom_segment(
    aes(x = 0, xend = CliffDelta, yend = Drug, colour = Direction), linewidth = 0.8
  ) +
  geom_point(aes(colour = Direction), size = 3.0) +
  geom_text(
    aes(label = Label, hjust = ifelse(CliffDelta >= 0, -0.35, 1.35)),
    size = 2.4, family = font_family, colour = ink
  ) +
  scale_colour_manual(values = c(
    "Higher predicted score in high-risk" = red,
    "Lower predicted score in high-risk" = blue
  )) +
  scale_x_continuous(
    limits = c(-0.64, 0.62),
    breaks = c(-0.6, -0.4, -0.2, 0, 0.2, 0.4, 0.6),
    labels = label_number(accuracy = 0.1)
  ) +
  labs(
    title = "Predicted drug-response differences between risk groups",
    x = "Cliff's delta (High-risk - Low-risk)", y = NULL, colour = NULL,
    caption = paste0(
      "BH correction across all 198 drugs. Values are existing oncoPredict linear ",
      "predictions, not observed IC50 or clinical response."
    )
  ) +
  theme_paper(7.2) +
  theme(legend.position = "top", axis.text.y = element_text(size = 6.7))

save_gg_panel(p_F, "F_predicted_drug_response_effects", 183, 150)


