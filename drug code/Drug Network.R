# ==============================================================================
# 82个核心自噬相关基因药物分析：两个最终结果图
#
# 本文件严格沿用“Drug Network 修改1111.R”的数据来源、数据清洗、相关分析、
# 多重检验、药物筛选及网络图/桑基图绘图逻辑。
# 唯一的分析内容替换：将原Hallmark通路注释改为最终确定的16条KEGG通路。
#
# 输出图：
#   01_AllGene_StrictDrug_Network.pdf
#   02_4layer_Sankey_Gene_Drug_Target_16KEGG.pdf
# ==============================================================================

rm(list = ls())
gc()

# 加载原代码使用的R包
library(readxl)
library(dplyr)
library(tidyr)
library(ggplot2)
library(ggpubr)
library(stringr)
library(tidygraph)
library(ggraph)
library(igraph)
library(tibble)
library(ggalluvial)
library(clusterProfiler)
library(org.Hs.eg.db)

# ====================== 设置路径：与原代码完全一致 ======================
setwd("C:/Users/LOGIN/Desktop/耐药数据/DataFiles")

# ====================== 1. 读取并修复表达矩阵 ======================
expr_raw <- read.delim(
  "Cell_line_RMA_proc_basalExp.txt",
  header = TRUE, sep = "\t", check.names = FALSE
)

expr <- expr_raw %>%
  mutate(GeneSymbol = make.unique(as.character(expr_raw[, 1]))) %>%
  column_to_rownames("GeneSymbol") %>%
  dplyr::select(-1)

# ====================== 2. 读取细胞系注释（ID映射） ======================
cell_anno <- read_excel("Cell_Lines_Details.xlsx")

cell_map <- cell_anno %>%
  dplyr::select(`COSMIC identifier`, `Sample Name`) %>%
  mutate(
    expr_colname = paste0("DATA.", `COSMIC identifier`),
    CELL_LINE_NAME = str_squish(toupper(`Sample Name`))
  )

colnames(expr) <- cell_map$CELL_LINE_NAME[
  match(colnames(expr), cell_map$expr_colname)
]
expr <- expr[, !is.na(colnames(expr))]

# ====================== 3. 读取基因列表：与原代码完全一致 ======================
target_genes <- read.table(
  "./coregene.txt", header = FALSE, sep = "\t", stringsAsFactors = FALSE
)$V1
target_genes <- unique(target_genes)
target_genes <- target_genes[target_genes %in% rownames(expr)]

expr_sub <- expr[target_genes, , drop = FALSE] %>%
  t() %>%
  as.data.frame() %>%
  rownames_to_column("CellLine") %>%
  mutate(CellLine = str_squish(toupper(CellLine)))

# ====================== 4. 读取IC50药物数据 ======================
ic50 <- read_excel("GDSC2_fitted_dose_response_27Oct23.xlsx")
colnames(ic50)

keep_cols <- c(
  "CELL_LINE_NAME", "DRUG_NAME", "LN_IC50", "AUC", "RMSE", "Z_SCORE"
)
ic50_clean <- ic50[, keep_cols]

colnames(ic50_clean)[colnames(ic50_clean) == "CELL_LINE_NAME"] <- "CellLine"
colnames(ic50_clean)[colnames(ic50_clean) == "DRUG_NAME"] <- "Drug"
colnames(ic50_clean)[colnames(ic50_clean) == "LN_IC50"] <- "logIC50"

ic50_clean$CellLine <- str_squish(toupper(ic50_clean$CellLine))
ic50_clean <- ic50_clean[!is.na(ic50_clean$logIC50), ]
head(ic50_clean)

# ====================== 5. 合并数据 ======================
merged <- inner_join(ic50_clean, expr_sub, by = "CellLine") %>%
  filter(RMSE < 0.3, AUC > 0.5)

merged <- merged %>%
  mutate(
    across(all_of(target_genes), as.numeric),
    logIC50 = as.numeric(logIC50)
  )

# ====================== 6. 相关性分析 + FDR多重检验校正 ======================
cor_results <- list()

for (g in target_genes) {
  res <- merged %>%
    group_by(Drug) %>%
    filter(n() >= 5) %>%
    summarise(
      Gene = g,
      Cor = cor(.data[[g]], logIC50, use = "complete.obs"),
      P = cor.test(.data[[g]], logIC50)$p.value,
      .groups = "drop"
    )
  cor_results[[g]] <- res
}

all_cor <- bind_rows(cor_results)

all_cor <- all_cor %>%
  mutate(FDR = p.adjust(P, method = "fdr")) %>%
  filter(!is.na(Cor), !is.na(FDR))

# ====================== 药物严格筛选：与原代码完全一致 ======================
sig_cor <- all_cor %>%
  filter(
    FDR < 0.05,
    abs(Cor) >= 0.3
  ) %>%
  group_by(Gene) %>%
  slice_max(abs(Cor), n = 20) %>%
  ungroup()

write.csv(sig_cor, "Gene_All_Drug_Strict_FDR0.05.csv", row.names = FALSE)
network_data_filtered <- sig_cor

# ==============================================================================
# 图1：基因－药物敏感性网络
# 绘图代码、配色、布局和尺寸均沿用用户提供的原代码。
# ==============================================================================
edges <- network_data_filtered %>%
  mutate(
    from = Gene,
    to = Drug,
    Correlation = Cor,
    Pvalue = P
  ) %>%
  mutate(
    type = ifelse(
      Correlation < 0,
      "Negative (Sensitive)",
      "Positive (Resistant)"
    ),
    strength = abs(Correlation)
  )

all_nodes <- unique(c(edges$from, edges$to))
nodes <- data.frame(
  name = as.character(all_nodes),
  type = ifelse(all_nodes %in% target_genes, "Gene", "Drug"),
  stringsAsFactors = FALSE
)

g <- tbl_graph(nodes = nodes, edges = edges, directed = FALSE)

p_net <- ggraph(g, layout = "fr") +
  geom_edge_arc(
    aes(color = type, alpha = strength),
    strength = 0.3,
    width = 1.2
  ) +
  geom_node_point(
    aes(fill = type), shape = 21, size = 7,
    stroke = 1.5, color = "white"
  ) +
  geom_node_text(
    aes(label = name), repel = TRUE,
    size = 3.5, max.overlaps = 100
  ) +
  scale_edge_color_manual(
    values = c(
      "Negative (Sensitive)" = "#00A08A",
      "Positive (Resistant)" = "#F98400"
    ),
    name = "Correlation Type"
  ) +
  scale_alpha_continuous(
    range = c(0.4, 1),
    name = "Strength (|R|)"
  ) +
  scale_fill_manual(
    values = c("Gene" = "#E53935", "Drug" = "#2196F3"),
    name = "Node Type"
  ) +
  labs(
    title = "Gene-Drug Sensitivity Network",
    subtitle = "All genes | FDR<0.05, |R|>0.3 "
  ) +
  theme_void() +
  theme(
    plot.title = element_text(hjust = 0.5, size = 15, face = "bold"),
    plot.subtitle = element_text(hjust = 0.5),
    legend.position = "bottom",
    legend.box = "vertical"
  )

print(p_net)
ggsave(
  "01_AllGene_StrictDrug_Network.pdf",
  p_net, width = 14, height = 10, dpi = 300
)

# ====================== 保留原代码的数据整理逻辑 ======================
gene_drug_table <- sig_cor %>%
  mutate(
    Relationship = ifelse(Cor > 0, "Resistant", "Sensitive"),
    Cor = round(Cor, 3),
    FDR = round(FDR, 4)
  ) %>%
  dplyr::select(Gene, Drug, Cor, P, FDR, Relationship) %>%
  arrange(Gene, desc(abs(Cor)))

write.csv(
  gene_drug_table,
  "02_AllGene_Drug_Classify.csv",
  row.names = FALSE
)

# 保留原代码的药物适应症字典与标注流程；该字段不参与KEGG筛选。
drug_indication_dict <- list(
  LIHC = c(
    "Sorafenib", "Lenvatinib", "Regorafenib",
    "Cabozantinib", "Sunitinib", "Nintedanib"
  ),
  LUAD = c(
    "Erlotinib", "Gefitinib", "Osimertinib", "Crizotinib", "Ceritinib"
  ),
  BRCA = c("Tamoxifen", "Fulvestrant", "Palbociclib", "Ribociclib"),
  COAD = c("Cetuximab", "Irinotecan", "Oxaliplatin"),
  LAML = c("Venetoclax", "Ibrutinib", "Bortezomib", "Rituximab"),
  Pancancer = c(
    "Doxorubicin", "Paclitaxel", "Docetaxel", "Cisplatin", "Carboplatin"
  )
)

get_ind <- function(d) {
  for (ca in names(drug_indication_dict)) {
    if (any(str_detect(d, fixed(drug_indication_dict[[ca]], TRUE)))) {
      return(ca)
    }
  }
  return("Others")
}

gene_drug_clinical <- gene_drug_table %>%
  mutate(Indication = sapply(Drug, get_ind))

write.csv(
  gene_drug_clinical,
  "04_Gene_Drug_Indication_Info.csv",
  row.names = FALSE
)

# ==============================================================================
# 唯一替换部分：Hallmark改为最终确定的16条KEGG通路
# ==============================================================================

# 这16个KEGG ID为论文最终锁定结果，不再重新按显著性挑选其他通路。
fixed_16_kegg_ids <- c(
  "hsa04213", "hsa04137", "hsa05167", "hsa05131",
  "hsa05212", "hsa04621", "hsa05014", "hsa05010",
  "hsa05022", "hsa04068", "hsa04215", "hsa01524",
  "hsa05210", "hsa04140", "hsa04371", "hsa04210"
)

# KEGG靶点－通路对应表；除通路注释外，其他数据源均保持原代码不变。
kegg_membership_file <- paste0(
  "D:/codexworkplace/Project_06_自噬数据库论文修改完善/",
  "output/6.12_82gene_drug_20KEGG/tables/",
  "07_full_target_KEGG_membership.csv"
)

kegg_membership <- read.csv(
  kegg_membership_file,
  stringsAsFactors = FALSE,
  check.names = FALSE
) %>%
  filter(PathwayID %in% fixed_16_kegg_ids) %>%
  dplyr::select(Target, PathwayID, Pathway) %>%
  distinct() %>%
  filter(!is.na(Target), !is.na(PathwayID), !is.na(Pathway))

# 防止通路注释文件被替换后静默生成不同结果。
stopifnot(setequal(unique(kegg_membership$PathwayID), fixed_16_kegg_ids))

# DrugBank药物－靶点文件、字段和清洗方式均保持原代码不变。
drugbank <- read.delim(
  "drug_targets.txt",
  header = TRUE, sep = "\t", stringsAsFactors = FALSE
)

db_clean <- drugbank %>%
  dplyr::select(Drug = drug_name, Target = gene_name) %>%
  dplyr::distinct() %>%
  dplyr::filter(!is.na(Drug), !is.na(Target))

# Gene -> Drug -> Target：保持原代码的数据链。
gene_drug_target <- gene_drug_clinical %>%
  dplyr::left_join(db_clean, by = "Drug") %>%
  dplyr::filter(!is.na(Target))

# Target -> KEGG：仅在这里把Hallmark注释替换为固定16条KEGG。
gene_drug_target_pathway <- gene_drug_target %>%
  dplyr::left_join(
    kegg_membership,
    by = "Target"
  ) %>%
  dplyr::filter(!is.na(Pathway), PathwayID %in% fixed_16_kegg_ids)

write.csv(
  gene_drug_target_pathway,
  "07_Gene_Drug_Target_16KEGG_Full.csv",
  row.names = FALSE
)

# ==============================================================================
# 图2：Gene－Drug－Target－16 KEGG四层桑基图
# Top 10、并列项保留规则及ggsankey绘图参数沿用原代码。
# ==============================================================================
if (!requireNamespace("devtools", quietly = TRUE)) {
  install.packages("devtools")
}
if (!requireNamespace("ggsankey", quietly = TRUE)) {
  devtools::install_github("davidsjoberg/ggsankey")
}

library(ggsankey)
library(tidyverse)
library(RColorBrewer)

add_genes <- c("GPC3", "FBP1", "TP53", "CTNNB1")

sankey_dtp_original <- gene_drug_target_pathway %>%
  group_by(Gene) %>%
  slice_max(abs(Cor), n = 10) %>%
  ungroup() %>%
  dplyr::select(Gene, Drug, Target, Pathway, PathwayID)

sankey_dtp_extra <- gene_drug_target_pathway %>%
  filter(Gene %in% add_genes) %>%
  group_by(Gene) %>%
  slice_max(abs(Cor), n = 10) %>%
  ungroup() %>%
  dplyr::select(Gene, Drug, Target, Pathway, PathwayID)

sankey_dtp <- bind_rows(sankey_dtp_original, sankey_dtp_extra) %>%
  distinct()

write.csv(
  sankey_dtp,
  "08_Gene_Drug_Target_16KEGG_Sankey_Chains.csv",
  row.names = FALSE
)

set.seed(123)
sankey_data <- sankey_dtp %>%
  make_long(Gene, Drug, Target, Pathway)

sankey_data$x <- factor(
  sankey_data$x,
  levels = c("Gene", "Drug", "Target", "Pathway"),
  labels = c("Key Gene", "Drug", "Target Gene", "KEGG Pathway")
)

all_nodes <- unique(sankey_data$node)
gene_nodes <- unique(sankey_dtp$Gene)
drug_nodes <- unique(sankey_dtp$Drug)
target_nodes <- unique(sankey_dtp$Target)
path_nodes <- unique(sankey_dtp$Pathway)

gene_pal <- colorRampPalette(c("#FFFFE0", "#E67E22"))(length(gene_nodes))
names(gene_pal) <- gene_nodes

drug_pal <- colorRampPalette(c("#E6F0FF", "#2166AC"))(length(drug_nodes))
names(drug_pal) <- drug_nodes

target_pal <- colorRampPalette(c("#FFE8E8", "#B2182B"))(length(target_nodes))
names(target_pal) <- target_nodes

path_pal <- colorRampPalette(c("#E8F5E9", "#1A9850"))(length(path_nodes))
names(path_pal) <- path_nodes

all_colors <- c(gene_pal, drug_pal, target_pal, path_pal)

sankey_plot <- ggplot(
  sankey_data,
  aes(
    x = x,
    next_x = next_x,
    node = node,
    next_node = next_node,
    fill = factor(node)
  )
) +
  geom_sankey(
    width = 0.16,
    smooth = 5,
    space = 26,
    na.rm = TRUE,
    flow.alpha = 0.4
  ) +
  geom_sankey_text(
    aes(label = node),
    width = 0.2,
    space = 26,
    size = 3,
    hjust = 0.1
  ) +
  theme_sankey(base_size = 12) +
  scale_fill_manual(values = all_colors) +
  theme(
    plot.title = element_text(hjust = 0.5, size = 15, face = "bold"),
    plot.margin = unit(c(0.8, 0.8, 0.8, 0.8), "cm"),
    axis.text.x = element_text(size = 12, face = "bold"),
    panel.background = element_rect(fill = "white", colour = NA),
    plot.background = element_rect(fill = "white", colour = NA),
    legend.position = "none"
  ) +
  labs(title = "Gene-Drug-Target-KEGG Pathway Sankey Diagram")

print(sankey_plot)
ggsave(
  "02_4layer_Sankey_Gene_Drug_Target_16KEGG.pdf",
  sankey_plot,
  width = 22,
  height = 10,
  dpi = 300,
  device = cairo_pdf
)

cat("\n完成：仅生成两个最终图。\n")
cat("1. 01_AllGene_StrictDrug_Network.pdf\n")
cat("2. 02_4layer_Sankey_Gene_Drug_Target_16KEGG.pdf\n")
cat("除Hallmark替换为固定16条KEGG通路外，其他数据来源及统计流程保持不变。\n")
