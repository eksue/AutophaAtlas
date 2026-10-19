const fs = require('fs');

// === 输入文件、输出文件路径 ===
const INPUT = './result/all_species_305gene_matches.txt';
const OUTPUT = './gene_species_list.txt';

function run() {
  if (!fs.existsSync(INPUT)) {
    console.error("❌ 输入文件不存在:", INPUT);
    return;
  }

  const lines = fs.readFileSync(INPUT, 'utf-8').trim().split(/\r?\n/);
  console.log(`读取到 ${lines.length} 行记录`);

  const map = {}; // { gene: Set(species) }

  lines.forEach(line => {
    if (!line.trim()) return;
    let row;

    try {
      row = JSON.parse(line);
    } catch (e) {
      console.error("⚠ 无法解析行为 JSON:", line);
      return;
    }

    const gene = (row["__TargetNorm"] || '').trim();
    const species = (row["Species (Target Gene)"] || '').trim();

    if (!gene || !species) return;

    // 大小写不敏感 → 全部统一为大写或原始都可以
    const g = gene.toUpperCase();

    if (!map[g]) map[g] = new Set();
    map[g].add(species);
  });

  // === 写出结果 ===
  const outLines = [];

  Object.keys(map).sort().forEach(g => {
    const speciesList = Array.from(map[g]).join('; ');
    outLines.push(`${g}\t${speciesList}`);
  });

  fs.writeFileSync(OUTPUT, outLines.join('\n'), 'utf-8');

  console.log(`\n✅ 写出成功: ${OUTPUT}`);
  console.log(`包含 ${Object.keys(map).length} 个基因`);
}

run();
