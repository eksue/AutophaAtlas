// crawl-ncbi-gene.js
const puppeteer = require('puppeteer');
const fs = require('fs');

// 1. 配置参数
const TARGET_URL = 'https://www.ncbi.nlm.nih.gov/gene?term=(ACLY)%20AND%20Mus%20musculus'; // 目标页面
const OUTPUT_FILE = 'ncbi_gene_result.txt'; // 结果保存文件
const SELECTOR_PARENT = '#gene-tabular-docsum'; // 父容器（确保先加载）
const SELECTOR_ITEM = '.gene-name-id'; // 每个基因项的容器
const SELECTOR_GENE_ID = '.gene-id'; // 要提取的.gene-id
const SELECTOR_HIGHLIGHT = '.highlight'; // 要提取的.highlight

// 2. 日志与结果保存函数
function saveResult(data) {
  // 格式化结果
  const resultStr = `=== NCBI Gene 爬取结果（${new Date().toLocaleString()}） ===\n` +
    data.map(item => `Gene ID: ${item.geneId}\nHighlight: ${item.highlight}\n---`).join('\n') +
    '\n\n';

  // 输出到控制台
  console.log(resultStr);

  // 追加到文件（避免覆盖历史结果）
  fs.appendFile(OUTPUT_FILE, resultStr, (err) => {
    if (err) console.error('保存文件失败：', err);
    else console.log(`结果已保存到 ${OUTPUT_FILE}`);
  });
}

// 3. 核心爬虫逻辑
async function crawlNCBIGene() {
  let browser;
  try {
    // 启动无头浏览器（headless: 'new' 是最新无头模式，更高效）
    browser = await puppeteer.launch({
      headless: 'new',
      args: ['--no-sandbox'] // 解决部分环境权限问题
    });

    // 打开新页面
    const page = await browser.newPage();

    // 配置页面：设置User-Agent（模拟正常浏览器，避免被识别为爬虫）
    await page.setUserAgent('Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/114.0.0.0 Safari/537.36');

    // 打开目标页面，等待页面加载完成（waitUntil: 'networkidle2' 表示网络基本空闲）
    console.log(`正在加载页面：${TARGET_URL}`);
    await page.goto(TARGET_URL, { waitUntil: 'networkidle2', timeout: 30000 }); // 超时30秒

    // 等待父容器加载（确保动态内容已渲染，避免元素未出现）
    console.log('等待目标元素加载...');
    await page.waitForSelector(SELECTOR_PARENT, { timeout: 20000 });

    // 提取目标内容：用$$eval批量获取元素（类似document.querySelectorAll）
    const geneData = await page.$$eval(SELECTOR_ITEM, (items, geneIdSel, highlightSel) => {
      return items.map(item => {
        // 提取.gene-id（可能是文本或属性，根据页面结构调整）
        const geneIdEl = item.querySelector(geneIdSel);
        const geneId = geneIdEl ? geneIdEl.textContent.trim() : '未找到';

        // 提取.highlight（同理）
        const highlightEl = item.querySelector(highlightSel);
        const highlight = highlightEl ? highlightEl.textContent.trim() : '未找到';

        return { geneId, highlight };
      });
    }, SELECTOR_GENE_ID, SELECTOR_HIGHLIGHT); // 传递外部参数到$$eval回调

    // 处理结果
    if (geneData.length === 0) {
      console.log('未找到任何基因数据，请检查元素选择器是否正确');
    } else {
      saveResult(geneData);
    }

  } catch (error) {
    console.error('爬虫执行失败：', error.message);
  } finally {
    // 无论成功/失败，都关闭浏览器
    if (browser) await browser.close();
    console.log('浏览器已关闭');
  }
}

// 4. 启动爬虫
crawlNCBIGene();
