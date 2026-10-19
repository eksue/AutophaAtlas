// 这个脚本作用：筛选两个genelist文件的交集
const fs = require("fs");

const path = require("path");

// ---------- 配置你的两个基因 TXT 路径 ----------
const fileA = path.join(__dirname, "AutophaAtlasGene1104v2.txt");
const fileB = path.join(__dirname, "result/AutophaAtlasGene1104v2_genes_with_data.txt");

// ---------- 输出文件 ----------
const outputFile = path.join(__dirname, "AutophaAtlasGene1104v2_intersection_genes.txt");

function readGeneList(file) {
  const content = fs.readFileSync(file, "utf8");
  return content
    .split(/\r?\n/)            // 按行分割
    .map(x => x.trim())        // 去掉空格
    .filter(x => x.length > 0); // 去掉空行
}

function run() {
  console.log("读取基因列表...");

  const list1 = readGeneList(fileA);
  const list2 = readGeneList(fileB);

  const set2 = new Set(list2);

  const intersection = list1.filter(g => set2.has(g));

  console.log(`基因列表 A: ${list1.length} 条`);
  console.log(`基因列表 B: ${list2.length} 条`);
  console.log(`交集基因: ${intersection.length} 条`);

  fs.writeFileSync(outputFile, intersection.join("\n"), "utf8");

  console.log(`\n交集结果已写入: ${outputFile}`);
}

run();
