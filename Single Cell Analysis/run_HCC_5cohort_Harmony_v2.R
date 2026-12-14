# Version 2: GSE156625 patient_tumorsection mapping.
message("HCC Harmony v2 loaded (GSE156625 patient_tumorsection mapping).")

# 五个 HCC 单细胞队列：逐样本质控，合并 RNA 计数，使用 Harmony 校正 PCA。
# 输入为含五个 GSE 子目录的上一级目录，以及逐 GSM 的配对清单。
# 用法：Rscript run_HCC_5cohort_Harmony.R <data_root> <manifest.tsv> <out_dir> [stage]
# RStudio：将工作目录设为五个 GSE 文件夹所在的上一级；可整段运行，
# 或 source() 载入脚本后调用 main_interactive()。
# stage：all（默认）、prepare、prepare:GSE149614 等、integrate。
# 各队列的检查点使导入和整合可以分开运行；只用清单中已确认的肿瘤及配对癌旁样本。
# 最终交付一个 Seurat RDS，质控和基因覆盖记录也写入对象的 misc 槽。

options(Seurat.object.assay.version = "v5", stringsAsFactors = FALSE)
if (.Platform$OS.type == "windows") {
  suppressWarnings(invisible(Sys.setlocale("LC_CTYPE", "English_United States.utf8")))
}
COHORTS <- c("GSE149614", "GSE326201", "GSE242889", "GSE156625", "GSE282701")
TISSUES <- c("Adjacent_non_tumor", "Tumor")
MIN_GENES <- 200L
MAX_GENES <- 7500L
MAX_MT <- 20
MIN_CELLS_DOUBLET <- 100L
SEED <- 20261208L
N_PCS <- 30L
N_HVG <- 3000L

# 文件可保留为 GEO 下载的 gzip 格式，也可解压。只自动合并同一路径下的压缩和解压版本。
open_text <- function(path) {
  if (endsWith(path, ".gz")) gzfile(path, "rt") else file(path, "rt")
}

pick_file <- function(files, pattern, label, optional = FALSE) {
  hit <- unique(files[grepl(pattern, basename(files), perl = TRUE, ignore.case = TRUE)])
  if (!length(hit) && optional) return(NULL)
  gz <- grepl("\\.gz$", hit, ignore.case = TRUE)
  if (length(hit) == 2L && sum(gz) == 1L &&
      identical(sub("\\.gz$", "", hit[gz], ignore.case = TRUE), hit[!gz])) {
    message(label, " 同时有压缩版和解压版，读取 ", basename(hit[gz]), "。")
    return(hit[gz])
  }
  if (length(hit) != 1L) {
    stop("应找到一个 ", label, "，实际为 ", length(hit), "：", paste(hit, collapse = "; "))
  }
  hit
}

read_tab <- function(path, header = TRUE, col_classes = NA) {
  con <- open_text(path)
  on.exit(close(con))
  utils::read.delim(con, header = header, sep = "\t", quote = "", comment.char = "",
                    check.names = FALSE, colClasses = col_classes)
}

read_mtx <- function(path) {
  con <- open_text(path)
  on.exit(close(con))
  Matrix::drop0(methods::as(Matrix::readMM(con), "CsparseMatrix"))
}

# 以规范化后的基因符号对齐五个参考基因组注释；同名行合并计数，并保留重复基因的检查记录。
standardize_genes <- function(mat, genes, label) {
  genes <- trimws(as.character(genes))
  genes <- gsub("[_|]", "-", genes)
  if (length(genes) != nrow(mat) || anyNA(genes) || any(!nzchar(genes))) {
    stop(label, " 的基因注释不完整或维度不匹配。")
  }
  if (any(!is.finite(mat@x)) || any(mat@x < 0) || any(mat@x != floor(mat@x))) {
    stop(label, " 的输入不是非负整数计数，请核对 GEO 文件。")
  }
  if (anyDuplicated(genes)) {
    unique_genes <- unique(genes)
    message(label, "：合并 ", length(genes) - length(unique_genes), " 个同名基因行。")
    projection <- Matrix::sparseMatrix(i = match(genes, unique_genes), j = seq_along(genes),
                                       x = 1, dims = c(length(unique_genes), length(genes)),
                                       dimnames = list(unique_genes, NULL))
    mat <- projection %*% mat
  } else {
    rownames(mat) <- genes
  }
  mat
}

# 只解包 GEO 样本归档到输出目录，输入目录可保持原样。拒绝含绝对路径或上级目录的成员。
unpack_tar <- function(path, dest) {
  if (file.exists(file.path(dest, ".unpacked"))) return(invisible(dest))
  entries <- utils::untar(path, list = TRUE, tar = "internal")
  entries <- gsub("\\\\", "/", entries)
  if (!length(entries) || any(grepl("^(?:/|[A-Za-z]:)|(?:^|/)\\.\\.(?:/|$)", entries, perl = TRUE))) {
    stop("归档路径无法安全识别：", path)
  }
  dir.create(dest, recursive = TRUE, showWarnings = FALSE)
  if (utils::untar(path, exdir = dest, tar = "internal") != 0L) stop("解包失败：", path)
  file.create(file.path(dest, ".unpacked"))
  invisible(dest)
}

sample_files <- function(folder, work, cohort) {
  files <- list.files(folder, recursive = TRUE, full.names = TRUE)
  # GSE242889 的系列 tar 内还有逐 GSM 归档；解到 GSM 目录可保留明确的样本来源。
  outer <- pick_file(files, paste0("^", cohort, "_RAW\\.tar(?:\\.gz)?$"),
                     paste(cohort, "系列归档"), optional = TRUE)
  count_pattern <- if (cohort == "GSE326201") "\\.h5$" else "\\.mtx(?:\\.gz)?$"
  if (!is.null(outer) && !any(grepl(count_pattern, files, ignore.case = TRUE))) {
    stage_dir <- unpack_tar(outer, file.path(work, "series"))
    cached <- list.files(stage_dir, recursive = TRUE, full.names = TRUE)
    # 原始目录中已有的逐样本文件优先；缓存只补没有的文件。
    # 同名副本可能来自 RAW.tar 的解包，不应使同一个 GSM 被算成两个候选。
    cached <- cached[!tolower(basename(cached)) %in% tolower(basename(files))]
    files <- c(files, cached)
  }
  files
}

paths_for_gsm <- function(files, row) {
  hit <- grepl(row$gsm, files, fixed = TRUE)
  if (any(hit)) return(files[hit])
  # 支持已经按样本名解开的 GSE242889 与 GSE282701 文件。
  token <- row$sample_id
  if (row$dataset == "GSE282701") {
    token <- sprintf("%03d%s", as.integer(sub("^P", "", row$patient_id)),
                     if (row$tissue == "Tumor") "T" else "P")
  }
  if (row$dataset %in% c("GSE242889", "GSE282701") && grepl("^[A-Za-z0-9]+$", token)) {
    return(files[grepl(paste0("(^|[/_.-])", token, "([/_.-]|$)"), files, ignore.case = TRUE)])
  }
  character()
}

read_sample <- function(files, row, work) {
  paths <- paths_for_gsm(files, row)
  if (row$dataset == "GSE326201") {
    h5 <- pick_file(paths, "\\.h5$", paste(row$gsm, "Cell Ranger H5"))
    mat <- Seurat::Read10X_h5(h5, use.names = TRUE, unique.features = FALSE)
    if (is.list(mat)) mat <- mat[["Gene Expression"]]
    if (is.null(mat)) stop(row$gsm, " 缺少 Gene Expression 矩阵。")
    return(standardize_genes(mat, rownames(mat), row$gsm))
  }
  if (!any(grepl("\\.mtx(?:\\.gz)?$", paths))) {
    inner <- pick_file(paths, "\\.tar(?:\\.gz)?$", paste(row$gsm, "样本归档"))
    sample_dir <- unpack_tar(inner, file.path(work, row$gsm))
    paths <- list.files(sample_dir, recursive = TRUE, full.names = TRUE)
  }
  matrix_path <- pick_file(paths, "matrix\\.mtx(?:\\.gz)?$", paste(row$gsm, "矩阵"))
  genes_path <- pick_file(paths, "(?:genes|features)\\.tsv(?:\\.gz)?$", paste(row$gsm, "基因"))
  barcode_path <- pick_file(paths, "barcodes\\.tsv(?:\\.gz)?$", paste(row$gsm, "条码"))
  mat <- read_mtx(matrix_path)
  genes <- read_tab(genes_path, FALSE, "character")
  barcodes <- read_tab(barcode_path, FALSE, "character")[[1L]]
  if (length(barcodes) != ncol(mat) || nrow(genes) != nrow(mat)) stop(row$gsm, " 文件维度不匹配。")
  colnames(mat) <- barcodes
  if (ncol(genes) >= 3L && "Gene Expression" %in% genes[[3L]]) {
    rna <- genes[[3L]] == "Gene Expression"
    mat <- mat[rna, , drop = FALSE]
    genes <- genes[rna, , drop = FALSE]
  }
  standardize_genes(mat, genes[[min(2L, ncol(genes))]], row$gsm)
}

# 沿用本项目的 GSE149614 分块读取思路，先从元数据选出配对样本细胞，再读对应列。
read_149614 <- function(files, spec) {
  count_file <- pick_file(files, "^GSE149614_HCC\\.scRNAseq\\.S71915\\.count\\.txt(?:\\.gz)?$", "GSE149614 counts")
  meta_file <- pick_file(files, "^GSE149614_HCC\\.metadata\\.updated\\.txt(?:\\.gz)?$", "GSE149614 metadata")
  md <- read_tab(meta_file)
  stopifnot(all(c("Cell", "sample", "patient", "celltype") %in% names(md)), !anyDuplicated(md$Cell))
  con <- open_text(count_file)
  on.exit(close(con))
  cells <- strsplit(sub("^\\ufeff", "", readLines(con, n = 1L, warn = FALSE)), "\t", fixed = TRUE)[[1L]]
  if (anyDuplicated(cells)) stop("GSE149614 counts 表头存在重复条码。")
  metadata_idx <- match(cells, md$Cell)
  selected <- which(md$sample[metadata_idx] %in% spec$sample_id)
  if (!length(selected)) stop("GSE149614 没有匹配配对清单的细胞。")
  donor <- spec$patient_id[match(md$sample[metadata_idx[selected]], spec$sample_id)]
  stopifnot(identical(as.character(md$patient[metadata_idx[selected]]), donor))
  blocks <- genes <- list()
  repeat {
    lines <- readLines(con, n = 128L, warn = FALSE)
    if (!length(lines)) break
    block <- data.table::fread(text = paste(lines, collapse = "\n"), sep = "\t", header = FALSE,
                               select = c(1L, selected + 1L), quote = "",
                               colClasses = list(character = 1L), showProgress = FALSE)
    i <- length(blocks) + 1L
    genes[[i]] <- block[[1L]]
    block[[1L]] <- NULL
    blocks[[i]] <- Matrix::Matrix(as.matrix(block), sparse = TRUE)
  }
  mat <- do.call(rbind, blocks)
  colnames(mat) <- cells[selected]
  list(counts = standardize_genes(mat, unlist(genes, use.names = FALSE), "GSE149614"),
       sample_id = as.character(md$sample[metadata_idx[selected]]),
       published_type = as.character(md$celltype[metadata_idx[selected]]))
}

# 从作者 h5ad 只读 obs 元数据。兼容常见的 categorical 编码，不使用 h5ad 的 X 作为原始计数。
read_obs <- function(path, work) {
  if (endsWith(path, ".gz")) {
    h5 <- file.path(work, "GSE156625_HCCscanpyobj.h5ad")
    if (!file.exists(h5)) {
      R.utils::gunzip(path, destname = h5, remove = FALSE)
    }
  } else {
    h5 <- path
  }
  file <- hdf5r::H5File$new(h5, mode = "r")
  on.exit(file$close_all())
  obs <- file[["obs"]]
  decode_categories <- function(codes, levels) {
    indices <- as.integer(codes) + 1L
    indices[indices < 1L] <- NA_integer_
    levels[indices]
  }
  if (inherits(obs, "H5D")) {
    fields <- as.data.frame(obs$read(), check.names = FALSE)
    if (file$exists("uns")) {
      uns <- file[["uns"]]
      for (key in names(fields)) {
        levels_key <- paste0(key, "_categories")
        if (uns$exists(levels_key)) {
          fields[[key]] <- decode_categories(fields[[key]], uns[[levels_key]]$read())
        }
      }
    }
    return(fields)
  }
  field_names <- obs$ls(recursive = FALSE)$name
  old_levels <- if ("__categories" %in% field_names) obs[["__categories"]] else NULL
  fields <- lapply(setdiff(field_names, "__categories"), function(key) {
    x <- obs[[key]]
    if (inherits(x, "H5Group") && x$exists("codes") && x$exists("categories")) {
      return(decode_categories(x[["codes"]]$read(), x[["categories"]]$read()))
    }
    if (!inherits(x, "H5D")) return(NULL)
    value <- x$read()
    if (!is.null(old_levels) && old_levels$exists(key)) {
      value <- decode_categories(value, old_levels[[key]]$read())
    }
    value
  })
  names(fields) <- setdiff(field_names, "__categories")
  Filter(Negate(is.null), fields)
}

# 在读取大型计数矩阵前验证作者注释覆盖清单内的每一个样本。
read_156625_map <- function(files, work, spec) {
  ids <- spec$sample_id
  key <- pick_file(files, "^GSE156625_barcode_sample\\.tsv(?:\\.gz)?$", "GSE156625 映射表", optional = TRUE)
  if (!is.null(key)) {
    obs <- read_tab(key, col_classes = "character")
    stopifnot(all(c("barcode", "sample_id") %in% names(obs)))
    map <- obs[, c("barcode", "sample_id")]
  } else {
    h5ad <- pick_file(files, "^GSE156625_HCCscanpyobj\\.h5ad(?:\\.gz)?$", "GSE156625 作者的成人 h5ad",
                      optional = TRUE)
    if (is.null(h5ad)) {
      stop("GSE156625 需要细胞到 MUX 样本的注释。请补充 GSE156625_HCCscanpyobj.h5ad.gz，",
           "或提供经核对的 GSE156625_barcode_sample.tsv（barcode、sample_id 两列）。")
    }
    obs <- read_obs(h5ad, work)
    values <- Filter(is.character, lapply(obs, function(x) if (is.factor(x)) as.character(x) else x))
    barcode_pattern <- "[ACGT]{14,}-[0-9]+"
    mux_pattern <- "MUX[0-9]+"
    bar_field <- vapply(values, function(x) sum(grepl(barcode_pattern, x)), integer(1L))
    sample_values <- lapply(values, function(x) {
      x <- toupper(x)
      ifelse(grepl(mux_pattern, x), sub(".*?(MUX[0-9]+).*", "\\1", x, perl = TRUE),
             NA_character_)
    })
    sample_field <- vapply(sample_values, function(x) length(intersect(x, ids)), integer(1L))
    if (all(c("patient_tumorsection", "patientno", "NormalvsTumor") %in% names(obs))) {
      # 作者 h5ad 的分区标签例：P1_N、P1_T1、P11_T2_T3、P15_T4T5。
      # 清单的 region 来自 GEO GSM，合并分区以 Tumor_Section_2_and_3 等记录。
      tumor <- spec$tissue == "Tumor"
      region <- spec$region[tumor]
      if (length(region) != sum(tumor) ||
          !all(grepl("^Tumor_Section_[0-9]+(_and_[0-9]+)?$", region))) {
        stop("GSE156625 清单的肿瘤分区无法对应作者注释。")
      }
      section <- rep("N", nrow(spec))
      section[tumor] <- paste0("T", sub("_and_", "T", sub("^Tumor_Section_", "", region)))
      manifest_key <- paste0(spec$patient_id, section)
      if (anyDuplicated(manifest_key)) stop("GSE156625 清单出现重复的患者与组织分区组合。")
      obs_key <- gsub("_", "", as.character(obs[["patient_tumorsection"]]), fixed = TRUE)
      row <- match(obs_key, manifest_key)
      matched <- !is.na(row)
      tissue <- ifelse(tumor, "T", "N")
      if (!identical(as.character(obs[["patientno"]][matched]), spec$patient_id[row[matched]]) ||
          !identical(as.character(obs[["NormalvsTumor"]][matched]), tissue[row[matched]])) {
        stop("GSE156625 的患者或肿瘤/癌旁标签与分区映射不一致。")
      }
      sample_values[["patient_tumorsection"]] <- ids[row]
      sample_field["patient_tumorsection"] <- length(unique(row[matched]))
    }
    if (!length(values) || max(bar_field) == 0L || max(sample_field) < length(ids)) {
      obs_summary <- vapply(seq_along(obs), function(i) {
        x <- unique(as.character(obs[[i]]))
        paste0(names(obs)[[i]], " (", length(x), ") ", paste(head(x, 4L), collapse = " / "))
      }, character(1L))
      stop("GSE156625 作者注释无法完整对应配对清单中的 MUX 样本。\n",
           "h5ad obs 字段及示例值：\n", paste(obs_summary, collapse = "\n"), "\n",
           "如已有经核对的条码映射，可放入 GSE156625_barcode_sample.tsv（barcode、sample_id 两列）。",
           call. = FALSE)
    }
    barcode_key <- names(values)[[which.max(bar_field)]]
    sample_key <- names(sample_field)[[which.max(sample_field)]]
    barcode <- values[[barcode_key]]
    map <- data.frame(
      barcode = ifelse(grepl(barcode_pattern, barcode),
                       sub(".*?([ACGT]{14,}-[0-9]+).*", "\\1", barcode, perl = TRUE), NA_character_),
      sample_id = sample_values[[sample_key]]
    )
    message("GSE156625 作者注释字段：", barcode_key, "（条码），", sample_key, "（样本）。")
  }
  map <- unique(map[!is.na(map$barcode) & nzchar(map$barcode) & map$sample_id %in% ids, ])
  if (anyDuplicated(map$barcode) || !setequal(map$sample_id, ids)) {
    stop("GSE156625 条码映射有冲突，或没有完整覆盖配对清单中的 MUX 样本。")
  }
  message("GSE156625：已核对 ", length(ids), " 个样本的 ", nrow(map), " 个注释条码。")
  map
}

# 官方 MTX 对应全部条码（四千多万列，绝大部分没有计数），只读取非空列的条码。
read_selected_barcodes <- function(path, selected, expected) {
  con <- open_text(path)
  on.exit(close(con))
  out <- character(length(selected))
  offset <- 0L
  repeat {
    block <- readLines(con, n = 250000L, warn = FALSE)
    if (!length(block)) break
    a <- findInterval(offset, selected)
    b <- findInterval(offset + length(block), selected)
    if (b > a) {
      idx <- seq.int(a + 1L, b)
      out[idx] <- sub("\t.*$", "", block[selected[idx] - offset])
    }
    offset <- offset + length(block)
  }
  if (offset != expected || any(!nzchar(out))) stop("GSE156625 条码文件与矩阵列数不一致。")
  out
}

read_156625 <- function(files, work, spec) {
  map <- read_156625_map(files, work, spec)
  matrix_path <- pick_file(files, "^GSE156625_HCCmatrix\\.mtx(?:\\.gz)?$", "GSE156625 成人矩阵")
  barcode_file <- pick_file(files, "^GSE156625_HCCbarcodes\\.tsv(?:\\.gz)?$", "GSE156625 成人条码")
  gene_file <- pick_file(files, "^GSE156625_HCCgenes\\.tsv(?:\\.gz)?$", "GSE156625 成人基因")
  mat <- read_mtx(matrix_path)
  occupied <- which(diff(mat@p) > 0L)
  barcode <- read_selected_barcodes(barcode_file, occupied, ncol(mat))
  stopifnot(!anyDuplicated(barcode))
  mapped <- match(barcode, map$barcode)
  keep <- which(!is.na(mapped))
  sample <- map$sample_id[mapped[keep]]
  if (!setequal(sample, spec$sample_id)) {
    stop("GSE156625 原矩阵与注释的条码不能匹配到全部 MUX 样本：",
         paste(setdiff(spec$sample_id, sample), collapse = ", "))
  }
  message("GSE156625：使用 ", length(keep), "/", length(occupied), " 个非空且有配对样本标签的细胞。")
  mat <- mat[, occupied[keep], drop = FALSE]
  colnames(mat) <- barcode[keep]
  genes <- read_tab(gene_file, FALSE, "character")
  list(counts = standardize_genes(mat, genes[[2L]], "GSE156625"), sample_id = sample)
}

# 有些队列的同一患者有多个肿瘤区域。每个 GSM 独立做 QC，患者与组织标签另保留。
qc_sample <- function(mat, row, remove_doublets, published = rep(NA_character_, ncol(mat))) {
  barcodes <- colnames(mat)
  stopifnot(length(barcodes) == ncol(mat), !anyDuplicated(barcodes), length(published) == ncol(mat))
  stopifnot(any(grepl("^MT-", rownames(mat))))
  total <- Matrix::colSums(mat)
  detected <- Matrix::colSums(mat > 0)
  percent_mt <- 100 * Matrix::colSums(mat[grepl("^MT-", rownames(mat)), , drop = FALSE]) / pmax(total, 1)
  basic <- which(detected >= MIN_GENES & detected <= MAX_GENES & percent_mt < MAX_MT & total > 0)
  mat <- mat[, basic, drop = FALSE]
  doublet <- rep(FALSE, length(basic))
  dbl_status <- "disabled"
  if (remove_doublets && ncol(mat) >= MIN_CELLS_DOUBLET) {
    set.seed(SEED)
    sce <- SingleCellExperiment::SingleCellExperiment(assays = list(counts = mat))
    sce <- scDblFinder::scDblFinder(sce, BPPARAM = BiocParallel::SerialParam(), verbose = FALSE)
    doublet <- SummarizedExperiment::colData(sce)$scDblFinder.class == "doublet"
    dbl_status <- "run"
  } else if (remove_doublets) {
    dbl_status <- "skipped_low_cells"
  }
  keep <- basic[!doublet]
  mat <- mat[, !doublet, drop = FALSE]
  cell_id <- paste(row$gsm, barcodes[keep], sep = "_")
  colnames(mat) <- cell_id
  meta <- row[rep(1L, length(keep)), , drop = FALSE]
  rownames(meta) <- cell_id
  meta$cell_barcode <- barcodes[keep]
  meta$published_type <- published[keep]
  meta$percent.mt <- percent_mt[keep]
  # GEO 记录描述 GSE282701 的文库做过统一测序深度处理，单列标记便于差异分析敏感性检查。
  provenance <- if (row$dataset == "GSE282701") "GEO_depth_harmonized_counts" else "GEO_count_matrix"
  meta$count_provenance <- rep(provenance, length(keep))
  qc <- cbind(row, n_input = length(barcodes), n_basic_qc = length(basic),
              n_doublet = sum(doublet), n_retained = length(keep), doublet_status = dbl_status)
  list(counts = mat, meta = meta, qc = qc)
}

# 按基因名对齐稀疏矩阵后合并，原始计数保留在 RNA 层。
combine_counts <- function(items) {
  features <- unique(unlist(lapply(items, function(x) rownames(x$counts)), use.names = FALSE))
  chunks <- lapply(items, function(x) {
    m <- x$counts
    if (identical(rownames(m), features)) return(m)
    projection <- Matrix::sparseMatrix(i = match(rownames(m), features), j = seq_len(nrow(m)),
                                       x = 1, dims = c(length(features), nrow(m)),
                                       dimnames = list(features, NULL))
    projection %*% m
  })
  list(counts = do.call(cbind, chunks), meta = do.call(rbind, lapply(items, "[[", "meta")))
}

prepare_cohort <- function(cohort, root, spec, out, remove_doublets) {
  folder <- file.path(root, cohort)
  if (!dir.exists(folder)) stop("找不到数据目录：", folder)
  work <- file.path(out, "unpacked", cohort)
  dir.create(work, recursive = TRUE, showWarnings = FALSE)
  files <- sample_files(folder, work, cohort)
  bundle <- switch(cohort, GSE149614 = read_149614(files, spec),
                   GSE156625 = read_156625(files, work, spec), NULL)
  items <- lapply(seq_len(nrow(spec)), function(i) {
    row <- spec[i, , drop = FALSE]
    message(cohort, "  QC：", row$gsm, " / ", row$sample_id)
    if (is.null(bundle)) return(qc_sample(read_sample(files, row, work), row, remove_doublets))
    idx <- which(bundle$sample_id == row$sample_id)
    if (!length(idx)) stop(row$gsm, " 缺少有注释的输入细胞。")
    label <- if (is.null(bundle$published_type)) rep(NA_character_, length(idx)) else bundle$published_type[idx]
    qc_sample(bundle$counts[, idx, drop = FALSE], row, remove_doublets, label)
  })
  cohort_qc <- do.call(rbind, lapply(items, "[[", "qc"))
  items <- Filter(function(x) nrow(x$meta) > 0L, items)
  if (!length(items)) stop(cohort, " 没有通过质控的细胞。")
  common_features <- Reduce(intersect, lapply(items, function(x) rownames(x$counts)))
  merged <- combine_counts(items)
  saveRDS(c(merged, list(qc = cohort_qc, common_features = common_features)),
          file.path(out, "checkpoints", paste0(cohort, "_QC.rds")))
}

integrate_cohorts <- function(spec, out) {
  checkpoints <- file.path(out, "checkpoints", paste0(COHORTS, "_QC.rds"))
  if (any(!file.exists(checkpoints))) stop("缺少检查点：", paste(checkpoints[!file.exists(checkpoints)], collapse = ", "))
  items <- lapply(checkpoints, readRDS)
  qc <- do.call(rbind, lapply(items, "[[", "qc"))
  if (!setequal(qc$gsm, spec$gsm) || anyDuplicated(qc$gsm)) stop("检查点的 GSM 与当前配对清单不一致。")
  labeled <- c("gsm", "dataset", "patient_key", "tissue")
  for (column in labeled) {
    if (!identical(as.character(qc[[column]]), as.character(spec[[column]][match(qc$gsm, spec$gsm)]))) {
      stop("检查点的标签已过期，请重新 prepare：", column)
    }
  }
  shared <- Reduce(intersect, lapply(items, "[[", "common_features"))
  if (length(shared) < 500L) stop("五个队列共享基因太少，请核对基因注释版本。")

  # 每个队列独立选 HVG，再按出现队列数和平均排名选取共同特征，降低大样本队列主导 PCA 的风险。
  var_list <- lapply(items, function(x) {
    tmp <- Seurat::CreateSeuratObject(x$counts[shared, , drop = FALSE])
    tmp <- Seurat::FindVariableFeatures(tmp, selection.method = "vst", nfeatures = N_HVG, verbose = FALSE)
    v <- Seurat::VariableFeatures(tmp)
    data.frame(gene = v, rank = seq_along(v))
  })
  vr <- data.table::rbindlist(var_list)[, list(n_cohorts = .N, mean_rank = mean(rank)), by = gene]
  data.table::setorder(vr, -n_cohorts, mean_rank, gene)
  features <- head(vr$gene, N_HVG)

  x <- combine_counts(items)
  rm(items)
  gc(verbose = FALSE)
  stopifnot(identical(colnames(x$counts), rownames(x$meta)), !anyDuplicated(rownames(x$meta)))
  atlas <- Seurat::CreateSeuratObject(counts = x$counts, meta.data = x$meta, assay = "RNA",
                                      project = "HCC_5cohort", min.cells = 0, min.features = 0)
  rm(x)
  gc(verbose = FALSE)
  atlas$tissue <- factor(atlas$tissue, levels = TISSUES)
  pair <- as.data.frame.matrix(table(atlas$patient_key, atlas$tissue))
  pair$patient_key <- rownames(pair)
  pair$both_tissues_retained <- rowSums(pair[, TISSUES] > 0) == 2L

  # Harmony 仅校正队列来源的 PCA 坐标，组织条件和患者标签用于比较与分层。
  atlas <- Seurat::NormalizeData(atlas, verbose = FALSE)
  Seurat::VariableFeatures(atlas) <- features
  atlas <- Seurat::ScaleData(atlas, features = features, verbose = FALSE)
  set.seed(SEED)
  atlas <- Seurat::RunPCA(atlas, features = features, npcs = N_PCS, verbose = FALSE)
  dims <- seq_len(ncol(Seurat::Embeddings(atlas, "pca")))
  atlas <- harmony::RunHarmony(atlas, group.by.vars = "dataset",
                               reduction.use = "pca", dims.use = dims,
                               reduction.save = "harmony", project.dim = FALSE)
  atlas <- Seurat::FindNeighbors(atlas, reduction = "harmony", dims = dims, verbose = FALSE)
  atlas <- Seurat::FindClusters(atlas, resolution = 0.5, random.seed = SEED, verbose = FALSE)
  atlas <- Seurat::RunUMAP(atlas, reduction = "harmony", dims = dims, seed.use = SEED,
                           reduction.name = "umap.harmony", reduction.key = "hUMAP_", verbose = FALSE)
  # 把审计信息放进最终对象。清除仅供 PCA 拟合使用的稠密缩放层，减少 RDS 体积；
  # RNA counts/data、PCA 和 Harmony 嵌入均保留，仍可用于后续打分、再聚类和差异分析。
  atlas@misc$sample_qc <- qc
  atlas@misc$patient_tissue_counts <- pair
  atlas@misc$shared_features <- shared
  atlas@misc$hvg_across_cohorts <- as.data.frame(vr)
  atlas@misc$manifest <- spec
  atlas@misc$session_info <- capture.output(sessionInfo())
  SeuratObject::LayerData(atlas[["RNA"]], layer = "scale.data") <- NULL
  target <- file.path(out, "HCC_5cohort_Harmony_atlas.rds")
  saveRDS(atlas, target)
  message("已生成：", target)
}

main <- function(args) {
  if (length(args) < 3L || length(args) > 4L) {
    stop("用法：Rscript run_HCC_5cohort_Harmony.R <data_root> <manifest.tsv> <out_dir> [stage]")
  }
  root <- args[1L]
  out <- args[3L]
  stage <- if (length(args) == 4L) args[4L] else "all"
  stopifnot(stage %in% c("all", "prepare", "integrate", paste0("prepare:", COHORTS)))
  remove_doublets <- Sys.getenv("HCC_REMOVE_DOUBLETS", "1") == "1"
  prepare <- if (startsWith(stage, "prepare:")) sub("^prepare:", "", stage) else COHORTS
  packages <- c("Matrix", "data.table", "Seurat", "SeuratObject", "harmony")
  if (stage != "integrate" && any(prepare %in% c("GSE156625", "GSE326201"))) packages <- c(packages, "hdf5r")
  if (stage != "integrate" && "GSE156625" %in% prepare) packages <- c(packages, "R.utils")
  if (stage != "integrate" && remove_doublets) {
    packages <- c(packages, "scDblFinder", "SingleCellExperiment", "SummarizedExperiment", "BiocParallel")
  }
  missing <- packages[!vapply(packages, requireNamespace, logical(1L), quietly = TRUE)]
  if (length(missing)) stop("缺少 R 包：", paste(missing, collapse = ", "))
  if (utils::packageVersion("Seurat") < "5.0.0") stop("需要 Seurat 5。")
  manifest <- read_tab(args[2L], col_classes = "character")
  fields <- c("dataset", "patient_id", "patient_key", "gsm", "sample_id", "tissue")
  if (!all(fields %in% names(manifest))) stop("清单缺少必要字段：", paste(setdiff(fields, names(manifest)), collapse = ", "))
  if (anyNA(manifest[, fields]) || any(!nzchar(as.matrix(manifest[, fields]))) ||
      anyDuplicated(manifest$gsm) || !setequal(manifest$dataset, COHORTS) ||
      !all(manifest$tissue %in% TISSUES) ||
      !all(manifest$patient_key == paste(manifest$dataset, manifest$patient_id, sep = "_")) ||
      any(rowSums(table(manifest$patient_key, manifest$tissue) > 0) != 2L)) {
    stop("请使用已核对的五队列清单，同一患者必须有肿瘤和癌旁样本；所有 GSM 必须唯一。")
  }
  dir.create(file.path(out, "checkpoints"), recursive = TRUE, showWarnings = FALSE)
  if (stage != "integrate") {
    for (cohort in prepare) prepare_cohort(cohort, root, manifest[manifest$dataset == cohort, ], out, remove_doublets)
  }
  if (stage %in% c("all", "integrate")) integrate_cohorts(manifest, out)
}

# RStudio 控制台直接执行脚本时没有命令行参数，使用当前目录中的已核对清单。
# source() 只载入函数；显式调用 main_interactive() 才启动，便于修改阶段或数据路径。
main_interactive <- function(root = getwd(), stage = "all") {
  manifest_path <- file.path(root, "HCC_5_cohorts_paired_GSM_manifest_GSE282701.tsv")
  absent <- COHORTS[!dir.exists(file.path(root, COHORTS))]
  if (length(absent) || !file.exists(manifest_path)) {
    stop(
      "当前分析目录：", root, "\n",
      if (length(absent)) paste0("缺少队列文件夹：", paste(absent, collapse = ", "), "\n") else "",
      if (!file.exists(manifest_path)) paste0("找不到配对清单：", basename(manifest_path), "\n") else "",
      "请把工作目录设为五个 GSE 文件夹与配对清单所在的同一级目录，再调用 main_interactive()。",
      call. = FALSE
    )
  }
  main(c(root, manifest_path, file.path(root, "HCC_integration"), stage))
}

if (sys.nframe() == 0L) {
  hcc_args <- commandArgs(trailingOnly = TRUE)
  if (interactive() && !length(hcc_args)) {
    main_interactive()
  } else {
    main(hcc_args)
  }
}
