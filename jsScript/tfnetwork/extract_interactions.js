// extract_interactions.js
// 修改版：固定输入文件和输出路径
// 用法： node extract_interactions.js
// 可选： node extract_interactions.js --include-unknown

const fs = require('fs');
const path = require('path');
const axios = require('axios');

// ==================== 配置路径 ====================
const GENE_LIST_FILE = "E:\\sleepdata\\chapter3\\sleepgene0414.txt";
const OUTPUT_DIR = "E:\\sleepdata\\TFdata";

const REMOTE_JSON_URL = 'https://tmliang.cn/pic/adi/json/allclassifiedData.json';
const LOCAL_JSON_FALLBACK = path.join(__dirname, 'allclassifiedData.json');

async function loadData() {
  try {
    const resp = await axios.get(REMOTE_JSON_URL, { timeout: 8000, responseType: 'json' });
    return resp.data || [];
  } catch (err) {
    console.warn('Remote fetch failed, falling back to local JSON if exists.');
    if (fs.existsSync(LOCAL_JSON_FALLBACK)) {
      try {
        const raw = fs.readFileSync(LOCAL_JSON_FALLBACK, 'utf8');
        return JSON.parse(raw);
      } catch (e) {
        console.error('Failed to parse local JSON fallback:', e.message);
        return [];
      }
    }
    return [];
  }
}

function readGeneList(filePath) {
  const lines = fs.readFileSync(filePath, 'utf8').split(/\r?\n/).map(s => s.trim()).filter(Boolean);
  return new Set(lines);
}

function cleanPMIDs(raw) {
  if (!raw) return '';
  return String(raw).replace(/,/g, ';').split(/[;|\s]+/).map(s => s.trim()).filter(Boolean).join(';');
}

// 提取：只要 TF 或 TG 在基因列表中就保留（OR 逻辑）
function extractInteractions_OR(data, geneSet, includeUnknown = false) {
  const interactions = [];
  const usedGenes = new Set();

  for (const item of data) {
    const TF = (item.TF || '').toString().trim();
    const TG = (item.Target_gene || '').toString().trim();
    const func = (item.Function || '').toString().trim();

    if (!TF && !TG) continue;

    if (!includeUnknown && func.toLowerCase() === 'unknown') continue;

    const tfIn = TF && geneSet.has(TF);
    const tgIn = TG && geneSet.has(TG);

    if (tfIn || tgIn) {
      interactions.push({
        TF,
        Target_gene: TG,
        Function: func || '',
        PMID: cleanPMIDs(item.PMID || item.PMIDs || item.PubMed || ''),
        TF_Entrez: item.TF_Entrez || item.TF_Entrez_ID || '',
        Target_gene_Entrez: item.Target_gene_Entrez || item.Target_gene_Entrez_ID || ''
      });
      if (TF) usedGenes.add(TF);
      if (TG) usedGenes.add(TG);
    }
  }

  return { interactions, usedGenes };
}

async function main() {
  const argv = process.argv.slice(2);
  const includeUnknown = argv.includes('--include-unknown');

  // 检查输入文件是否存在
  if (!fs.existsSync(GENE_LIST_FILE)) {
    console.error('Gene list file not found:', GENE_LIST_FILE);
    process.exit(1);
  }

  const data = await loadData();
  if (!Array.isArray(data) || data.length === 0) {
    console.error('No JSON data loaded. Please ensure remote URL accessible or place allclassifiedData.json locally.');
    process.exit(1);
  }

  // 创建输出目录（如果不存在）
  if (!fs.existsSync(OUTPUT_DIR)) {
    fs.mkdirSync(OUTPUT_DIR, { recursive: true });
    console.log('Created output folder:', OUTPUT_DIR);
  }

  // 读取基因列表
  const geneSet = readGeneList(GENE_LIST_FILE);
  console.log(`Processing: ${GENE_LIST_FILE} (genes: ${geneSet.size})`);

  // 提取互作
  const { interactions, usedGenes } = extractInteractions_OR(data, geneSet, includeUnknown);

  console.log(`  Found interactions: ${interactions.length}; genes appearing: ${usedGenes.size}`);

  // 生成输出文件名（基于输入文件名）
  const baseName = path.basename(GENE_LIST_FILE, '.txt');
  const outInteractions = path.join(OUTPUT_DIR, `${baseName}_interactions.txt`);
  const outGenes = path.join(OUTPUT_DIR, `${baseName}_genes_with_data.txt`);

  // 写入互作文件（TSV格式）
  const header = 'TF\tTarget_gene\tFunction\tPMID\tTF_Entrez\tTarget_gene_Entrez';
  const rows = interactions.map(it => {
    const safe = v => v === undefined || v === null ? '' : String(v).replace(/[\t\r\n]+/g, ' ');
    return [safe(it.TF), safe(it.Target_gene), safe(it.Function), safe(it.PMID), safe(it.TF_Entrez), safe(it.Target_gene_Entrez)].join('\t');
  });

  fs.writeFileSync(outInteractions, [header, ...rows].join('\n'), 'utf8');
  fs.writeFileSync(outGenes, [...usedGenes].sort((a,b) => a.localeCompare(b)).join('\n'), 'utf8');

  console.log(`  Output: ${outInteractions}`);
  console.log(`  Output: ${outGenes}`);

  console.log('\nDone.');
}

main().catch(err => {
  console.error('Fatal error:', err);
  process.exit(9);
});
