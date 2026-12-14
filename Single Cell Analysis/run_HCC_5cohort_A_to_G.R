# 五队列 HCC 主图 A-G。运行整个脚本或 source(..., encoding = "UTF-8")。
# 默认读取当前目录的整合 RDS、逐细胞注释与 coregene.txt。
# 默认只输出五队列合并分析。
# 环境变量 SC_HCC5_STAGE 可填 A,B,C,D,E,F,G 中任意组合，SC_HCC5_SCOPE 默认 pooled，也可指定 cohorts/both。
# 环境变量 SC_HCC5_COHORT 可选指定单个队列。C、F 永远使用全部五个队列。
# D 用 GSVA combined z-score 展示合并图谱。F 使用已有的患者级 AUCell 接收端排序。
# SC_HCC5_STAGE="D_BG" 可单独生成五队列 AUCell 随机背景对照。

HCC_COHORTS <- c("GSE149614", "GSE156625", "GSE242889", "GSE282701", "GSE326201")
HCC_TYPES <- c("Hepatocyte", "Fibroblast", "Endothelial", "T/NK", "B", "Myeloid")
HCC_TISSUES <- c("Adjacent_non_tumor", "Tumor")
HCC_COLORS <- c(B = "#F8766D", Endothelial = "#B79F00", Fibroblast = "#00BA38",
                Hepatocyte = "#00BFC4", Myeloid = "#619CFF", `T/NK` = "#F564E3")
HCC_MARKERS <- list(
  Hepatocyte = c("ALB", "APOA1", "APOB", "TTR"),
  Fibroblast = c("COL1A1", "COL1A2", "DCN", "LUM"),
  Endothelial = c("PECAM1", "VWF", "KDR", "EMCN"),
  `T/NK` = c("CD3D", "CD3E", "NKG7", "GNLY"),
  B = c("MS4A1", "CD79A", "CD79B", "CD19"),
  Myeloid = c("LYZ", "CD68", "LST1", "TYROBP")
)
HCC_SEED <- 20261209L

write_hcc_table <- function(x, path) {
  utils::write.table(x, path, sep = "\t", row.names = FALSE, quote = FALSE, na = "",
                     fileEncoding = "UTF-8")
}

require_hcc_packages <- function(packages) {
  missing <- packages[!vapply(packages, requireNamespace, logical(1L), quietly = TRUE)]
  if (length(missing)) stop("缺少 R 包：", paste(missing, collapse = ", "), call. = FALSE)
}

read_hcc_core <- function(root) {
  supplied <- Sys.getenv("SC_HCC5_CORE_FILE", "")
  candidates <- if (nzchar(supplied)) supplied else
    file.path(root, c("coregene.txt", "coregene82.txt", "GSE149614/coregene.txt", "GSE149614/coregene82.txt"))
  path <- candidates[file.exists(candidates)][1L]
  if (is.na(path)) stop("找不到 coregene.txt。可用 SC_HCC5_CORE_FILE 指定 82 基因文件。")
  lines <- readLines(path, encoding = "UTF-8-BOM", warn = FALSE)
  genes <- trimws(unlist(strsplit(lines[!grepl("^\\s*#", lines)], "[[:space:],;]+")))
  genes <- unique(toupper(genes[nzchar(genes) & !tolower(genes) %in% c("gene", "genes", "symbol", "gene_symbol")]))
  if (length(genes) != 82L) stop("核心基因文件应包含 82 个不同的基因：", path)
  genes
}

save_hcc_panel <- function(p, stem, width, height, pdf_device = grDevices::cairo_pdf) {
  ggplot2::ggsave(paste0(stem, ".pdf"), p, width = width, height = height, bg = "white",
                  device = function(filename, ...) pdf_device(filename, ...))
  ggplot2::ggsave(paste0(stem, ".png"), p, width = width, height = height, bg = "white", dpi = 300)
  ggplot2::ggsave(paste0(stem, ".tiff"), p, width = width, height = height, bg = "white", dpi = 600,
                  compression = "lzw")
  if (requireNamespace("svglite", quietly = TRUE)) {
    ggplot2::ggsave(paste0(stem, ".svg"), p, width = width, height = height, bg = "white",
                    device = function(filename, ...) svglite::svglite(filename, ...))
  }
}

read_hcc_labels <- function(path, meta) {
  if (!file.exists(path)) stop("找不到五队列逐细胞注释表：", path)
  con <- if (endsWith(path, ".gz")) gzfile(path, "rt", encoding = "UTF-8") else
    file(path, "rt", encoding = "UTF-8")
  on.exit(close(con))
  labels <- utils::read.delim(con, colClasses = "character", check.names = FALSE)
  fields <- c("cell_id", "dataset", "patient_key", "gsm", "tissue", "cell_type")
  if (!all(fields %in% names(labels)) || anyDuplicated(labels$cell_id) ||
      !setequal(labels$cell_id, rownames(meta))) {
    stop("逐细胞注释的细胞 ID 与整合 RDS 不一致。请使用同一版整合对象的注释表。")
  }
  labels <- labels[match(rownames(meta), labels$cell_id), , drop = FALSE]
  for (field in c("dataset", "patient_key", "gsm", "tissue")) {
    if (!identical(labels[[field]], as.character(meta[[field]]))) {
      stop("逐细胞注释与整合 RDS 的字段不一致：", field)
    }
  }
  labels
}

plot_hcc_A <- function(atlas, md, out, scope) {
  xy <- Seurat::Embeddings(atlas, reduction = "umap.harmony")
  p <- Seurat::DimPlot(atlas, reduction = "umap.harmony", group.by = "hcc_cell_type",
                       cells = rownames(md), raster = TRUE, raster.dpi = c(1800, 1800),
                       pt.size = 0.6, shuffle = TRUE, seed = HCC_SEED) +
    ggplot2::scale_colour_manual(values = HCC_COLORS, breaks = names(HCC_COLORS)) +
    ggplot2::guides(colour = ggplot2::guide_legend(override.aes = list(size = 3))) +
    ggplot2::coord_equal(xlim = range(xy[, 1L]), ylim = range(xy[, 2L])) +
    ggplot2::labs(title = "Cell type", x = "umapharmony_1", y = "umapharmony_2", colour = NULL) +
    ggplot2::theme_classic(base_size = 10, base_family = "sans") +
    ggplot2::theme(plot.title = ggplot2::element_text(face = "bold", hjust = 0.5, size = 14))
  p <- Seurat::LabelClusters(p, id = "hcc_cell_type", position = "nearest", repel = TRUE,
                              size = 3.5, color = "black", seed = HCC_SEED,
                              segment.color = NA, max.overlaps = Inf)
  save_hcc_panel(p, file.path(out, "Figure_A_UMAP_Celltypes"), 7.2, 5.8)
  if (identical(scope, "Pooled")) {
    batch <- Seurat::DimPlot(atlas, reduction = "umap.harmony", group.by = "dataset",
                              cells = rownames(md), raster = TRUE, shuffle = TRUE, seed = HCC_SEED) +
      ggplot2::coord_equal() + ggplot2::labs(title = "Harmony UMAP by cohort",
                                              x = "umapharmony_1", y = "umapharmony_2", colour = NULL)
    save_hcc_panel(batch, file.path(out, "Figure_A_UMAP_Cohorts"), 7.2, 5.8)
  }
}

plot_hcc_B <- function(atlas, md, shared, out) {
  markers <- intersect(unlist(HCC_MARKERS, use.names = FALSE), shared)
  if (!length(markers)) stop("五队列共有基因中没有检测到预设 marker。")
  ids <- unique(as.character(atlas$hcc_scope_type[rownames(md)]))
  dot <- Seurat::DotPlot(atlas, assay = "RNA", features = markers, idents = ids,
                        group.by = "hcc_cell_type", scale = FALSE)
  tab <- dot$data
  # 颜色显示 log1p(各细胞类型内的平均归一化表达)，使用跨基因共用的绝对色阶。
  tab$average_expression <- log1p(tab$avg.exp)
  write_hcc_table(tab, file.path(out, "B_marker_dotplot_source.tsv"))
  p <- ggplot2::ggplot(tab, ggplot2::aes(features.plot, id)) +
    ggplot2::geom_point(ggplot2::aes(size = pct.exp, colour = average_expression)) +
    ggplot2::scale_size_area(max_size = 5, limits = c(0, 100), breaks = c(25, 50, 75)) +
    ggplot2::scale_colour_gradient(low = "#D9D8DE", high = "#5E3C99") +
    ggplot2::guides(
      size = ggplot2::guide_legend(order = 1, override.aes = list(colour = "black")),
      colour = ggplot2::guide_colourbar(order = 2)
    ) +
    ggplot2::labs(title = "Cell-type-specific marker expression", x = "Marker genes", y = "Cell type",
                  size = "Percent Expressed", colour = "Average Expression") +
    ggplot2::theme_classic(base_size = 10, base_family = "sans") +
    ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 55, hjust = 1, vjust = 1, size = 8))
  save_hcc_panel(p, file.path(out, "Figure_B_Celltype_Markers"), 10, 4.6)
}

fit_hcc_paired <- function(counts, x, core, cell_type) {
  n <- table(x$patient_key, factor(x$tissue, levels = HCC_TISSUES))
  paired <- rownames(n)[n[, "Adjacent_non_tumor"] >= 20L & n[, "Tumor"] >= 20L]
  audit <- data.frame(cell_type = rep(cell_type, nrow(n)), patient_key = as.character(rownames(n)),
                      dataset = x$dataset[match(rownames(n), x$patient_key)],
                      n_adjacent = as.integer(n[, "Adjacent_non_tumor"]),
                      n_tumor = as.integer(n[, "Tumor"]), included = rownames(n) %in% paired)
  if (length(paired) < 3L) return(list(audit = audit))
  x <- x[x$patient_key %in% paired, , drop = FALSE]
  sample <- expand.grid(patient_key = paired, condition = HCC_TISSUES, stringsAsFactors = FALSE)
  # 同一个人的所有肿瘤分区累加到同一个患者-组织 pseudobulk。
  ids <- match(paste(x$patient_key, x$tissue), paste(sample$patient_key, sample$condition))
  map <- Matrix::sparseMatrix(i = seq_len(nrow(x)), j = ids, x = 1,
                                dims = c(nrow(x), nrow(sample)))
  pb <- as.matrix(counts[, rownames(x), drop = FALSE] %*% map)
  if (any(!is.finite(pb) | pb < 0 | pb != floor(pb))) stop("图 C 需要原始非负整数计数。")
  sample$patient_key <- factor(sample$patient_key)
  sample$condition <- factor(sample$condition, levels = HCC_TISSUES)
  # 患者键在队列间唯一，患者固定效应已吸收队列层面的基线差异。
  design <- stats::model.matrix(~ patient_key + condition, sample)
  y <- edgeR::DGEList(pb)
  keep <- edgeR::filterByExpr(y, design)
  if (!any(keep)) return(list(audit = audit))
  y <- edgeR::calcNormFactors(y[keep, , keep.lib.sizes = FALSE])
  y <- edgeR::estimateDisp(y, design, robust = TRUE)
  fit <- edgeR::glmQLFit(y, design, robust = TRUE)
  tt <- edgeR::topTags(edgeR::glmQLFTest(fit, coef = "conditionTumor"), n = Inf)$table
  tt$gene <- toupper(rownames(tt))
  tt <- tt[tt$gene %in% core, , drop = FALSE]
  tt$cell_type <- rep(cell_type, nrow(tt))
  tt$n_pairs <- rep(length(paired), nrow(tt))
  tt$n_cohorts <- rep(length(unique(x$dataset)), nrow(tt))
  # 辅助检查各队列的患者内方向，统计推断来自上方的五队列配对模型。
  lcpm <- edgeR::cpm(y, log = TRUE, prior.count = 2)
  delta <- lcpm[, sample$condition == "Tumor", drop = FALSE] -
    lcpm[, sample$condition == "Adjacent_non_tumor", drop = FALSE]
  patient_cohort <- x$dataset[match(paired, x$patient_key)]
  delta <- delta[toupper(rownames(delta)) %in% core, , drop = FALSE]
  directions <- do.call(rbind, lapply(unique(patient_cohort), function(ds) {
    select <- patient_cohort == ds
    data.frame(gene = toupper(rownames(delta)), cell_type = rep(cell_type, nrow(delta)),
               dataset = rep(ds, nrow(delta)), n_pairs = rep(sum(select), nrow(delta)),
               mean_paired_logCPM_difference = rowMeans(delta[, select, drop = FALSE]))
  }))
  list(audit = audit, result = tt, directions = directions)
}

plot_hcc_C <- function(counts, md, core, out) {
  require_hcc_packages(c("edgeR", "statmod"))
  results <- lapply(HCC_TYPES, function(type) {
    fit_hcc_paired(counts, md[md$cell_type == type, , drop = FALSE], core, type)
  })
  write_hcc_table(do.call(rbind, lapply(results, "[[", "audit")), file.path(out, "C_pair_audit.tsv"))
  tab <- do.call(rbind, lapply(results, "[[", "result"))
  if (is.null(tab) || !nrow(tab)) stop("图 C 没有可检验的核心基因，请查看 C_pair_audit.tsv。")
  write_hcc_table(tab, file.path(out, "C_core82_paired_pseudobulk.tsv"))
  write_hcc_table(do.call(rbind, lapply(results, "[[", "directions")),
                   file.path(out, "C_core82_cohort_direction.tsv"))
  sig <- core[core %in% tab$gene[tab$FDR < 0.05]]
  shown <- if (length(sig)) sig else core[core %in% tab$gene]
  # 空格表示未检验。没有显著基因时保留已检验结果，方便看无显著差异的情况。
  grid <- expand.grid(gene = shown, cell_type = HCC_TYPES, stringsAsFactors = FALSE)
  x <- merge(grid, tab, by = c("gene", "cell_type"), all.x = TRUE)
  x$gene <- factor(x$gene, levels = shown)
  x$cell_type <- factor(x$cell_type, levels = HCC_TYPES)
  x$star <- ifelse(is.na(x$FDR), "", ifelse(x$FDR < .001, "***",
                   ifelse(x$FDR < .01, "**", ifelse(x$FDR < .05, "*", ""))))
  p <- ggplot2::ggplot(x, ggplot2::aes(gene, cell_type, fill = logFC)) +
    ggplot2::geom_tile(colour = "white") + ggplot2::geom_text(ggplot2::aes(label = star), size = 2.7) +
    ggplot2::scale_fill_gradient2(low = "#3B6FB6", high = "#D65F4A", limits = c(-3, 3),
                                  oob = scales::squish, na.value = "white", name = "log2 FC") +
    ggplot2::labs(x = "Core gene", y = NULL, title = "Paired pseudobulk across five HCC cohorts",
                  subtitle = if (length(sig)) "Tumor vs adjacent (* FDR < 0.05, ** < 0.01, *** < 0.001)"
                    else "No tested core gene reached FDR < 0.05 for tumor vs adjacent") +
    ggplot2::theme_classic(base_size = 10, base_family = "sans") +
    ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 90, hjust = 1, vjust = .5))
  save_hcc_panel(p, file.path(out, "Figure_C_Paired_Pseudobulk"), max(8, length(shown) * .21), 4.6)
}

score_hcc_D <- function(counts, core, cache, background_weights = NULL) {
  if (file.exists(cache)) {
    message("读取已有 AUCell 分数：", basename(cache))
    return(readRDS(cache))
  }
  if (!inherits(counts, "dgCMatrix")) counts <- methods::as(counts, "dgCMatrix")
  is_core <- toupper(rownames(counts)) %in% core
  if (sum(is_core) < 10L) stop("共有 RNA 基因中可用于 AUCell 的核心基因少于 10 个。")
  cutoff <- ceiling(0.05 * nrow(counts))
  if (cutoff < 2L) stop("共有 RNA 基因太少，无法计算前 5% 的恢复曲线。")
  max_auc <- sum(cutoff - seq_len(min(sum(is_core), cutoff - 1L)))
  # 直接在稀疏矩阵中对表达量为正的基因排名。零表达基因不进入恢复曲线。
  # AUCell 的归一化 AUC 等于排名低于 cutoff 的命中基因的 (cutoff - rank) 之和，
  # 再除以同一基因集在最优排名下的面积。每个细胞的同值用固定随机种子打破。
  set.seed(HCC_SEED)
  n <- ncol(counts)
  score <- setNames(numeric(n), colnames(counts))
  column_start <- counts@p
  expression <- counts@x
  gene_rows <- counts@i
  label <- if (is.null(background_weights)) "图 D" else "图 D 随机背景"
  gene_weight <- if (is.null(background_weights)) as.numeric(is_core) else background_weights
  message(label, " 稀疏 AUCell 评分：", n, " 个细胞，每组 ", sum(is_core), " 个基因。")
  for (i in seq_len(n)) {
    if (column_start[i] < column_start[i + 1L]) {
      idx <- seq.int(column_start[i] + 1L, column_start[i + 1L])
      values <- expression[idx]
      if (any(!is.finite(values) | values < 0)) stop("图 D 的原始计数有负值或非有限值。")
      positive <- values > 0
      weights <- gene_weight[gene_rows[idx[positive]] + 1L]
      hits <- weights > 0
      if (any(hits)) {
        ranks <- rank(-values[positive], ties.method = "random")
        score[i] <- sum(pmax(cutoff - ranks[hits], 0) * weights[hits]) / max_auc
      }
    }
    if (i %% 10000L == 0L || i == n) message(label, " 已评分：", i, "/", n)
  }
  if (any(!is.finite(score))) stop("有细胞未获得有效的 AUCell 分数。")
  saveRDS(score, cache)
  score
}

plot_hcc_D_background <- function(counts, md, core, observed, out, input_key) {
  if (!inherits(counts, "dgCMatrix")) counts <- methods::as(counts, "dgCMatrix")
  target <- which(toupper(rownames(counts)) %in% core)
  rates <- tabulate(counts@i[counts@x > 0] + 1L, nbins = nrow(counts)) / ncol(counts)
  pool <- setdiff(seq_len(nrow(counts)), target)
  if (length(pool) < length(target)) stop("可用于随机背景的非核心基因不足。")
  n_sets <- 200L
  n_candidates <- 25L
  set.seed(HCC_SEED)
  nearest <- lapply(target, function(i) {
    ordered <- order(abs(rates[pool] - rates[i]), stats::runif(length(pool)))
    pool[head(ordered, n_candidates + length(target) - 1L)]
  })
  sets <- replicate(n_sets, {
    selected <- integer(length(target))
    for (i in sample.int(length(target))) {
      candidates <- head(setdiff(nearest[[i]], selected), n_candidates)
      selected[i] <- candidates[sample.int(length(candidates), 1L)]
    }
    selected
  })
  # 同样的基因数和排名窗口下，AUCell 对基因命中是线性的。
  # 按入选频率加权一次，即可得到该细胞在所有随机基因集中的平均分。
  weights <- tabulate(as.vector(sets), nbins = nrow(counts)) / n_sets
  cache_key <- digest::digest(list(input_key, core, HCC_SEED, n_sets, n_candidates, "matched_detection_v1"))
  background <- score_hcc_D(counts, core, file.path(out, paste0("D_AUCell_background_", cache_key, ".rds")),
                            background_weights = weights)
  write_hcc_table(data.frame(core_gene = rownames(counts)[target],
                            core_detection = rates[target],
                            mean_matched_detection = rowMeans(matrix(rates[sets], nrow = length(target)))),
                  file.path(out, "D_AUCell_background_gene_matching.tsv"))

  by_tissue <- stats::aggregate(
    list(Core = unname(observed[rownames(md)]), Background = unname(background[rownames(md)])),
    md[c("dataset", "patient_key", "cell_type", "tissue")], stats::median)
  by_patient <- stats::aggregate(cbind(Core, Background) ~ dataset + patient_key + cell_type,
                                 by_tissue, stats::median)
  by_patient$difference <- by_patient$Core - by_patient$Background
  write_hcc_table(by_patient, file.path(out, "D_AUCell_background_patient_scores.tsv"))
  paired <- do.call(rbind, lapply(split(by_patient$difference, by_patient$cell_type, drop = TRUE), function(delta) {
    data.frame(n_patients = length(delta), median_difference = stats::median(delta),
               p_value = if (length(delta) < 2L) NA_real_ else if (all(delta == 0)) 1 else
                 stats::wilcox.test(delta, exact = FALSE)$p.value)
  }))
  paired$cell_type <- rownames(paired)
  paired$FDR <- stats::p.adjust(paired$p_value, method = "BH")
  write_hcc_table(paired, file.path(out, "D_AUCell_background_paired_tests.tsv"))

  long <- stats::reshape(by_patient, varying = c("Background", "Core"), v.names = "AUCell",
                         times = c("Matched background", "Core genes"), timevar = "Gene_set",
                         idvar = c("patient_key", "cell_type"), direction = "long")
  long$Gene_set <- factor(long$Gene_set, levels = c("Matched background", "Core genes"))
  by_type <- sort(tapply(by_patient$Core, by_patient$cell_type, stats::median), decreasing = TRUE)
  long$cell_type <- factor(long$cell_type, levels = names(by_type))
  p <- ggplot2::ggplot(long, ggplot2::aes(Gene_set, AUCell)) +
    ggplot2::geom_line(ggplot2::aes(group = patient_key), colour = "#617882", alpha = .32, linewidth = .28) +
    ggplot2::geom_boxplot(ggplot2::aes(fill = Gene_set), width = .27, alpha = .78,
                          outlier.shape = NA, linewidth = .36, colour = "#304652") +
    ggplot2::geom_point(ggplot2::aes(colour = Gene_set), size = 1.05, alpha = .48) +
    ggplot2::facet_wrap(~cell_type, ncol = 3L) +
    ggplot2::scale_fill_manual(values = c("#DAE3E8", "#80B9AF"), guide = "none") +
    ggplot2::scale_colour_manual(values = c("#526875", "#216960"), guide = "none") +
    ggplot2::labs(title = "Core autophagy signature versus matched background",
                  x = NULL, y = "Patient-level AUCell score",
                  caption = paste("Lines connect scores from the same patient.",
                                  "Background averages 200 same-size gene sets matched on detection rate.")) +
    ggplot2::theme_classic(base_size = 10) +
    ggplot2::theme(plot.title = ggplot2::element_text(face = "bold"),
                   plot.caption = ggplot2::element_text(hjust = 0, size = 8),
                   strip.background = ggplot2::element_blank(),
                   strip.text = ggplot2::element_text(face = "bold"),
                   panel.spacing = grid::unit(10, "pt"))
  save_hcc_panel(p, file.path(out, "Figure_D_AUCell_Matched_Background"), 8.1, 5.2,
                 pdf_device = grDevices::pdf)
}

write_hcc_D_patient_medians <- function(md, score, path) {
  value <- unname(score[rownames(md)])
  stopifnot(all(is.finite(value)))
  by_patient <- stats::aggregate(list(median_AUCell = value),
                                 md[c("dataset", "patient_key", "tissue", "cell_type")], stats::median)
  write_hcc_table(by_patient, path)
}

score_hcc_D_gsva_z <- function(expr) {
  if (nrow(expr) < 2L || ncol(expr) < 2L) stop("图 D 至少需要两个匹配基因和两个细胞。")
  n <- ncol(expr)
  means <- Matrix::rowMeans(expr)
  variance <- (Matrix::rowMeans(expr ^ 2) - means ^ 2) * n / (n - 1)
  keep <- is.finite(variance) & variance > 0
  if (sum(keep) < 2L) stop("图 D 中有表达变化的匹配核心基因不足两个。")
  # 等价于按基因对全部细胞执行 scale() 后求列和，再除以 sqrt(基因数)。
  # 稀疏线性组合可避免构建完整的标准化矩阵。
  weights <- 1 / sqrt(variance[keep])
  values <- (as.numeric(Matrix::crossprod(expr[keep, , drop = FALSE], weights)) -
               sum(means[keep] * weights)) / sqrt(sum(keep))
  if (any(!is.finite(values))) stop("图 D 生成了非有限的 GSVA z-score。")
  list(score = setNames(values, colnames(expr)), genes = rownames(expr)[keep])
}

plot_hcc_D <- function(atlas, md, scoring, out) {
  require_hcc_packages("patchwork")
  score <- scoring$score[rownames(md)]
  value <- unname(score)
  stopifnot(all(is.finite(value)))
  threshold <- stats::median(value)
  high <- value > threshold
  colours <- c("Low autophagy score" = "#1798A0", "High autophagy score" = "#E87462")
  states <- setNames(rep(NA_character_, ncol(atlas)), colnames(atlas))
  states[rownames(md)] <- ifelse(high, "High autophagy score", "Low autophagy score")
  atlas$hcc_aucell_state <- factor(states, levels = names(colours))
  umap <- Seurat::DimPlot(atlas, reduction = "umap.harmony", group.by = "hcc_aucell_state",
                       cells = rownames(md), cols = colours,
                       raster = TRUE, pt.size = 0.6, shuffle = TRUE, seed = HCC_SEED) +
    ggplot2::coord_equal() +
    ggplot2::labs(title = "Autophagy score groups", x = "Harmony UMAP 1",
                  y = "Harmony UMAP 2", colour = NULL) +
    ggplot2::guides(colour = ggplot2::guide_legend(reverse = TRUE, nrow = 2,
                                                  override.aes = list(size = 3))) +
    ggplot2::theme_classic(base_size = 10) +
    ggplot2::theme(plot.title = ggplot2::element_text(face = "bold", size = 11),
                   legend.position = "bottom", legend.spacing.x = grid::unit(2, "pt"),
                   legend.key.width = grid::unit(11, "pt"),
                   legend.margin = ggplot2::margin(0, 0, 0, 0))

  tab <- data.frame(cell_type = as.character(md$cell_type), AUCell = value, high = high)
  scores <- split(tab$AUCell, tab$cell_type)
  ranking <- sort(vapply(scores, stats::median, numeric(1)), decreasing = TRUE)
  tab$cell_type <- factor(tab$cell_type, levels = rev(names(ranking)))
  fills <- setNames(unname(HCC_COLORS[names(ranking)]), names(ranking))
  distribution <- ggplot2::ggplot(tab, ggplot2::aes(AUCell, cell_type)) +
    ggplot2::geom_violin(ggplot2::aes(fill = cell_type), orientation = "y", scale = "width",
                         width = .78, alpha = .40, colour = "#41545C", linewidth = .3) +
    ggplot2::geom_boxplot(orientation = "y", width = .17, outlier.shape = NA,
                          fill = "white", colour = "#304652", linewidth = .35) +
    ggplot2::scale_fill_manual(values = fills, guide = "none") +
    ggplot2::labs(title = "Scores by cell type", x = "Single-cell GSVA z-score", y = NULL) +
    ggplot2::theme_classic(base_size = 10) +
    ggplot2::theme(plot.title = ggplot2::element_text(face = "bold", size = 11),
                   panel.grid.major.x = ggplot2::element_line(colour = "#E7EDF0", linewidth = .27),
                   axis.ticks.y = ggplot2::element_blank())

  by_type <- data.frame(cell_type = names(ranking),
                        n_cells = lengths(scores)[names(ranking)], median_GSVA_z = unname(ranking))
  high_count <- tapply(tab$high, tab$cell_type, sum)
  by_type$n_above_median <- unname(high_count[by_type$cell_type])
  by_type$fraction_above_median <- by_type$n_above_median / by_type$n_cells
  by_type$global_median_cutoff <- threshold
  write_hcc_table(by_type, file.path(out, "D_GSVA_zscore_all_cells_summary.tsv"))
  saveRDS(score, file.path(out, "D_GSVA_zscore_per_cell.rds"))
  figure <- patchwork::wrap_plots(umap, distribution, widths = c(1, 1.1)) +
    patchwork::plot_annotation(
      title = "Core autophagy signature across cell types",
      theme = ggplot2::theme(plot.title = ggplot2::element_text(face = "bold", size = 14),
                            plot.margin = ggplot2::margin(9, 11, 9, 9)))
  save_hcc_panel(figure, file.path(out, "Figure_D_GSVA_zscore_Overall"), 8.6, 4.65,
                 pdf_device = grDevices::pdf)
}

plot_hcc_D_receiver_scores <- function(path, md, out) {
  tab <- utils::read.delim(path, stringsAsFactors = FALSE, fileEncoding = "UTF-8")
  keys <- c("dataset", "patient_key", "tissue", "cell_type")
  row_key <- function(x) do.call(paste, c(unname(as.list(x[keys])), sep = "\t"))
  if (!all(c(keys, "median_AUCell") %in% names(tab)) || anyNA(tab[keys]) ||
      anyDuplicated(tab[keys]) || !is.numeric(tab$median_AUCell) ||
      !all(is.finite(tab$median_AUCell)) || !setequal(tab$cell_type, HCC_TYPES) ||
      !setequal(row_key(tab), row_key(unique(md[keys])))) {
    stop("图 D 的患者级评分表与当前图谱不匹配。请用同一份图谱运行 D,F 以更新评分表。")
  }
  # 先汇总同一患者的肿瘤和癌旁中位数，再在患者间比较各细胞类型。
  pooled <- stats::aggregate(median_AUCell ~ patient_key + cell_type, tab, stats::median)
  by_type <- split(pooled$median_AUCell, pooled$cell_type)
  medians <- sort(vapply(by_type, stats::median, numeric(1)), decreasing = TRUE)
  if (sum(medians == medians[1L]) != 1L) stop("最高 AUCell 中位数并列，无法唯一确定图 F 接收端。")
  types <- names(medians)
  receiver <- types[1L]
  ranking <- data.frame(rank = seq_along(types), cell_type = types,
                        n_patients = lengths(by_type)[types], median_AUCell = unname(medians),
                        selected_receiver = types == receiver)
  write_hcc_table(ranking, file.path(out, "D_AUCell_receiver_ranking.tsv"))

  wide <- stats::reshape(pooled, idvar = "patient_key", timevar = "cell_type", direction = "wide")
  comparisons <- do.call(rbind, lapply(utils::combn(types, 2L, simplify = FALSE), function(pair) {
    a <- wide[[paste0("median_AUCell.", pair[1L])]]
    b <- wide[[paste0("median_AUCell.", pair[2L])]]
    paired <- is.finite(a) & is.finite(b)
    delta <- a[paired] - b[paired]
    p <- if (length(delta) < 2L) NA_real_ else if (all(delta == 0)) 1 else
      stats::wilcox.test(delta, exact = FALSE)$p.value
    data.frame(cell_type_1 = pair[1L], cell_type_2 = pair[2L], n_pairs = length(delta),
               median_paired_difference = if (length(delta)) stats::median(delta) else NA_real_,
               p_value = p)
  }))
  comparisons$FDR <- stats::p.adjust(comparisons$p_value, method = "BH")
  write_hcc_table(comparisons, file.path(out, "D_AUCell_pairwise_Wilcoxon.tsv"))

  require_hcc_packages("patchwork")
  pooled$cell_type <- factor(pooled$cell_type, levels = rev(types))
  fills <- setNames(rep("#D8E4EB", length(types)), types)
  fills[receiver] <- "#79B8AE"
  violin <- ggplot2::ggplot(pooled, ggplot2::aes(y = cell_type, x = median_AUCell)) +
    ggplot2::geom_violin(ggplot2::aes(fill = cell_type), orientation = "y", trim = TRUE,
                         width = .82, colour = "#547180", linewidth = .32) +
    ggplot2::geom_boxplot(orientation = "y", width = .19, fill = "white", outlier.shape = NA,
                          colour = "#304652", linewidth = .35) +
    ggplot2::geom_point(position = ggplot2::position_jitter(width = 0, height = .10, seed = HCC_SEED),
                        colour = "#294553", alpha = .45, size = 1.30) +
    ggplot2::scale_fill_manual(values = fills, guide = "none") +
    ggplot2::labs(title = "Score by cell type", x = "Patient-level AUCell score", y = NULL) +
    ggplot2::theme_classic(base_size = 10) +
    ggplot2::theme(panel.grid.major.x = ggplot2::element_line(colour = "#E7EDF0", linewidth = .28),
                   axis.ticks.y = ggplot2::element_blank(),
                   plot.title = ggplot2::element_text(face = "bold", size = 11))

  fmt_p <- function(x) ifelse(is.na(x), "NA", trimws(formatC(x, format = "g", digits = 3)))
  comparisons$row <- rev(seq_len(nrow(comparisons)))
  comparisons$pair <- paste(comparisons$cell_type_1, "vs", comparisons$cell_type_2)
  comparisons$emphasis <- ifelse(!is.na(comparisons$FDR) & comparisons$FDR < .05, "bold", "plain")
  top <- nrow(comparisons) + 1L
  tests <- ggplot2::ggplot(comparisons, ggplot2::aes(y = row)) +
    ggplot2::geom_text(ggplot2::aes(label = pair), x = 0, hjust = 0, size = 2.7) +
    ggplot2::geom_text(ggplot2::aes(label = n_pairs), x = .63, hjust = 1, size = 2.7) +
    ggplot2::geom_text(ggplot2::aes(label = fmt_p(p_value)), x = .81, hjust = 1, size = 2.7) +
    ggplot2::geom_text(ggplot2::aes(label = fmt_p(FDR), fontface = emphasis),
                       x = 1.02, hjust = 1, size = 2.7) +
    ggplot2::annotate("text", x = c(0, .63, .81, 1.02), y = top + .25,
                      label = c("Cell types", "Pairs", "Raw P", "BH FDR"),
                      hjust = c(0, 1, 1, 1), fontface = "bold", size = 2.7) +
    ggplot2::annotate("segment", x = 0, xend = 1.02, y = top - .15, yend = top - .15,
                      colour = "#9AAEB6", linewidth = .32) +
    ggplot2::coord_cartesian(xlim = c(0, 1.02), ylim = c(.3, top + .7), expand = FALSE,
                             clip = "off") +
    ggplot2::labs(title = "Paired comparisons") +
    ggplot2::theme_void(base_size = 10) +
    ggplot2::theme(plot.title = ggplot2::element_text(face = "bold", size = 11),
                   plot.margin = ggplot2::margin(5.5, 9, 5.5, 12))
  figure <- patchwork::wrap_plots(violin, tests, widths = c(1.02, 1)) +
    patchwork::plot_annotation(
      title = "Core autophagy signature across five HCC cohorts",
      subtitle = paste("Highest patient-level median:", receiver),
      caption = paste("One dot per patient and cell type, summarizing tumor and adjacent tissue.",
                      "Two-sided paired Wilcoxon tests with BH correction across 15 comparisons.",
                      sep = "\n"),
      theme = ggplot2::theme(plot.title = ggplot2::element_text(face = "bold", size = 14),
                            plot.subtitle = ggplot2::element_text(size = 10, colour = "#315B59"),
                            plot.caption = ggplot2::element_text(hjust = 0, size = 8)))
  save_hcc_panel(figure, file.path(out, "Figure_D_AUCell_Patient_Violin_Boxplot"), 8.7, 5.2,
                 pdf_device = grDevices::pdf)
  message("图 F 接收端：", receiver, "（患者级 AUCell 中位数 ", signif(medians[1L], 5), "）")
  receiver
}

read_hcc_cellchat_db <- function() {
  db_file <- Sys.getenv("SC_CELLCHAT_DB_FILE", "")
  db_env <- new.env(parent = emptyenv())
  if (nzchar(db_file)) load(db_file, envir = db_env)
  else utils::data(list = "CellChatDB.human", package = "CellChat", envir = db_env)
  db <- get0("CellChatDB.human", envir = db_env, inherits = FALSE)
  if (is.null(db) && !nzchar(db_file)) {
    db <- get0("CellChatDB.human", envir = asNamespace("CellChat"), inherits = FALSE)
  }
  if (is.null(db) || !nrow(db$interaction)) stop("需要可用的 CellChatDB.human。")
  db
}

load_hcc_cellchat <- function(expr, md, out, dataset_key) {
  require_hcc_packages(c("CellChat", "future", "digest"))
  db <- read_hcc_cellchat_db()
  # 限制每位患者每种组织的各细胞类贡献相同上限，记录抽样前后数量。
  cap <- 100L
  key <- digest::digest(list(dataset_key, rownames(md), md$cell_type,
                             cap, db, as.character(utils::packageVersion("CellChat"))))
  cache <- file.path(out, paste0("EG_CellChat_", key, ".rds"))
  if (file.exists(cache)) {
    message("读取已有 CellChat 结果：", basename(cache))
    return(readRDS(cache))
  }
  strata <- split(rownames(md), interaction(md$patient_key, md$tissue, md$cell_type, drop = TRUE))
  set.seed(HCC_SEED)
  chosen <- lapply(strata, function(cells) if (length(cells) > cap) sample(cells, cap) else cells)
  first <- vapply(strata, "[", character(1L), 1L)
  audit <- md[first, c("dataset", "patient_key", "tissue", "cell_type"), drop = FALSE]
  audit$n_available <- lengths(strata)
  audit$n_sampled <- lengths(chosen)
  ids <- unlist(chosen, use.names = FALSE)
  meta <- data.frame(cell_type = factor(as.character(md[ids, "cell_type"]), levels = HCC_TYPES), row.names = ids)
  kept_types <- names(which(table(meta$cell_type) >= 20L))
  meta <- droplevels(meta[meta$cell_type %in% kept_types, , drop = FALSE])
  audit$n_modeled <- ifelse(audit$cell_type %in% kept_types, audit$n_sampled, 0L)
  write_hcc_table(audit, file.path(out, "EG_CellChat_patient_sampling.tsv"))
  if (nlevels(meta$cell_type) < 2L) stop("CellChat 至少需要两个满足最小细胞数的细胞群。")
  old_plan <- future::plan()
  on.exit(future::plan(old_plan), add = TRUE)
  future::plan(future::sequential)
  cc <- CellChat::createCellChat(expr[, rownames(meta), drop = FALSE], meta = meta, group.by = "cell_type")
  cc@DB <- db
  cc <- CellChat::subsetData(cc)
  cc <- CellChat::identifyOverExpressedGenes(cc)
  cc <- CellChat::identifyOverExpressedInteractions(cc)
  cc <- CellChat::computeCommunProb(cc, type = "truncatedMean", trim = .1,
                                    raw.use = TRUE, population.size = FALSE, nboot = 100L,
                                    seed.use = HCC_SEED)
  cc <- CellChat::filterCommunication(cc, min.cells = 20L)
  cc <- CellChat::computeCommunProbPathway(cc)
  cc <- CellChat::aggregateNet(cc)
  cc <- CellChat::netAnalysis_computeCentrality(cc, slot.name = "netP")
  saveRDS(cc, cache, compress = FALSE)
  cc
}


# E 和 G 的图形沿用提供的参考流程。
draw_pdf <- function(file, width, height, draw) {
  stem <- sub("[.]pdf$", "", file)
  draw_on_device <- function(device) {
    device()
    on.exit(grDevices::dev.off(), add = TRUE)
    draw()
  }
  draw_on_device(function() grDevices::cairo_pdf(file, width = width, height = height))
  draw_on_device(function() grDevices::png(paste0(stem, ".png"), width = width, height = height,
                                            units = "in", res = 300, bg = "white"))
  draw_on_device(function() grDevices::tiff(paste0(stem, ".tiff"), width = width, height = height,
                                             units = "in", res = 600, compression = "lzw", bg = "white"))
  if (requireNamespace("svglite", quietly = TRUE))
    draw_on_device(function() svglite::svglite(paste0(stem, ".svg"), width = width, height = height))
}

plot_cellchat_E <- function(cc, out) {
  require_hcc_packages("ComplexHeatmap")
  counts <- cc@net$count
  strength <- cc@net$weight
  prob <- cc@netP$prob
  if (!is.matrix(counts) || !is.matrix(strength) || !identical(dimnames(counts), dimnames(strength)) ||
      length(dim(prob)) != 3L || is.null(dimnames(prob)[[3L]]) || any(!is.finite(prob)))
    stop("CellChat 对象缺少完整的通讯计数、强度或通路概率。")
  flow <- apply(prob, 3L, sum)
  pathways <- names(sort(flow[flow > 0], decreasing = TRUE))
  if (!length(pathways)) stop("该 CellChat 对象没有可绘制的信号通路。")
  groups <- levels(cc@idents)
  sizes <- table(cc@idents)
  colours <- stats::setNames(grDevices::hcl.colors(length(groups), "Dark 3"), groups)
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  
  # E 图的总体通讯数量及强度。
  keep <- rownames(counts)[rowSums(counts) + colSums(counts) > 0]
  if (length(keep) < 2L) stop("总体通讯网络至少需要两个有通讯记录的细胞群。")
  if (anyNA(colours[keep]) || anyNA(sizes[keep])) stop("网络细胞群与 CellChat 细胞标签不一致。")
  measures <- list(Interaction_Count = counts, Interaction_Strength = strength)
  titles <- c(Interaction_Count = "Total number of L–R interactions",
              Interaction_Strength = "Total interaction strength")
  for (measure in names(measures)) {
    write_hcc_table(data.frame(sender = rownames(measures[[measure]]), measures[[measure]],
                                check.names = FALSE),
                     file.path(out, paste0("E_", measure, ".tsv")))
    draw_pdf(file.path(out, paste0("Figure_E_", measure, ".pdf")), 6.5, 6.5, function() {
      graphics::par(xpd = TRUE)
      CellChat::netVisual_circle(
        measures[[measure]][keep, keep, drop = FALSE],
        color.use = unname(colours[keep]), vertex.weight = as.numeric(sizes[keep]),
        weight.scale = TRUE, label.edge = FALSE, vertex.label.cex = 0.85, title.name = titles[[measure]]
      )
    })
  }
  
  # Outgoing 与 incoming 共用通路顺序。颜色表示每条通路内的相对强度。
  if (!all(pathways %in% names(cc@netP$centr)))
    cc <- CellChat::netAnalysis_computeCentrality(cc, slot.name = "netP")
  heat_paths <- head(pathways, 24L)
  body_height <- max(7, 0.34 * length(heat_paths))
  make_heatmap <- function(direction) {
    CellChat::netAnalysis_signalingRole_heatmap(
      cc, signaling = heat_paths, pattern = direction, color.use = unname(colours),
      color.heatmap = "BuGn", width = 10.5, height = body_height, font.size = 8
    )
  }
  for (direction in c("incoming", "outgoing")) {
    draw_pdf(file.path(out, paste0("Figure_E_", direction, "_Signal_Heatmap.pdf")),
             7, (body_height + 7) / 2.54, function() {
               ComplexHeatmap::draw(make_heatmap(direction), heatmap_legend_side = "right",
                                    padding = grid::unit(rep(4, 4), "mm"))
             })
  }
  utils::write.table(data.frame(pathway = pathways, total_strength = unname(flow[pathways]),
                                displayed_in_E = pathways %in% heat_paths),
                     file.path(out, "CellChat_pathway_strength.tsv"), sep = "\t",
                     row.names = FALSE, quote = FALSE)
  
}

fit_hcc_signal_patterns <- function(totals, k) {
  # 与 CellChat identifyCommunicationPatterns 相同：按通路最大值缩放，去掉全零细胞组。
  scaled <- sweep(totals, 2L, apply(totals, 2L, max), "/")
  x <- scaled[rowSums(scaled) > 0, , drop = FALSE]

  # 显式调用 NMF 的 NNDSVD 初始化，避免原调用在部分 R/Bioconductor 环境查找 seed 泛型时发生冲突。
  init <- NMF::seed(x, NMF::nmfModel(k, x), method = NMF::getNMFSeed("nndsvd"))
  fit <- NMF::nmf(x, rank = k, method = "lee", seed = init)
  w <- NMF::basis(fit)
  h <- NMF::coef(fit)
  patterns <- paste("Pattern", seq_len(k))
  dimnames(w) <- list(rownames(x), patterns)
  dimnames(h) <- list(patterns, colnames(x))
  # 细胞组在不同模式间的贡献按行归一化，通路在不同模式间的贡献按列归一化。
  w <- sweep(w, 1L, pmax(rowSums(w), .Machine$double.xmin), "/")
  h <- sweep(h, 2L, pmax(colSums(h), .Machine$double.xmin), "/")
  cell <- as.data.frame(as.table(w))
  signaling <- as.data.frame(as.table(h))
  names(cell) <- c("CellGroup", "Pattern", "Contribution")
  names(signaling) <- c("Pattern", "Signaling", "Contribution")
  list(data = scaled, pattern = list(cell = cell, signaling = signaling))
}

plot_cellchat_G <- function(cc, out) {
  require_hcc_packages(c("NMF", "ggalluvial"))
  # CellChat 使用 stat = "stratum" 的字符串查找，加载命名空间还不够。
  if (!"package:ggalluvial" %in% search()) {
    suppressPackageStartupMessages(library(ggalluvial))
    on.exit(detach("package:ggalluvial", unload = FALSE), add = TRUE)
  }
  cc <- CellChat::updateCellChat(cc)
  prob <- cc@netP$prob
  if (length(dim(prob)) != 3L || is.null(dimnames(prob)[[3L]]) || any(!is.finite(prob)))
    stop("CellChat 对象缺少有效的 netP 通路概率矩阵。")
  flow <- apply(prob, 3L, sum)
  pathways <- names(sort(flow[flow > 0], decreasing = TRUE))
  if (length(pathways) < 3L) stop("图 G 至少需要三条有通讯信号的通路。")
  # 两个方向分别拟合和导出，便于在主图中排版。
  cc@netP$prob <- prob[, , pathways, drop = FALSE]
  cc@netP$pathways <- pathways
  ranks <- c(incoming = 5L, outgoing = 3L)
  titles <- c(incoming = "Incoming communication patterns of target cells",
              outgoing = "Outgoing communication patterns of secreting cells")
  make_river <- function(direction) {
    margin <- if (direction == "incoming") 2L else 1L
    totals <- apply(cc@netP$prob, c(margin, 3L), sum)
    k <- min(ranks[[direction]], sum(rowSums(totals) > 0) - 1L, ncol(totals) - 1L)
    if (k < 2L) stop(direction, " 的有效细胞群或通路不足，无法拟合通讯模式。")
    message(direction, " 通讯模式 k = ", k)
    patterns <- tryCatch(fit_hcc_signal_patterns(totals, k), error = function(e) {
      stop("NMF 拟合：", conditionMessage(e), call. = FALSE)
    })
    fitted <- cc
    fitted@netP$pattern[[direction]] <- patterns
    result <- patterns$pattern
    write_hcc_table(as.data.frame(result$signaling),
                     file.path(out, paste0("G_", direction, "_signaling_pattern.tsv")))
    write_hcc_table(as.data.frame(result$cell),
                     file.path(out, paste0("G_", direction, "_celltype_pattern.tsv")))
    cutoff <- 0.5
    signal <- result$signaling
    signal <- signal[is.finite(signal$Contribution) & signal$Contribution >= cutoff, , drop = FALSE]
    cell <- result$cell
    cell <- cell[is.finite(cell$Contribution) & cell$Contribution >= cutoff, , drop = FALSE]
    # 仅绘制两端都有连接的模式，清除过滤后遗留的因子水平，避免 CellChat 调色板数量不匹配。
    signal <- signal[signal$Pattern %in% cell$Pattern, , drop = FALSE]
    shown <- head(intersect(pathways, as.character(signal$Signaling)), 20L)
    signal <- droplevels(signal[signal$Signaling %in% shown, , drop = FALSE])
    cell <- droplevels(cell[cell$Pattern %in% signal$Pattern, , drop = FALSE])
    if (!nrow(signal) || !nrow(cell)) stop(direction, " 没有达到显示阈值的完整细胞群–模式–通路连接。")
    cell <- cell[order(match(cell$CellGroup, levels(cc@idents))), , drop = FALSE]
    fitted@netP$pattern[[direction]]$pattern$cell <- cell
    fitted@netP$pattern[[direction]]$pattern$signaling <- signal
    tryCatch(
      CellChat::netAnalysis_river(
        fitted, pattern = direction, cutoff = cutoff,
        main.title = titles[[direction]], font.size = 7 / ggplot2::.pt,
        font.size.title = 10, color.use.signaling = "#9ACDD0"
      ),
      error = function(e) stop("河流图构建：", conditionMessage(e), call. = FALSE)
    )
  }
  result <- lapply(c("incoming", "outgoing"), function(direction) {
    tryCatch({
      save_hcc_panel(make_river(direction), file.path(out, paste0("Figure_G_", direction, "_River")),
                     7, 6.5)
      NULL
    }, error = function(e) paste(direction, conditionMessage(e)))
  })
  failures <- unlist(result, use.names = FALSE)
  if (length(failures)) stop(paste(failures, collapse = " | "))
}

# F 的四层网络沿用参考流程，改为五队列患者级支持。
run_primary_tumor_F <- function(counts, expr, md0, root, out, coregene, receiver, input_key) {
  needed <- c("Matrix", "CellChat", "future", "edgeR", "dorothea", "decoupleR", "igraph", "digest", "ggplot2")
  missing <- needed[!vapply(needed, requireNamespace, logical(1), quietly = TRUE)]
  if (length(missing)) stop("缺少 R 包：", paste(missing, collapse = ", "))
  stopifnot(length(receiver) == 1L, receiver %in% HCC_TYPES)
  group <- if (receiver == "Hepatocyte") "Hepatocyte_like" else gsub("/", "_", receiver, fixed = TRUE)
  OUT_DIR <- file.path(out, "F_primary_tumor", group)
  dir.create(OUT_DIR, recursive = TRUE, showWarnings = FALSE)
  old_plan <- future::plan()
  on.exit(future::plan(old_plan), add = TRUE)
  future::plan(future::sequential)
  SAMPLE_COL <- "patient_key"
  CELLTYPE_COL <- "cell_type"
  RECEIVER_TYPE <- receiver
  RECEIVER_LABEL <- if (receiver == "Hepatocyte") "HCC_hepatocyte_like_receiver" else receiver
  MIN_RECEIVER_CELLS_PER_SAMPLE <- 20L
  MIN_SENDER_CELLS_PER_SAMPLE <- 10L
  MIN_CC_CELLS_PER_GROUP <- 15L
  MAX_CC_CELLS_PER_SAMPLE_GROUP <- 120L
  MIN_DONOR_SUPPORT <- 2L
  MIN_COHORT_SUPPORT <- 2L
  MIN_EXPRESSED_FRACTION <- .05
  CELLCHAT_PVALUE <- .05
  MAX_RECEPTOR_TO_TF_HOPS <- 4L
  MAX_LR_PAIRS <- 150L; MAX_TFS <- 45L; MAX_TARGETS <- 60L
  MAX_PLOTTED_PATHS <- 100L; MAX_NODE_LABELS_PER_LAYER <- 12L
  TF_TARGET_REQUIRE_BOTH <- FALSE
  scenic_edges <- data.frame(tf = character(), target = character())
  SEED <- 2026L
  set.seed(SEED)
  original <- file.path(root, "Autophagy_LR_TF_Standalone")
  OMNIPATH_CACHE <- Sys.getenv("SC_HCC_F_OMNIPATH_RDS", file.path(original, "OmniPath_directed_human.rds"))
  OMNIPATH_TSV <- Sys.getenv("SC_HCC_F_OMNIPATH_TSV", file.path(original, "OmniPath_human_interactions.tsv"))
  dir.create(dirname(OMNIPATH_CACHE), recursive = TRUE, showWarnings = FALSE)
  dir.create(dirname(OMNIPATH_TSV), recursive = TRUE, showWarnings = FALSE)
  OMNIPATH_API_URL <- paste0("https://omnipathdb.org/interactions?datasets=omnipath",
                             "&genesymbols=1&organisms=9606&fields=sources,references")
  db <- read_hcc_cellchat_db()

  logmsg <- function(...) message(format(Sys.time(), "%Y-%m-%d %H:%M:%S"), " | ", ...)
  write_table <- function(x, filename) {
    utils::write.csv(as.data.frame(x), file.path(OUT_DIR, filename),
                     row.names = FALSE, na = "", fileEncoding = "UTF-8")
  }
  expand_complex <- function(z) {
    z <- as.character(z)
    if (!length(z) || is.na(z) || !nzchar(z)) return(character())
    unique(strsplit(z, "_", fixed = TRUE)[[1]])
  }
  nonempty <- function(x) !is.na(x) & nzchar(as.character(x))
  
  # 同一患者的原发肿瘤分区归并，使用整合后的广义细胞类型。
  md <- md0[md0$tissue == "Tumor", , drop = FALSE]
  if (!nrow(md)) stop("图 F 缺少肿瘤细胞。")
  md$network_group <- as.character(md[[CELLTYPE_COL]])
  rc <- rownames(md)[md$network_group == RECEIVER_TYPE]
  if (!length(rc)) stop("图 F 缺少肿瘤中的接收细胞类型：", RECEIVER_TYPE)
  matched_core <- match(coregene, toupper(rownames(counts)))
  core <- rownames(counts)[matched_core[!is.na(matched_core)]]
  write_table(data.frame(gene = coregene, present = !is.na(matched_core)),
              "00_autophagy_gene_coverage.csv")
  if (!length(core)) stop("RNA counts 中没有匹配到核心基因。")
  donor_dataset <- setNames(md$dataset[!duplicated(md[[SAMPLE_COL]])], unique(md[[SAMPLE_COL]]))
  md[rc, "network_group"] <- RECEIVER_LABEL
  md <- md[nonempty(md$network_group), , drop = FALSE]
  rec_per_sample <- table(as.character(md[[SAMPLE_COL]][md$network_group == RECEIVER_LABEL]))
  candidate_samples <- sort(unique(as.character(md[[SAMPLE_COL]])))
  receiver_n <- as.integer(rec_per_sample[candidate_samples])
  receiver_n[is.na(receiver_n)] <- 0L
  write_table(data.frame(patient_key = candidate_samples, dataset = unname(donor_dataset[candidate_samples]),
                         receiver = RECEIVER_LABEL,
                         cells = receiver_n, included = receiver_n >= MIN_RECEIVER_CELLS_PER_SAMPLE),
              "01_receiver_sample_audit.csv")
  keep_samples <- names(rec_per_sample)[rec_per_sample >= MIN_RECEIVER_CELLS_PER_SAMPLE]
  md <- md[as.character(md[[SAMPLE_COL]]) %in% keep_samples, , drop = FALSE]
  rc <- rownames(md)[md$network_group == RECEIVER_LABEL]
  if (length(unique(donor_dataset[keep_samples])) < MIN_COHORT_SUPPORT)
    stop("满足接收端细胞数条件的肿瘤患者需来自至少两个队列。")
  write_table(as.data.frame(table(sample = as.character(md[[SAMPLE_COL]]),
                                  celltype = md$network_group)),
              "01_primary_tumor_cell_composition.csv")
  logmsg("Tumor patients: ", length(keep_samples), " across ",
         length(unique(donor_dataset[keep_samples])), " cohorts. Receivers: ", length(rc))
  
  ## 08. AUTOPHAGY EXPRESSION AND SAMPLE-LEVEL DoRothEA/decoupleR TF ACTIVITY --
  rec_split <- split(rc, as.character(md[rc, SAMPLE_COL]))
  rec_split <- rec_split[lengths(rec_split) >= MIN_RECEIVER_CELLS_PER_SAMPLE]
  pb <- do.call(cbind, lapply(rec_split,
                              function(v) Matrix::rowSums(counts[, v, drop = FALSE])))
  if (is.null(dim(pb))) pb <- matrix(pb, ncol = 1L)
  rownames(pb) <- rownames(counts)
  colnames(pb) <- names(rec_split)
  pb_lcpm <- edgeR::cpm(pb, log = TRUE, prior.count = 2L)
  write_table(data.frame(patient_key = names(rec_split),
                         dataset = unname(donor_dataset[names(rec_split)]), receiver_cells = lengths(rec_split)),
              "02_receiver_pseudobulk_samples.csv")
  prior <- as.data.frame(dorothea::dorothea_hs)
  prior <- unique(prior[prior$confidence %in% c("A", "B", "C") &
                          prior$target %in% rownames(pb_lcpm),
                        c("tf", "target", "mor", "confidence"), drop = FALSE])
  if (!nrow(prior)) stop("No DoRothEA A/B/C prior edges")
  prior_auto <- prior[prior$target %in% core, , drop = FALSE]
  if (!nrow(prior_auto)) stop("No A/B/C autophagy-target prior edges")
  write_table(prior_auto, "02_DoRothEA_autophagy_TF_target_prior.csv")
  net_ulm <- prior[, c("tf", "target", "mor")]
  colnames(net_ulm) <- c("source", "target", "mor")
  tf_act <- as.data.frame(decoupleR::run_ulm(
    mat = pb_lcpm, network = net_ulm, .source = "source", .target = "target",
    .mor = "mor", minsize = 5L))
  if (!all(c("source", "condition", "score") %in% colnames(tf_act)))
    stop("decoupleR result columns changed; inspect its run_ulm() API")
  tf_act$patient_key <- as.character(tf_act$condition)
  tf_act$dataset <- unname(donor_dataset[tf_act$patient_key])
  write_table(tf_act, "02_decoupleR_ULM_activity_by_sample.csv")
  tf_summary <- do.call(rbind, lapply(split(tf_act, tf_act$source), function(z) {
    v <- z$score[is.finite(z$score)]
    data.frame(tf = as.character(z$source[1]), n_samples = length(v),
               n_cohorts = length(unique(z$dataset[is.finite(z$score)])),
               mean_ULM = if (length(v)) mean(v) else NA_real_,
               sd_ULM = if (length(v) > 1L) sd(v) else NA_real_)
  }))
  rownames(tf_summary) <- NULL
  write_table(tf_summary, "02_decoupleR_TF_activity_summary.csv")
  
  ## 10. CELLCHAT: LIGAND -> RECEPTOR IN TUMOR MICROENVIRONMENT ---------------
  # 只复用相同接收端、输入图谱和数据库的肿瘤 CellChat 互作。
  cache_key <- digest::digest(list(version = 2L, group, rownames(md), md$network_group,
                                   sample = as.character(md[[SAMPLE_COL]]), atlas = input_key,
                                   db = db, seed = SEED, cap = MAX_CC_CELLS_PER_SAMPLE_GROUP, minimum = MIN_CC_CELLS_PER_GROUP,
                                   cellchat = as.character(utils::packageVersion("CellChat"))))
  lr_cache <- file.path(OUT_DIR, paste0("03_CellChat_LR_", cache_key, ".csv"))
  if (file.exists(lr_cache)) {
    lr <- read.csv(lr_cache, stringsAsFactors = FALSE)
    logmsg("Using CellChat cached LR file")
  } else {
    # Downsample within biological samples, retaining independent donors for support.
    groups <- split(rownames(md), paste(md[[SAMPLE_COL]], md$network_group, sep = "||"))
    chosen <- unlist(lapply(groups, function(v)
      sample(v, min(length(v), MAX_CC_CELLS_PER_SAMPLE_GROUP))), use.names = FALSE)
    cmeta <- md[chosen, , drop = FALSE]
    gsz <- table(cmeta$network_group)
    cmeta <- cmeta[cmeta$network_group %in%
                     names(gsz)[gsz >= MIN_CC_CELLS_PER_GROUP], , drop = FALSE]
    if (!RECEIVER_LABEL %in% cmeta$network_group)
      stop("CellChat receiver removed by downsampling or min group size")
    if (length(unique(cmeta$network_group)) < 2L) stop("CellChat needs sender types")
    cc_mat <- expr[, rownames(cmeta), drop = FALSE]
    cc <- CellChat::createCellChat(object = cc_mat, meta = cmeta,
                                   group.by = "network_group")
    cc@DB <- db
    cc <- CellChat::subsetData(cc)
    cc <- CellChat::identifyOverExpressedGenes(cc)
    cc <- CellChat::identifyOverExpressedInteractions(cc)
    cc <- CellChat::computeCommunProb(cc, type = "truncatedMean", trim = .1,
                                      population.size = FALSE, seed.use = SEED)
    cc <- CellChat::filterCommunication(cc, min.cells = MIN_CC_CELLS_PER_GROUP)
    cc <- CellChat::computeCommunProbPathway(cc)
    cc <- CellChat::aggregateNet(cc)
    lr <- as.data.frame(CellChat::subsetCommunication(cc))
    write_table(lr, basename(lr_cache))
    
    rm(cc, cc_mat); gc(verbose = FALSE)
  }
  req <- c("source", "target", "ligand", "receptor", "prob", "pval")
  if (!all(req %in% colnames(lr)))
    stop("CellChat CSV needs columns: ", paste(req, collapse = ", "))
  lr <- lr[as.character(lr$target) == RECEIVER_LABEL &
             as.character(lr$source) != RECEIVER_LABEL &
             is.finite(lr$prob) & lr$prob > 0 &
             is.finite(lr$pval) & lr$pval < CELLCHAT_PVALUE, , drop = FALSE]
  if (!nrow(lr)) stop("No significant sender->receiver CellChat pairs; inspect source labels")
  
  ## 11. EXPRESSION SUPPORT FROM AT LEAST TWO INDEPENDENT HCC SAMPLES ----------
  reqg <- unique(unlist(lapply(c(lr$ligand, lr$receptor), expand_complex)))
  reqg <- intersect(reqg, rownames(counts))
  expressed <- list()
  for (ss in keep_samples) {
    d <- md[as.character(md[[SAMPLE_COL]]) == ss, , drop = FALSE]
    for (gp in unique(d$network_group)) {
      v <- rownames(d)[d$network_group == gp]
      need <- if (gp == RECEIVER_LABEL) MIN_RECEIVER_CELLS_PER_SAMPLE else
        MIN_SENDER_CELLS_PER_SAMPLE
      if (length(v) < need) next
      p <- if (length(reqg)) Matrix::rowMeans(counts[reqg, v, drop = FALSE] > 0)
      else numeric(0)
      names(p) <- reqg
      expressed[[paste(ss, gp, sep = "||")]] <- p
    }
  }
  all_subunits_detected <- function(complex, p) {
    ss <- expand_complex(complex)
    !is.null(p) && length(ss) > 0L && all(ss %in% names(p)) &&
      all(p[ss] >= MIN_EXPRESSED_FRACTION)
  }
  uniq_lr <- unique(lr[, c("source", "ligand", "receptor"), drop = FALSE])
  support <- lapply(seq_len(nrow(uniq_lr)), function(i) {
    x <- uniq_lr[i, ]
    valid <- vapply(keep_samples, function(ss) {
      x_sender <- expressed[[paste(ss, as.character(x$source), sep = "||")]]
      x_rec <- expressed[[paste(ss, RECEIVER_LABEL, sep = "||")]]
      all_subunits_detected(x$ligand, x_sender) &&
        all_subunits_detected(x$receptor, x_rec)
    }, logical(1))
    keep_samples[valid]
  })
  cohort_support <- lapply(support, function(ids) unique(unname(donor_dataset[ids])))
  uniq_lr$donor_support <- lengths(support)
  uniq_lr$cohort_support <- lengths(cohort_support)
  uniq_lr$supporting_cohorts <- vapply(cohort_support, paste, collapse = ",", FUN.VALUE = character(1))
  lr <- merge(lr, uniq_lr, by = c("source", "ligand", "receptor"),
              sort = FALSE, all.x = TRUE)
  write_table(lr, "03_CellChat_LR_donor_expression_support.csv")
  lr <- lr[lr$donor_support >= MIN_DONOR_SUPPORT & lr$cohort_support >= MIN_COHORT_SUPPORT &
             !is.na(lr$donor_support),
           , drop = FALSE]
  if (!nrow(lr)) stop("No LR pairs co-detected in >= ", MIN_DONOR_SUPPORT,
                      " tumor samples; check thresholds / cell annotation")
  lr <- head(lr[order(-lr$cohort_support, -lr$donor_support, -lr$prob), , drop = FALSE], MAX_LR_PAIRS)
  
  ## 12. DIRECTED RECEPTOR -> TF SIGNALING PRIOR FROM OMNIPATH ------------------
  # v5 FIX: The official TSV may encode the is_directed flag as 1/0,
  # TRUE/FALSE, True/False or T/F. v4 only accepted some of these spellings.
  # This section checks COLUMNS and DIRECTION VALUES separately, reports the
  # observed flag distribution, and never labels undirected edges as directed.
  # No OmnipathR import is used: some versions fail with ncbi_tax_id/full_join.
  omnipath_flag_true <- function(x) {
    x <- trimws(tolower(as.character(x)))
    !is.na(x) & x %in% c("1", "1.0", "true", "t", "yes", "y")
  }
  omnipath_report_flags <- function(raw, where) {
    if (!"is_directed" %in% names(raw)) return(invisible(NULL))
    flag <- trimws(as.character(raw$is_directed))
    flag[is.na(flag) | !nzchar(flag)] <- "<NA/empty>"
    freq <- sort(table(flag, useNA = "no"), decreasing = TRUE)
    tbl <- data.frame(value = names(freq), n = as.integer(freq),
                      source = where, stringsAsFactors = FALSE)
    write_table(tbl, "04_OmniPath_raw_direction_value_counts.csv")
    logmsg("OmniPath is_directed raw values: ",
           paste(paste0(tbl$value, "=", tbl$n), collapse = "; "))
    invisible(tbl)
  }
  omnipath_validate <- function(raw, where = "unknown") {
    if (!is.data.frame(raw) || nrow(raw) == 0L)
      stop("Empty/non-tabular OmniPath response: ", where)
    names(raw) <- trimws(sub("^\ufeff", "", names(raw)))
    columns <- c("source_genesymbol", "target_genesymbol", "is_directed")
    absent <- setdiff(columns, names(raw))
    if (length(absent))
      stop("Missing OmniPath columns: ", paste(absent, collapse = ", "),
           ". Available: ", paste(names(raw), collapse = ", "))
    omnipath_report_flags(raw, where)
    directed <- omnipath_flag_true(raw$is_directed)
    if (!any(directed)) {
      freq <- sort(table(trimws(as.character(raw$is_directed)), useNA="ifany"),
                   decreasing=TRUE)
      stop("Required columns are PRESENT, but no row has a recognized TRUE ",
           "is_directed flag. Observed values: ",
           paste(paste0(names(freq), " (", as.integer(freq), ")"), collapse=", "),
           ". Undirected records will not be used as signaling paths.")
    }
    raw <- raw[directed, , drop = FALSE]
    keep <- !is.na(raw$source_genesymbol) & !is.na(raw$target_genesymbol) &
      nzchar(trimws(as.character(raw$source_genesymbol))) &
      nzchar(trimws(as.character(raw$target_genesymbol)))
    raw <- raw[keep, , drop = FALSE]
    if (!nrow(raw))
      stop("Directed OmniPath records were found but have no valid gene symbols")
    raw$source_genesymbol <- trimws(as.character(raw$source_genesymbol))
    raw$target_genesymbol <- trimws(as.character(raw$target_genesymbol))
    raw$is_directed <- rep.int(1L, nrow(raw))  # normalized after validation only
    logmsg("Validated ", nrow(raw), " human directed OmniPath rows from ", where)
    raw
  }
  omnipath_read_tsv <- function(path, where = basename(path)) {
    if (!file.exists(path) || file.info(path)$size < 100L)
      stop("File is missing or too small: ", path)
    raw <- utils::read.delim(path, header = TRUE, sep = "\t",
                             quote = "", comment.char = "", check.names = FALSE,
                             colClasses = "character", stringsAsFactors = FALSE)
    # Some servers/exporters prepend a BOM or use CRLF.
    omnipath_validate(raw, where)
  }
  omnipath_fetch_tsv <- function(url) {
    timeout_old <- getOption("timeout")
    options(timeout = max(300L, as.integer(timeout_old)))
    on.exit(options(timeout = timeout_old), add = TRUE)
    tmp <- tempfile(fileext = ".tsv")
    on.exit(unlink(tmp), add = TRUE)
    status <- suppressWarnings(utils::download.file(
      url = url, destfile = tmp, method = "libcurl", mode = "wb", quiet = TRUE))
    if (!identical(as.integer(status), 0L) || !file.exists(tmp) ||
        !is.finite(file.info(tmp)$size) || file.info(tmp)$size < 100L)
      stop("Official OmniPath download failed or returned no TSV content")
    z <- omnipath_read_tsv(tmp, where = "OmniPath REST API")
    if (!file.copy(tmp, OMNIPATH_TSV, overwrite = TRUE))
      warning("TSV backup could not be written, but the RDS cache will be saved")
    z
  }
  pp <- NULL
  fetch_problems <- character()
  # 1. Reuse previously verified cache when possible.
  if (file.exists(OMNIPATH_CACHE)) {
    z <- tryCatch(omnipath_validate(readRDS(OMNIPATH_CACHE),
                                    where = "RDS cache"),
                  error = function(e) {
                    fetch_problems <<- c(fetch_problems,
                                         paste("RDS cache:", conditionMessage(e)))
                    NULL
                  })
    if (!is.null(z)) {
      pp <- z
      logmsg("Reusing validated OmniPath RDS cache")
    }
  }
  # 2. A manually downloaded TSV is accepted without invoking the R package.
  if (is.null(pp) && file.exists(OMNIPATH_TSV)) {
    z <- tryCatch(omnipath_read_tsv(OMNIPATH_TSV, where="local TSV"),
                  error = function(e) {
                    fetch_problems <<- c(fetch_problems,
                                         paste("Local TSV:", conditionMessage(e)))
                    NULL
                  })
    if (!is.null(z)) {
      pp <- z
      logmsg("Reusing validated local OmniPath TSV")
    }
  }
  # 原单队列代码已有的数据库可供五队列流程复用，先检查其方向字段。
  legacy_dir <- file.path(root, "GSE149614", "Autophagy_LR_TF_Standalone")
  legacy_cache <- file.path(legacy_dir, "OmniPath_directed_human.rds")
  legacy_tsv <- file.path(legacy_dir, "OmniPath_human_interactions.tsv")
  if (is.null(pp) && file.exists(legacy_cache)) {
    pp <- tryCatch(omnipath_validate(readRDS(legacy_cache), where = "existing OmniPath RDS"),
                   error = function(e) {
                     fetch_problems <<- c(fetch_problems, paste("Existing RDS:", conditionMessage(e)))
                     NULL
                   })
  }
  if (is.null(pp) && file.exists(legacy_tsv)) {
    pp <- tryCatch(omnipath_read_tsv(legacy_tsv, where = "existing OmniPath TSV"),
                   error = function(e) {
                     fetch_problems <<- c(fetch_problems, paste("Existing TSV:", conditionMessage(e)))
                     NULL
                   })
  }
  # 3. Official REST download. Retry with explicit directed=yes if necessary.
  if (is.null(pp)) {
    candidate_urls <- unique(c(
      paste0(sub("genesymbols=1", "genesymbols=yes", OMNIPATH_API_URL,
                 fixed = TRUE), "&directed=yes"),
      OMNIPATH_API_URL
    ))
    for (url in candidate_urls) {
      logmsg("Downloading OmniPath directed signaling TSV directly from official API")
      z <- tryCatch(omnipath_fetch_tsv(url), error = function(e) {
        fetch_problems <<- c(fetch_problems,
                             paste0("REST [", url, "]: ", conditionMessage(e)))
        NULL
      })
      if (!is.null(z)) {
        pp <- z
        break
      }
    }
  }
  if (is.null(pp)) {
    writeLines(fetch_problems,
               con = file.path(OUT_DIR, "OmniPath_download_errors.txt"))
    stop("Unable to validate a genuine DIRECTED OmniPath network. ",
         "Download the official TSV in your browser and save it here:\n",
         OMNIPATH_TSV, "\nURL: ", OMNIPATH_API_URL,
         "&directed=yes\nDiagnostics: ",
         paste(fetch_problems, collapse = " | "))
  }
  # Cache only validated (genuinely directed) records.
  saveRDS(pp, OMNIPATH_CACHE, compress = TRUE)
  ppi <- unique(data.frame(
    from = as.character(pp$source_genesymbol),
    to   = as.character(pp$target_genesymbol),
    stringsAsFactors = FALSE))
  ppi <- ppi[ppi$from != ppi$to, , drop = FALSE]
  if (!nrow(ppi)) stop("Validated OmniPath source had no directed non-self edges")
  sg <- igraph::graph_from_data_frame(ppi, directed = TRUE)
  write_table(ppi, "04_OmniPath_directed_signal_edges.csv")
  logmsg("OmniPath network ready: ", nrow(ppi), " directed edges")
  
  ## 13. MERGE GENUINE DoRothEA/SCENIC TF->AUTOPHAGY TARGET EVIDENCE -----------
  doro <- unique(prior_auto[, c("tf", "target", "mor", "confidence"), drop = FALSE])
  doro$dorothea_support <- TRUE
  sce <- scenic_edges[scenic_edges$target %in% core, , drop = FALSE]
  # A zero-row data.frame cannot accept a length-one replacement value in R.
  # When no motif-supported SCENIC edges are present, retain the valid DoRothEA
  # prior but mark its SCENIC support as FALSE (never imply motif confirmation).
  sce$scenic_motif_support <- rep(TRUE, nrow(sce))
  if (nrow(sce) > 0L) {
    tt <- merge(doro, sce, by = c("tf", "target"), all = TRUE)
    logmsg("Integrating ", nrow(sce), " autophagy-related SCENIC TF-target edges")
  } else {
    tt <- doro
    tt$scenic_motif_support <- rep(FALSE, nrow(tt))
    logmsg("No SCENIC motif-supported autophagy edges; using DoRothEA prior only")
  }
  tt$dorothea_support[is.na(tt$dorothea_support)] <- FALSE
  tt$scenic_motif_support[is.na(tt$scenic_motif_support)] <- FALSE
  if (TF_TARGET_REQUIRE_BOTH)
    tt <- tt[tt$dorothea_support & tt$scenic_motif_support, , drop = FALSE]
  if (!nrow(tt)) stop("No TF->autophagy target relations after evidence rules")
  # 在肿瘤接收细胞内记录靶基因的患者与队列支持。
  target_support <- setNames(lapply(core, function(g) {
    v <- vapply(rec_split, function(cells)
      as.numeric(Matrix::rowMeans(counts[g, cells, drop = FALSE] > 0)) >= MIN_EXPRESSED_FRACTION,
      logical(1))
    names(v)[v]
  }), core)
  target_cohorts <- lapply(target_support, function(ids) unique(unname(donor_dataset[ids])))
  target_audit <- data.frame(target = names(target_support), target_donor_support = lengths(target_support),
                             target_cohort_support = lengths(target_cohorts), row.names = NULL)
  write_table(target_audit, "05_core_target_donor_cohort_support.csv")
  tt <- merge(tt, target_audit, by = "target", sort = FALSE)
  tt <- tt[tt$target_donor_support >= MIN_DONOR_SUPPORT &
             tt$target_cohort_support >= MIN_COHORT_SUPPORT, , drop = FALSE]
  tt <- merge(tt, tf_summary, by = "tf", all.x = TRUE, sort = FALSE)
  tt <- tt[is.finite(tt$mean_ULM) & tt$n_samples >= MIN_DONOR_SUPPORT &
             tt$n_cohorts >= MIN_COHORT_SUPPORT, , drop = FALSE]
  if (!nrow(tt)) stop("No TF-target candidates with TF activity and target expression support")
  write_table(tt, "05_TF_autophagy_DoRothEA_SCENIC_evidence.csv")
  
  # Keep TFs with higher magnitude of ULM (not causal certainty)
  rank_tf <- unique(tt[, c("tf", "mean_ULM")])
  rank_tf <- rank_tf[order(-abs(rank_tf$mean_ULM)), , drop = FALSE]
  chosen_tf <- head(rank_tf$tf, MAX_TFS)
  tt <- tt[tt$tf %in% chosen_tf, , drop = FALSE]
  keep_tar <- names(head(sort(table(tt$target), decreasing = TRUE), MAX_TARGETS))
  tt <- tt[tt$target %in% keep_tar, , drop = FALSE]
  
  receptor_names <- unique(as.character(lr$receptor))
  rec_lookup <- do.call(rbind, lapply(receptor_names, function(x)
    data.frame(receptor = x, subunit = expand_complex(x),
               stringsAsFactors = FALSE)))
  rec_lookup <- unique(rec_lookup[rec_lookup$subunit %in% igraph::V(sg)$name,
                                  , drop = FALSE])
  if (!nrow(rec_lookup)) stop("No receptor subunit matched OmniPath nodes")
  graph_tf <- intersect(unique(tt$tf), igraph::V(sg)$name)
  if (!length(graph_tf)) stop("No autophagy TF matched OmniPath nodes")
  D <- igraph::distances(sg, v = unique(rec_lookup$subunit), to = graph_tf, mode = "out")
  hits <- which(is.finite(D) & D >= 1 & D <= MAX_RECEPTOR_TO_TF_HOPS,
                arr.ind = TRUE)
  if (!nrow(hits)) stop("No directed receptor->TF OmniPath paths under the hop limit. ",
                        "Try MAX_RECEPTOR_TO_TF_HOPS=5, but do not invent edges.")
  r2tf0 <- data.frame(subunit = rownames(D)[hits[, 1]],
                      tf = colnames(D)[hits[, 2]],
                      hops = as.integer(D[hits]), stringsAsFactors = FALSE)
  r2tf <- merge(rec_lookup, r2tf0, by = "subunit")
  r2tf <- r2tf[order(r2tf$hops), , drop = FALSE]
  r2tf <- r2tf[!duplicated(paste(r2tf$receptor, r2tf$tf, sep = "||")),
               , drop = FALSE]
  r2tf$intermediate_signaling_path <- vapply(seq_len(nrow(r2tf)), function(i) {
    seqv <- igraph::shortest_paths(sg, from = r2tf$subunit[i],
                                   to = r2tf$tf[i], mode = "out", output = "vpath")$vpath[[1]]
    paste(igraph::as_ids(seqv), collapse = " -> ")
  }, character(1))
  write_table(r2tf, "04_OmniPath_receptor_to_TF_shortest_paths.csv")
  
  ## 14. INTEGRATE END-TO-END CANDIDATE PATHS ----------------------------------
  # CRITICAL FIX v7: CellChat's `target` is a receiver CELL GROUP, whereas the
  # DoRothEA/SCENIC `target` is a target GENE. merge() previously turned these
  # into `target.x` and `target.y`, silently removing joined$target. Downstream
  # plotting then received 0-length node vectors and failed at data.frame().
  # Rename the CELL GROUP before merging and reserve `target` for the GENE.
  lr_for_join <- lr
  if (!all(c("source", "target", "ligand", "receptor", "prob") %in% names(lr_for_join))) {
    stop("CellChat input lacks one of source,target,ligand,receptor,prob")
  }
  names(lr_for_join)[names(lr_for_join) == "target"] <- "receiver_celltype"
  if (!all(c("tf", "target", "mean_ULM") %in% names(tt))) {
    stop("TF target table lacks one of tf,target,mean_ULM")
  }
  joined_lr <- merge(lr_for_join, r2tf, by = "receptor", all = FALSE)
  joined <- merge(joined_lr, tt, by = "tf", all = FALSE)
  if (nrow(joined)) {
    # L-R 对与靶基因在同一批患者中达标，且这些患者分属至少两个队列。
    lr_key <- paste(uniq_lr$source, uniq_lr$ligand, uniq_lr$receptor, sep = "||")
    hit <- match(paste(joined$source, joined$ligand, joined$receptor, sep = "||"), lr_key)
    overlaps <- Map(intersect, support[hit], target_support[joined$target])
    joined$joint_donor_support <- lengths(overlaps)
    joined$joint_cohort_support <- vapply(overlaps, function(ids)
      length(unique(donor_dataset[ids])), integer(1))
    joined$supporting_patients <- vapply(overlaps, paste, collapse = ",", FUN.VALUE = character(1))
    joined$joint_supporting_cohorts <- vapply(overlaps, function(ids)
      paste(sort(unique(donor_dataset[ids])), collapse = ","), character(1))
    write_table(joined, "06_all_candidate_paths_joint_support.csv")
    joined <- joined[joined$joint_donor_support >= MIN_DONOR_SUPPORT &
                       joined$joint_cohort_support >= MIN_COHORT_SUPPORT, , drop = FALSE]
  }
  if (!nrow(joined)) {
    stop("No fully connected LR -> receptor signaling -> TF -> autophagy gene paths. ",
         "Check LR, OmniPath paths, and TF evidence intersections.")
  }
  required_path_cols <- c("source", "receiver_celltype", "ligand", "receptor",
                          "tf", "target", "prob", "mean_ULM", "hops",
                          "donor_support", "scenic_motif_support",
                          "dorothea_support")
  missing_path_cols <- setdiff(required_path_cols, names(joined))
  if (length(missing_path_cols)) {
    stop("Unexpected network merge columns. Missing: ",
         paste(missing_path_cols, collapse = ", "),
         ". Available: ", paste(names(joined), collapse = ", "))
  }
  if (any(c("target.x", "target.y") %in% names(joined))) {
    stop("Ambiguous target.x / target.y survived the LR-TF merge; ",
         "do not proceed to plotting without gene-vs-celltype disambiguation")
  }
  # All four network levels need actual nonempty labels. Do not fabricate edges.
  path_labels <- c("ligand", "receptor", "tf", "target")
  valid_labels <- Reduce(`&`, lapply(joined[path_labels], function(x) {
    z <- trimws(as.character(x))
    !is.na(z) & nzchar(z) & z != "NA"
  }))
  if (!all(valid_labels)) {
    warning("Discarding ", sum(!valid_labels),
            " incomplete network paths (missing node identifiers)")
    joined <- joined[valid_labels, , drop = FALSE]
  }
  if (!nrow(joined)) stop("No complete four-layer paths after checking node labels")
  joined <- joined[!duplicated(paste(joined$source, joined$ligand,
                                     joined$receptor, joined$tf, joined$target,
                                     sep = "||")), , drop = FALSE]
  # Visual-selection score. It is NOT a posterior probability or experimental proof.
  joined$rank_LR <- rank(-joined$prob, ties.method = "min")
  joined$rank_TF <- rank(-abs(joined$mean_ULM), ties.method = "min")
  joined$visual_priority <- joined$rank_LR + joined$rank_TF +
    4L * joined$hops - 5L * as.integer(joined$scenic_motif_support) -
    3L * as.integer(joined$dorothea_support) - 2L * joined$joint_donor_support
  if (any(!is.finite(joined$visual_priority))) {
    warning("Discarding ", sum(!is.finite(joined$visual_priority)),
            " paths with invalid network ranking values")
    joined <- joined[is.finite(joined$visual_priority), , drop = FALSE]
  }
  if (!nrow(joined)) stop("No finite-priority network paths remain")
  joined <- joined[order(joined$visual_priority), , drop = FALSE]
  write_table(joined, "06_ALL_evidence_supported_LR_TF_autophagy_paths.csv")
  if (!is.numeric(MAX_PLOTTED_PATHS) || length(MAX_PLOTTED_PATHS) != 1L ||
      !is.finite(MAX_PLOTTED_PATHS) || MAX_PLOTTED_PATHS < 1L) {
    stop("MAX_PLOTTED_PATHS must be an integer >=1")
  }
  show_paths <- head(joined, as.integer(MAX_PLOTTED_PATHS))
  write_table(show_paths, "06_PLOTTED_LR_TF_autophagy_paths.csv")
  logmsg("Four-layer network verified: ", nrow(show_paths),
         " complete candidate paths; target gene column preserved")
  
  ## 15. DRAW FOUR-LAYER NETWORK (VECTOR PDF) ---------------------------------
  ## 15. DRAW FOUR-LAYER NETWORK (STRONGLY SLOPED PARALLELOGRAM BANDS) ----------
  layers <- c("Ligand", "Receptor", "TF", "Target gene")
  
  node_values <- list(
    Ligand = unique(as.character(show_paths$ligand)),
    Receptor = unique(as.character(show_paths$receptor)),
    TF = unique(as.character(show_paths$tf)),
    `Target gene` = unique(as.character(show_paths$target))
  )
  
  node_values <- lapply(node_values, function(x) {
    x <- unique(as.character(x))
    x <- x[!is.na(x) & nzchar(x)]
    x
  })
  
  # 每层左侧中心高度
  y_left_center <- c(
    Ligand = 3.30,
    Receptor = 2.25,
    TF = 1.20,
    `Target gene` = 0.15
  )
  
  # 这里是关键：真正控制“斜着的平行四边形带”
  # x1/x2 控制主体长度
  # slope 控制左到右上升幅度（越大越斜）
  # thickness 控制带子厚度
  # shift 控制四边形左右边也有一点斜度，更像示意图
  band_specs <- data.frame(
    layer = layers,
    x1 = c(0.15, 0.25, 0.35, 0.45),
    x2 = c(4.55, 4.45, 4.35, 4.25),
    slope = c(0.48, 0.42, 0.36, 0.30),
    thickness = c(0.60, 0.56, 0.52, 0.48),
    shift = c(0.95, 0.85, 0.75, 0.65),
    stringsAsFactors = FALSE
  )
  
  # 构造“斜着的平行四边形带状背景”
  make_band <- function(layer_name) {
    idx <- match(layer_name, band_specs$layer)
    
    x1 <- band_specs$x1[idx]
    x2 <- band_specs$x2[idx]
    slope <- band_specs$slope[idx]
    th <- band_specs$thickness[idx] / 2
    shift <- band_specs$shift[idx]
    y0 <- y_left_center[layer_name]
    
    # 四个顶点：左下、右下、右上、左上
    data.frame(
      layer = layer_name,
      x = c(x1, x2, x2 + shift, x1 + shift),
      y = c(
        y0 - th,
        y0 - th + slope,
        y0 + th + slope,
        y0 + th
      ),
      stringsAsFactors = FALSE
    )
  }
  
  ribbons <- do.call(rbind, lapply(layers, make_band))
  
  # 节点沿每条斜带的中心线分布
  make_nodes_for_layer <- function(layer_name) {
    genes <- sort(unique(node_values[[layer_name]]))
    genes <- genes[!is.na(genes) & nzchar(genes)]
    if (!length(genes)) return(NULL)
    
    idx <- match(layer_name, band_specs$layer)
    x1 <- band_specs$x1[idx]
    x2 <- band_specs$x2[idx]
    slope <- band_specs$slope[idx]
    shift <- band_specs$shift[idx]
    th <- band_specs$thickness[idx] / 2
    y0 <- y_left_center[layer_name]
    
    # 节点分布在带子中部，不贴边
    x_start <- x1 + 0.45
    x_end   <- x2 + shift - 0.45
    
    x_pos <- if (length(genes) == 1L) {
      mean(c(x_start, x_end))
    } else {
      seq(x_start, x_end, length.out = length(genes))
    }
    
    # 中心线：从左中心到右中心，线性上升
    slope_per_x <- slope / (x2 - x1)
    y_center <- y0 + (x_pos - x1) * slope_per_x
    
    # 固定的显示偏移让邻近节点略微错开。
    y_pos <- y_center + rep(c(-0.12, 0.07, 0.12, -0.04), length.out = length(genes))
    
    data.frame(
      layer = layer_name,
      name = genes,
      id = paste(layer_name, genes, sep = "::"),
      x = x_pos,
      y = y_pos,
      stringsAsFactors = FALSE
    )
  }
  
  node_list <- lapply(layers, make_nodes_for_layer)
  node_list <- node_list[!vapply(node_list, is.null, logical(1))]
  if (!length(node_list)) stop("No drawable nodes for the four-layer network")
  node <- do.call(rbind, node_list)
  
  edge_fn <- function(a, b, l1, l2) {
    unique(data.frame(
      from = paste(l1, as.character(a), sep = "::"),
      to = paste(l2, as.character(b), sep = "::"),
      relation = paste(l1, l2, sep = " -> "),
      stringsAsFactors = FALSE
    ))
  }
  
  edges <- unique(rbind(
    edge_fn(show_paths$ligand, show_paths$receptor, "Ligand", "Receptor"),
    edge_fn(show_paths$receptor, show_paths$tf, "Receptor", "TF"),
    edge_fn(show_paths$tf, show_paths$target, "TF", "Target gene")
  ))
  
  edges <- edges[
    !is.na(edges$from) & !is.na(edges$to) &
      nzchar(edges$from) & nzchar(edges$to),
    , drop = FALSE
  ]
  
  edges$x    <- node$x[match(edges$from, node$id)]
  edges$y    <- node$y[match(edges$from, node$id)]
  edges$xend <- node$x[match(edges$to, node$id)]
  edges$yend <- node$y[match(edges$to, node$id)]
  
  edges <- edges[
    !is.na(edges$x) & !is.na(edges$y) &
      !is.na(edges$xend) & !is.na(edges$yend),
    , drop = FALSE
  ]
  
  if (!nrow(edges)) stop("No drawable edges remained after node-edge matching")
  
  write_table(node, "07_network_nodes_Cytoscape.csv")
  write_table(edges, "07_network_edges_Cytoscape.csv")
  
  node$degree <- as.integer(table(c(edges$from, edges$to))[node$id])
  node$degree[is.na(node$degree)] <- 0L
  
  label_nodes <- do.call(rbind, lapply(split(node, node$layer), function(x) {
    head(x[order(-x$degree, x$name), , drop = FALSE], MAX_NODE_LABELS_PER_LAYER)
  }))
  
  col_bands <- c(
    Ligand = "#E5B2D0",
    Receptor = "#A7DFDB",
    TF = "#F3E59D",
    `Target gene` = "#A8D5F4"
  )
  
  col_edges <- c(
    `Ligand -> Receptor` = "#8E7292",
    `Receptor -> TF` = "#4D9993",
    `TF -> Target gene` = "#B49E59"
  )
  
  p4 <- ggplot2::ggplot() +
    ggplot2::geom_polygon(
      data = ribbons,
      ggplot2::aes(x = x, y = y, group = layer, fill = layer),
      alpha = 0.52, color = NA
    ) +
    ggplot2::geom_segment(
      data = edges,
      ggplot2::aes(x = x, y = y, xend = xend, yend = yend, color = relation),
      alpha = 0.24, linewidth = 0.34,
      arrow = grid::arrow(length = grid::unit(0.04, "cm"))
    ) +
    ggplot2::geom_point(
      data = node,
      ggplot2::aes(x = x, y = y, fill = layer),
      shape = 21, size = 1.8, color = "#445B66", stroke = 0.20
    ) +
    ggplot2::scale_fill_manual(values = col_bands) +
    ggplot2::scale_color_manual(values = col_edges) +
    ggplot2::annotate(
      "text",
      x = 5.65,
      y = c(3.45, 2.40, 1.35, 0.30),
      label = layers,
      hjust = 0,
      size = 5.0
    ) +
    ggplot2::coord_cartesian(
      xlim = c(0, 7.0),
      ylim = c(-0.35, 4.15),
      clip = "off"
    ) +
    ggplot2::labs(
      title = "HCC autophagy signaling and transcriptional network",
      subtitle = paste0(
        length(unique(show_paths$source)), " sender types, ",
        nrow(show_paths), " inferred L-R-TF-target paths, ",
        length(keep_samples), " primary HCC patients from ",
        length(unique(donor_dataset[keep_samples])), " cohorts. Receiver: ", RECEIVER_LABEL
      ),
      caption = paste0("Candidate paths from CellChat, directed OmniPath and DoRothEA/decoupleR. ",
                       "LR and target expression supported jointly in at least two cohorts.")
    ) +
    ggplot2::theme_void(base_size = 12) +
    ggplot2::theme(
      legend.position = "none",
      plot.title = ggplot2::element_text(size = 18, face = "bold"),
      plot.subtitle = ggplot2::element_text(size = 11),
      plot.caption = ggplot2::element_text(size = 8),
      plot.margin = ggplot2::margin(15, 45, 15, 15)
    )
  
  if (requireNamespace("ggrepel", quietly = TRUE)) {
    p4 <- p4 +
      ggrepel::geom_text_repel(
        data = label_nodes,
        ggplot2::aes(x = x, y = y, label = name),
        size = 2.8,
        max.overlaps = 50,
        segment.size = 0.14,
        box.padding = 0.10,
        point.padding = 0.08,
        min.segment.length = 0,
        seed = SEED
      )
  } else {
    p4 <- p4 +
      ggplot2::geom_text(
        data = label_nodes,
        ggplot2::aes(x = x, y = y, label = name),
        size = 2.6,
        vjust = -0.7,
        check_overlap = TRUE
      )
  }
  
  stem <- file.path(OUT_DIR, paste0("Figure_F_LR_TF_Core82_", group))
  save_hcc_panel(p4, stem, 16, 10)
  message("图 F 输出目录：", OUT_DIR)
  invisible(stem)
}

run_HCC_5cohort_figures <- function(root = Sys.getenv("SC_HCC5_ROOT", getwd())) {
  integration <- file.path(root, "HCC_integration")
  atlas_path <- Sys.getenv("SC_HCC5_ATLAS_RDS", file.path(integration, "HCC_5cohort_Harmony_atlas.rds"))
  labels_path <- Sys.getenv("SC_HCC5_LABELS_TSV", file.path(integration, "atlas_complete_annotation",
                                                            "tables", "09_cell_annotations.tsv.gz"))
  out <- Sys.getenv("SC_HCC5_OUT", file.path(integration, "Paper_Figures_A_to_G_5cohort"))
  stage <- toupper(trimws(Sys.getenv("SC_HCC5_STAGE", "ALL")))
  wanted <- if (stage == "ALL") LETTERS[1:7] else
    unique(trimws(strsplit(stage, ",", fixed = TRUE)[[1L]]))
  scope <- tolower(Sys.getenv("SC_HCC5_SCOPE", "pooled"))
  selected_cohort <- toupper(Sys.getenv("SC_HCC5_COHORT", ""))
  if (!length(wanted) || !all(wanted %in% c(LETTERS[1:7], "D_BG")) ||
      !scope %in% c("pooled", "cohorts", "both") ||
      (nzchar(selected_cohort) && !selected_cohort %in% HCC_COHORTS)) {
    stop("请核对 SC_HCC5_STAGE、SC_HCC5_SCOPE 和 SC_HCC5_COHORT。", call. = FALSE)
  }
  if (!file.exists(atlas_path)) stop("找不到整合 RDS：", atlas_path, call. = FALSE)
  if (!file.exists(labels_path)) stop("找不到全细胞注释文件：", labels_path, call. = FALSE)
  require_hcc_packages(c("Seurat", "Matrix", "ggplot2", "digest"))
  message("读取五队列整合对象：", normalizePath(atlas_path, winslash = "/"))
  atlas <- readRDS(atlas_path)
  meta <- atlas[[]]
  labels <- read_hcc_labels(labels_path, meta)
  meta$cell_type <- as.character(labels$cell_type)
  weak <- if ("prediction_needs_review" %in% names(labels)) {
    toupper(labels$prediction_needs_review) %in% c("TRUE", "T", "1")
  } else rep(FALSE, nrow(labels))
  use <- meta$cell_type %in% HCC_TYPES
  # 可选的敏感性分析只去掉补注释中已被标记为低支持的细胞。
  high_confidence <- identical(Sys.getenv("SC_HCC5_HIGH_CONFIDENCE", "0"), "1")
  if (high_confidence) use <- use & !weak
  md <- meta[use, , drop = FALSE]
  if (!setequal(unique(as.character(md$dataset)), HCC_COHORTS) ||
      !all(md$tissue %in% HCC_TISSUES) || anyNA(md$patient_key) || any(!nzchar(md$patient_key))) {
    stop("分析细胞应来自指定的五个队列，并具备完整的队列、患者和组织标签。")
  }
  if (anyDuplicated(unique(md[c("dataset", "patient_key")])$patient_key)) {
    stop("patient_key 在队列之间必须唯一。")
  }
  shared <- intersect(atlas@misc$shared_features, rownames(atlas[["RNA"]]))
  if (!length(shared)) stop("整合对象缺少五队列共有 RNA 基因信息。")
  md$cell_type <- factor(md$cell_type, levels = HCC_TYPES)
  atlas$hcc_cell_type <- factor(ifelse(use, meta$cell_type, NA_character_), levels = HCC_TYPES)
  atlas$hcc_scope_type <- paste(meta$dataset, atlas$hcc_cell_type, sep = "::")
  SeuratObject::Idents(atlas) <- "hcc_scope_type"
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  pooled_out <- file.path(out, "Pooled")
  dir.create(pooled_out, recursive = TRUE, showWarnings = FALSE)
  write_hcc_table(
    stats::aggregate(list(n_total = rep.int(1L, nrow(meta)), n_used = as.integer(use),
                          n_flagged = as.integer(weak), n_flagged_used = as.integer(weak & use)),
                     list(dataset = meta$dataset, tissue = meta$tissue, label = meta$cell_type), sum),
    file.path(out, "analysis_cell_inclusion.tsv")
  )
  write_hcc_table(data.frame(gene = shared), file.path(out, "analysis_shared_genes.tsv"))
  writeLines(capture.output(sessionInfo()), file.path(out, "session_info.txt"))
  input_key <- digest::digest(list(
    file.info(c(atlas_path, labels_path))[, c("size", "mtime")],
    rows = rownames(md), conditions = md$tissue, patients = md$patient_key,
    types = as.character(md$cell_type), shared = shared, high_confidence = high_confidence
  ))
  core <- if (any(wanted %in% c("C", "D", "D_BG", "F"))) tryCatch(read_hcc_core(root), error = identity) else NULL
  if (is.character(core)) {
    write_hcc_table(data.frame(gene = core, shared = core %in% toupper(shared)),
                     file.path(out, "core82_gene_coverage.tsv"))
  }
  use_core <- function() {
    if (inherits(core, "error")) stop(conditionMessage(core), call. = FALSE)
    core
  }

  # 只读取当前任务需要的表达层。A、B 使用原有图谱及其 Harmony UMAP。
  counts <- if (any(wanted %in% c("C", "D_BG", "F"))) {
    SeuratObject::LayerData(atlas[["RNA"]], layer = "counts", features = shared, cells = rownames(md))
  } else NULL
  expr <- if (any(wanted %in% c("E", "F", "G"))) {
    SeuratObject::LayerData(atlas[["RNA"]], layer = "data", features = shared, cells = rownames(md))
  } else NULL
  get_D_zscore <- function() {
    genes <- use_core()
    available <- shared[toupper(shared) %in% genes]
    if (length(available) < 2L) stop("图 D 在共有 RNA 表达矩阵中匹配到的核心基因不足两个。")
    input <- SeuratObject::LayerData(atlas[["RNA"]], layer = "data", features = available, cells = rownames(md))
    result <- score_hcc_D_gsva_z(input)
    write_hcc_table(data.frame(gene = genes, shared = genes %in% toupper(available),
                              used = genes %in% toupper(result$genes)),
                    file.path(out, "D_GSVA_zscore_gene_coverage.tsv"))
    result
  }
  activity <- NULL
  get_activity <- function() {
    if (is.null(activity)) {
      genes <- use_core()
      key <- digest::digest(list(input_key, genes, 0.05, HCC_SEED, "sparse_positive_ranks_v1"))
      activity <<- tryCatch(score_hcc_D(counts, genes, file.path(out, paste0("D_AUCell_", key, ".rds"))),
                            error = identity)
    }
    if (inherits(activity, "error")) stop(conditionMessage(activity), call. = FALSE)
    activity
  }

  status_path <- file.path(out, "run_status.tsv")
  status <- if (file.exists(status_path)) {
    utils::read.delim(status_path, colClasses = "character", check.names = FALSE)
  } else data.frame(scope = character(), panel = character(), status = character(), details = character())
  run_panel <- function(scope, panel, work) {
    message("[", scope, "] 图 ", panel, " 开始")
    error <- tryCatch({ force(work); NULL }, error = conditionMessage)
    row <- data.frame(scope = scope, panel = panel, status = if (is.null(error)) "OK" else "FAILED",
                      details = if (is.null(error)) "" else gsub("[[:space:]]+", " ", error))
    status <<- rbind(status[!(status$scope == scope & status$panel == panel), , drop = FALSE], row)
    write_hcc_table(status, status_path)
    if (!is.null(error)) message("[", scope, "] 图 ", panel, "：", error)
    invisible(is.null(error))
  }

  cohorts <- if (nzchar(selected_cohort)) selected_cohort else HCC_COHORTS
  plot_scopes <- c(if (scope %in% c("pooled", "both")) "Pooled",
                   if (scope %in% c("cohorts", "both")) cohorts)
  # C、D_BG、F 永远在合并图谱上运行，即使另选了逐队列的绘图范围。
  pooled_panels <- c("C", "D", "D_BG", "F")
  if (any(wanted %in% pooled_panels)) plot_scopes <- unique(c("Pooled", plot_scopes))
  for (ds in plot_scopes) {
    pooled <- identical(ds, "Pooled")
    x <- if (pooled) md else md[md$dataset == ds, , drop = FALSE]
    here <- if (pooled) pooled_out else file.path(out, "Cohorts", ds)
    if (pooled && scope == "cohorts") {
      panels <- intersect(wanted, pooled_panels)
    } else panels <- if (pooled) wanted else setdiff(wanted, pooled_panels)
    if (!length(panels)) next
    dir.create(here, recursive = TRUE, showWarnings = FALSE)
    if ("A" %in% panels) run_panel(ds, "A", plot_hcc_A(atlas, x, here, ds))
    if ("B" %in% panels) run_panel(ds, "B", plot_hcc_B(atlas, x, shared, here))
    if ("C" %in% panels) run_panel(ds, "C", plot_hcc_C(counts, x, use_core(), here))
    if ("D" %in% panels) run_panel(ds, "D", plot_hcc_D(atlas, x, get_D_zscore(), here))
    if ("D_BG" %in% panels) run_panel(ds, "D_BG",
      plot_hcc_D_background(counts, x, use_core(), get_activity(), here, input_key))
    if (any(panels %in% c("E", "G"))) {
      cc <- tryCatch(load_hcc_cellchat(expr, x, here, input_key), error = identity)
      if ("E" %in% panels) run_panel(ds, "E", {
        if (inherits(cc, "error")) stop(conditionMessage(cc), call. = FALSE)
        plot_cellchat_E(cc, here)
      })
      if ("G" %in% panels) run_panel(ds, "G", {
        if (inherits(cc, "error")) stop(conditionMessage(cc), call. = FALSE)
        plot_cellchat_G(cc, here)
      })
      rm(cc)
      invisible(gc())
    }
    if ("F" %in% panels) {
      run_panel(ds, "F", {
        patient_scores <- file.path(here, "D_AUCell_patient_medians.tsv")
        if (!file.exists(patient_scores) || "D" %in% panels) {
          write_hcc_D_patient_medians(x, get_activity(), patient_scores)
        }
        receiver <- plot_hcc_D_receiver_scores(patient_scores, x, here)
        run_primary_tumor_F(counts, expr, x, root, here, use_core(), receiver, input_key)
      })
    }
  }
  message("图 A-G 结果目录：", normalizePath(out, winslash = "/"))
  invisible(status)
}

if (isTRUE(getOption("hcc5.figures.autorun", TRUE))) run_HCC_5cohort_figures()
