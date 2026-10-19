// 引入所需的库
const fs = require('fs');
const path = require('path');
const axios = require('axios');

// ==============================================================================
//                                  配置区
// ==============================================================================

// 1. API 的基础 URL
const API_BASE_URL = 'http://localhost:8990';

// 2. 需要批量更新的 TXT 文件路径
//    假设 update_database.txt 与 update.js 在同一个文件夹下
const FILE_PATH = path.join(__dirname, 'update_database.txt');

// 3. 请求之间的延迟（毫秒），防止请求过快压垮服务器
const REQUEST_DELAY = 100; // 100毫秒，即0.1秒

// ==============================================================================
//                                  执行区
// ==============================================================================

// 用于存储失败的记录，方便后续重新处理
const failedRecords = [];

/**
 * 读取 TXT 文件并解析为对象数组
 */
function readAndParseFile(filePath) {
  return new Promise((resolve, reject) => {
    fs.readFile(filePath, 'utf8', (err, data) => {
      if (err) {
        reject(new Error(`读取文件失败: ${err.message}`));
        return;
      }

      const lines = data.trim().split('\n');
      if (lines.length <= 1) {
        resolve([]); // 文件为空或只有表头
        return;
      }

      const header = lines[0].split('\t');
      const records = [];

      // 从第二行开始遍历数据
      for (let i = 1; i < lines.length; i++) {
        const values = lines[i].split('\t');
        const record = {};

        // 根据表头创建对象
        header.forEach((key, index) => {
          record[key.trim()] = values[index] ? values[index].trim() : '';
        });

        records.push(record);
      }

      resolve(records);
    });
  });
}

/**
 * 发送单个更新请求到 API
 */
async function updateGene(record) {
  // 构造 API 需要的数据结构
  const payload = {
    oldSymbol: record.old_symbol,
    speciesEvidence: record.Species_Evidence,
    newSymbol: record.Symbol,
    newEnsemblId: record.GeneID // 根据您的文件，这里使用 GeneID 作为 newEnsemblId
  };

  try {
    console.log(`[处理中] oldSymbol: ${payload.oldSymbol}, Species: ${payload.speciesEvidence}`);

    const response = await axios.post(`${API_BASE_URL}/args/updateGene`, payload);

    // 假设成功的响应状态码是 200
    if (response.status === 200) {
      console.log(`  [成功] ${payload.oldSymbol} -> ${payload.newSymbol}`);
      return true;
    } else {
      throw new Error(`API 返回非成功状态码: ${response.status}`);
    }
  } catch (error) {
    const errorMsg = error.response
      ? `HTTP ${error.response.status}, 响应: ${JSON.stringify(error.response.data)}`
      : error.message;

    console.error(`  [失败] ${payload.oldSymbol}, 原因: ${errorMsg}`);
    failedRecords.push({ ...record, error: errorMsg });
    return false;
  }
}

/**
 * 主函数，串联整个流程
 */
async function main() {
  console.log('--- 批量更新脚本开始 ---');
  console.log(`目标文件: ${FILE_PATH}`);
  console.log(`API 地址: ${API_BASE_URL}/args/updateGene`);
  console.log('------------------------');

  try {
    // 1. 读取并解析文件
    const records = await readAndParseFile(FILE_PATH);

    if (records.length === 0) {
      console.log('文件中没有需要更新的数据。');
      return;
    }

    console.log(`成功解析 ${records.length} 条需要更新的记录。`);
    console.log('开始发送更新请求...\n');

    // 2. 循环发送请求
    let successCount = 0;
    for (const record of records) {
      const success = await updateGene(record);
      if (success) successCount++;

      // 在每次请求后添加一个小的延迟
      await new Promise(resolve => setTimeout(resolve, REQUEST_DELAY));
    }

    // 3. 打印最终统计结果
    console.log('\n--- 批量更新脚本结束 ---');
    console.log(`总请求数: ${records.length}`);
    console.log(`成功数:   ${successCount}`);
    console.log(`失败数:   ${failedRecords.length}`);

    // 4. 如果有失败的记录，将其保存到新文件
    if (failedRecords.length > 0) {
      const failedFilePath = path.join(__dirname, 'update_failed.txt');
      const header = 'GeneID\tSymbol\told_symbol\tSpecies_Evidence\terror\n';
      const failedContent = header + failedRecords.map(r =>
        `${r.GeneID}\t${r.Symbol}\t${r.old_symbol}\t${r.Species_Evidence}\t${r.error}`
      ).join('\n');

      fs.writeFileSync(failedFilePath, failedContent, 'utf8');
      console.log(`\n失败的记录已保存到: ${failedFilePath}`);
    }

  } catch (error) {
    console.error('\n[致命错误] 脚本在执行过程中遇到无法恢复的错误:', error.message);
  }
}

// 启动主函数
main();
