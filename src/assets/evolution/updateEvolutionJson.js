const fs = require('fs');
const path = require('path');

// 配置路径（注意：Windows 路径需使用双反斜杠或正斜杠）
const TREEFILE_DIR = 'E:\\databases\\sleepdatabase\\python\\getfasta\\out\\treefile\\'; // 源 treefile 目录
const TARGET_JSON = 'D:\\database\\autophagy\\src\\assets\\evolution\\evolution304.json'; // 目标 JSON 文件

/**
 * 检查并读取目标 JSON 文件，返回基因数据数组
 * @returns {Array} 基因数据数组，格式：[{ gene: "ABL1", treefile: "..." }, ...]
 */
function readExistingGenes() {
  try {
    // 检查目标 JSON 文件是否存在
    if (!fs.existsSync(TARGET_JSON)) {
      console.log(`目标 JSON 文件不存在，将创建新文件：${TARGET_JSON}`);
      return [];
    }

    // 读取并解析 JSON 文件
    const jsonContent = fs.readFileSync(TARGET_JSON, 'utf8');
    return JSON.parse(jsonContent);
  } catch (error) {
    console.error(`读取目标 JSON 文件失败：${error.message}`);
    return [];
  }
}

/**
 * 检查指定目录下的所有 *_tree.treefile 文件
 * @returns {Array} 新发现的基因数据数组
 */
function checkTreeFiles() {
  try {
    // 检查源目录是否存在
    if (!fs.existsSync(TREEFILE_DIR)) {
      console.error(`源 treefile 目录不存在：${TREEFILE_DIR}`);
      return [];
    }

    // 读取目录下的所有文件
    const files = fs.readdirSync(TREEFILE_DIR);
    const newGenes = [];

    // 筛选出 *_tree.treefile 文件
    const treeFiles = files.filter(file => file.endsWith('_tree.treefile'));
    console.log(`在 ${TREEFILE_DIR} 中找到 ${treeFiles.length} 个 treefile 文件`);

    // 遍历处理每个 treefile
    treeFiles.forEach(file => {
      // 提取基因名称（去掉 "_tree.treefile" 后缀）
      const gene = file.replace('_tree.treefile', '');
      if (!gene) {
        console.warn(`文件名格式不正确，跳过：${file}`);
        return;
      }

      // 读取文件内容
      const filePath = path.join(TREEFILE_DIR, file);
      const treefileContent = fs.readFileSync(filePath, 'utf8').trim();

      // 添加到新基因数组
      newGenes.push({
        gene: gene,
        treefile: treefileContent
      });
    });

    return newGenes;
  } catch (error) {
    console.error(`检查 treefile 文件失败：${error.message}`);
    return [];
  }
}

/**
 * 将新基因数据追加到目标 JSON 文件（去重）
 * @param {Array} existingGenes 已存在的基因数据
 * @param {Array} newGenes 新发现的基因数据
 */
function writeToJson(existingGenes, newGenes) {
  if (newGenes.length === 0) {
    console.log('没有发现新的 treefile 文件，无需更新 JSON');
    return;
  }

  // 去重：筛选出不存在于已有数据中的新基因
  const existingGeneNames = new Set(existingGenes.map(item => item.gene));
  const uniqueNewGenes = newGenes.filter(item => !existingGeneNames.has(item.gene));

  if (uniqueNewGenes.length === 0) {
    console.log('所有 treefile 文件均已存在于 JSON 中，无需更新');
    return;
  }

  // 合并数据并写入 JSON 文件
  const mergedGenes = [...existingGenes, ...uniqueNewGenes];
  try {
    fs.writeFileSync(
      TARGET_JSON,
      JSON.stringify(mergedGenes, null, 2), // 格式化 JSON，便于阅读
      'utf8'
    );
    console.log(`成功更新 JSON 文件：${TARGET_JSON}`);
    console.log(`新增基因数量：${uniqueNewGenes.length}`);
    uniqueNewGenes.forEach(item => console.log(`- ${item.gene}`));
  } catch (error) {
    console.error(`写入 JSON 文件失败：${error.message}`);
  }
}

/**
 * 主函数：执行完整流程
 */
function main() {
  console.log('开始执行 treefile 检查与 JSON 更新...');
  const existingGenes = readExistingGenes();
  const newGenes = checkTreeFiles();
  writeToJson(existingGenes, newGenes);
  console.log('执行完成！');
}

// 启动脚本
main();
