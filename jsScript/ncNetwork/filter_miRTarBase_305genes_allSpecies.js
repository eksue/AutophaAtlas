/**
 * Script: filter_miRTarBase_305genes_allSpecies.js
 * 功能：
 *   1. 读取 305 基因列表，大小写不敏感匹配 Target Gene
 *   2. 从 miRTarBase JSON 中筛选所有物种
 *   3. 输出一个结果文件：result/all_species_305gene_matches.txt
 */

const fs = require("fs");
const path = require("path");
const axios = require("axios");

const REMOTE_JSON_URL = "https://tmliang.cn/pic/adi/json/miRTarBase_SE_WR.json";
const LOCAL_JSON = path.join(__dirname, "miRTarBase_SE_WR.json");
// const GENE_LIST_FILE = path.join(__dirname, "homogene.txt");
const GENE_LIST_FILE = "E:\\sleepdata\\睡眠调控基因收集整理\\sleepgene131.txt";

// const OUT_DIR = path.join(__dirname, "result");
const OUT_DIR = "E:\\sleepdata\\ncRNAdata";  // 或 "E:/sleepdata/ncRNAdata"
const OUT_FILE = path.join(OUT_DIR, "ncRNA_matched.txt");

// -------------------- Helper --------------------
function normalizeGene(gene) {
  if (!gene) return "";
  let g = String(gene).trim().replace(/^\uFEFF/, "");
  g = g.split(/[\s\t]/)[0];       // 若一行里多列，则取第一列
  g = g.toUpperCase();            // 大写统一
  g = g.replace(/[.,;]+$/, "");   // 去掉末尾符号
  return g;
}

function loadGeneList() {
  const raw = fs.readFileSync(GENE_LIST_FILE, "utf8");
  const list = raw.split(/\r?\n/).map(normalizeGene).filter(Boolean);
  return Array.from(new Set(list));
}

async function loadMiRTarBase() {
  try {
    const resp = await axios.get(REMOTE_JSON_URL, {
      responseType: "json",
      timeout: 12000
    });
    if (Array.isArray(resp.data)) {
      console.log("远程数据加载成功，记录数:", resp.data.length);
      return resp.data;
    }
  } catch (err) {
    console.warn("远程加载失败，使用本地文件:", err.message);
  }

  // fallback local
  const localData = JSON.parse(fs.readFileSync(LOCAL_JSON, "utf8"));
  console.log("本地数据加载成功，记录数:", localData.length);
  return localData;
}

// -------------------- Main --------------------
async function main() {
  if (!fs.existsSync(OUT_DIR)) fs.mkdirSync(OUT_DIR, { recursive: true });

  console.log("读取基因列表...");
  const geneList = loadGeneList();
  console.log("305 gene 正规化后数量:", geneList.length);

  const data = await loadMiRTarBase();

  // 为每条记录预处理 target gene + species
  data.forEach(item => {
    item.__TargetNorm = normalizeGene(item["Target Gene"]);
    item.__Species = item["Species (Target Gene)"] || "";
  });

  console.log("开始筛选（大小写不敏感）...");

  const matched = data.filter(item =>
    geneList.includes(item.__TargetNorm)
  );

  console.log("筛选结果:", matched.length, "条");

  // 输出文件
  const lines = matched.map(it => JSON.stringify(it));
  fs.writeFileSync(OUT_FILE, lines.join("\n"), "utf8");

  console.log("已写入:", OUT_FILE);
}

main().catch(err => {
  console.error("错误:", err);
});
