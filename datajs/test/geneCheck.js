// 引入依赖，无需额外配置
const axios = require('axios');
const fs = require('fs');
const path = require('path');

// 配置目标接口地址（固定你的地址，无需修改）
const geneListUrl = 'http://121.37.88.191:8990/args/homogene';
const drugSearchUrl = 'http://121.37.88.191:8990/api/drug/search?gene=';

// 只存储【有有效结果】的基因，无结果的不存
const hasResultGenes = [];

// 封装延迟函数，防止请求过快导致服务器拦截，非常重要
function sleep(time = 300) {
  return new Promise(resolve => setTimeout(resolve, time));
}

// 主执行函数
async function getValidGenes() {
  try {
    console.log('🔍 开始请求基因列表...');
    // 第一步：获取所有gene基因名称
    const geneRes = await axios.get(geneListUrl, { timeout: 15000 });
    const geneList = geneRes.data;

    if (!Array.isArray(geneList) || geneList.length === 0) {
      console.error('❌ 错误：未获取到基因列表，接口返回非数组！');
      return;
    }
    console.log(`✅ 成功获取到【${geneList.length}】个基因，开始逐个检测接口结果...\n`);

    // 第二步：遍历每个gene，请求接口并筛选结果
    for (let i = 0; i < geneList.length; i++) {
      const gene = geneList[i].trim(); // 去除首尾空格，防止无效请求
      const fullUrl = `${drugSearchUrl}${gene}`;

      try {
        await sleep(200); // 延迟200毫秒，保护服务器，必加
        const result = await axios.get(fullUrl, { timeout: 15000 });
        const data = result.data;

        // ✅ 核心筛选逻辑【精准匹配你的需求】
        // 条件：返回数据是数组 + 数组长度>0  →  认定为【有结果】，存入列表
        if (Array.isArray(data) && data.length > 0) {
          hasResultGenes.push(gene);
          console.log(`✅ [${i+1}/${geneList.length}] 基因【${gene}】- 有有效结果，已记录`);
        } else {
          // ❌ 无结果的：返回[]空数组、非数组，都过滤，不记录、不打印详情
          console.log(`- [${i+1}/${geneList.length}] 基因【${gene}】- 无结果/返回空数组，过滤`);
        }
      } catch (err) {
        // ❌ 请求失败/超时/服务器报错的，直接过滤，不记录
        console.log(`- [${i+1}/${geneList.length}] 基因【${gene}】- 请求失败，过滤`);
      }
    }

    // 第三步：所有基因检测完成，写入txt文件
    await writeGeneToTxt();
    console.log('\n=======================================');
    console.log(`✅ 检测完成！本次共筛选出【${hasResultGenes.length}】个有结果的基因`);
    console.log(`✅ 无结果/请求失败的基因数量：${geneList.length - hasResultGenes.length}`);
    console.log('✅ 结果已写入 → 有结果的基因列表.txt');

  } catch (err) {
    console.error('❌ 致命错误：获取基因列表接口失败！', err.message);
  }
}

// 写入有结果的基因到txt文件（核心：只写有效数据）
function writeGeneToTxt() {
  return new Promise((resolve) => {
    // 文件生成在脚本同目录下，文件名：有结果的基因列表.txt
    const txtFilePath = path.join(__dirname, '有结果的基因列表.txt');
    // 每个基因单独一行，格式整洁，方便复制/后续使用
    const fileContent = hasResultGenes.join('\n');

    fs.writeFile(txtFilePath, fileContent, 'utf8', (err) => {
      if (err) {
        console.error('❌ 写入文件失败：', err.message);
      }
      resolve();
    });
  });
}

// 启动脚本
getValidGenes();
