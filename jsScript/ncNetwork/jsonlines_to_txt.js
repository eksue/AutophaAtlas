/**
 * 将 JSON Lines 文件转换为带表头的 TXT（TSV）
 */

const fs = require("fs");
const path = require("path");

const INPUT = path.join(__dirname, "result/all_species_305gene_matches.txt");
const OUTPUT = path.join(__dirname, "result/all_species_305gene_matches_table.txt");

function jsonLinesToTable() {
  const raw = fs.readFileSync(INPUT, "utf8")
    .split(/\r?\n/)
    .filter(Boolean);

  if (raw.length === 0) {
    console.log("输入文件为空");
    return;
  }

  // 解析所有 JSON
  const records = raw.map(line => JSON.parse(line));

  // 自动提取所有列名（按第一条记录的属性顺序 + 其他出现过的属性）
  const columns = Array.from(
    records.reduce((set, rec) => {
      Object.keys(rec).forEach(k => set.add(k));
      return set;
    }, new Set())
  );

  console.log("提取到列名：", columns.length, "列");

  // 生成表头
  let outLines = [];
  outLines.push(columns.join("\t"));

  // 生成每行数据
  records.forEach(rec => {
    const row = columns.map(col =>
      rec[col] !== undefined ? String(rec[col]) : ""
    );
    outLines.push(row.join("\t"));
  });

  fs.writeFileSync(OUTPUT, outLines.join("\n"), "utf8");

  console.log(`转换完成！输出文件：${OUTPUT}`);
}

jsonLinesToTable();
