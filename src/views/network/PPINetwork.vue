<template>
  <div class="ppi-network-wrap">
    <div class="ppi-header-section" style="z-index: 0">
      <div style="position: relative; width: 100%;">
        <h2 class="ppi-title">
          Protein-Protein Interaction (PPI) Network
        </h2>
      </div>
      <div class="ppi-description">
        <p>
          This module visualizes the interaction network of <strong>autophagy-related proteins</strong>.
          Data is retrieved from the <strong>STRING database</strong>. The thickness of the edges represents
          the confidence of the interaction (Combined Score), while the size of each node reflects
          its connectivity (Degree) within the network.
        </p>
      </div>
    </div>

    <div class="ppi-controls">
      <label class="ppi-control-label">
        Confidence Threshold:
        <el-select
          v-model="minScore"
          placeholder="Select threshold"
          style="margin-left:12px; width: 180px;"
          @change="onFilterChange"
        >
          <el-option label="Highest (≥0.9)" :value="0.9" />
          <el-option label="High (≥0.7)" :value="0.7" />
          <el-option label="Medium (≥0.4)" :value="0.4" />
        </el-select>
      </label>

      <label class="ppi-control-label" style="margin-left:12px;">
        Search Protein:
        <el-select
          v-model="selectedProtein"
          filterable
          placeholder="Enter gene symbol"
          style="margin-left:8px; width: 220px;"
          @change="onProteinChange"
        >
          <el-option v-for="p in allProteins" :key="p" :label="p" :value="p" />
        </el-select>
        <el-button
          size="mini"
          type="default"
          @click="clearSelection"
          style="margin-left:8px;"
        >
          Reset
        </el-button>
      </label>

      <div v-if="isLoading" class="ppi-loading-tag">
        <i class="el-icon-loading"></i> Loading: {{ Math.round(loadProgress) }}%
      </div>

      <div class="ppi-legend" style="margin-left:auto;">
        <span class="ppi-legend-item"><i class="dot ppi-dot"></i> Protein Node</span>
      </div>
    </div>

    <div class="ppi-chart-wrapper" style="position: relative; overflow: hidden;">
      <transition name="el-fade-in">
        <div v-if="cardGene" class="ppi-floating-card" :class="{ 'is-locked': isCardLocked }">
          <div class="card-header" :style="{ background: isCardLocked ? '#3b82f6' : '#1e293b' }">
            <div class="header-main">
              <span class="gene-name">{{ cardGene }}</span>
              <span class="status-icon">{{ isCardLocked ? '📌' : '👁️' }}</span>
            </div>
            <div class="header-sub">Connectivity: {{ neighborList.length }} Partners</div>
          </div>
          <div class="card-body">
            <div v-for="(n, i) in neighborList.slice(0, 30)" :key="i" class="neighbor-row">
              <span class="n-name">{{ n.target }}</span>
              <span class="n-score">{{ n.score.toFixed(3) }}</span>
            </div>
          </div>
          <div class="card-footer">
            {{ isCardLocked ? 'LOCKED - Click background to release' : 'Click bubble to Lock' }}
          </div>
        </div>
      </transition>

      <div ref="ppiChart" class="ppi-chart-container"></div>
    </div>

    <div v-if="filteredInteractions && filteredInteractions.length" class="ppi-result-table-wrap">
      <div class="ppi-table-header">
        <h3>Interaction Details — <span class="highlight">{{ selectedProtein }}</span></h3>
        <div class="ppi-table-actions">
          <button @click="exportPpiData" class="btn-small primary">Export CSV</button>
        </div>
      </div>

      <table class="ppi-data-table">
        <thead>
        <tr>
          <th>Protein A</th>
          <th>Protein B</th>
          <th>Confidence Score</th>
          <th>Evidence (Exp/DB/Text)</th>
        </tr>
        </thead>
        <tbody>
        <tr
          v-for="(item, idx) in filteredInteractionsSorted"
          :key="idx"
          @mouseover="hoverIdx = idx"
          @mouseleave="hoverIdx = -1"
          :class="{ hover: hoverIdx === idx }"
        >
          <td><span class="mono ppi-node-a">{{ item.source }}</span></td>
          <td><span class="mono ppi-node-b">{{ item.target }}</span></td>
          <td>
            <el-progress
              :percentage="item.score * 100"
              :format="val => item.score.toFixed(3)"
              :color="scoreColor(item.score)"
            />
          </td>
          <td class="evidence-tags">
            <span class="tag">Exp:{{ item.exp }}</span>
            <span class="tag">DB:{{ item.db }}</span>
            <span class="tag">Text:{{ item.text }}</span>
          </td>
        </tr>
        </tbody>
      </table>
      <div class="ppi-table-footer">
        Found <strong>{{ filteredInteractions.length }}</strong> interaction(s) related to {{ selectedProtein }}.
      </div>
    </div>
  </div>
</template>

<script>
import * as echarts from "echarts";

export default {
  name: 'PPINetwork',
  data() {
    return {
      chartInstance: null,
      rawPpiData: [],
      selectedProtein: '',
      minScore: 0.7,

      // 渲染相关
      renderQueue: [],
      isLoading: false,
      loadProgress: 0,
      batchSize: 150,

      // 交互逻辑相关变量
      hoverIdx: -1,
      cardGene: null,      // 当前卡片显示的基因
      isCardLocked: false, // 是否锁定状态
      coreGeneSet: new Set(),
      highlightProtein: null
    };
  },
  computed: {
    // 过滤出与当前选中蛋白相关的连线
    filteredInteractions() {
      if (!this.selectedProtein) return [];
      const target = this.selectedProtein.toUpperCase();
      return this.renderQueue.filter(
        link => link.source.toUpperCase() === target || link.target.toUpperCase() === target
      );
    },
    filteredInteractionsSorted() {
      return [...this.filteredInteractions].sort((a, b) => b.score - a.score);
    },
    // 计算当前卡片的邻居列表
    neighborList() {
      if (!this.cardGene) return [];
      return this.renderQueue
        .filter(l => l.source === this.cardGene || l.target === this.cardGene)
        .map(l => ({
          target: l.source === this.cardGene ? l.target : l.source,
          score: l.score
        }))
        .sort((a, b) => b.score - a.score);
    },
    allProteins() {
      const proteins = new Set();
      this.renderQueue.forEach(edge => {
        proteins.add(edge.source);
        proteins.add(edge.target);
      });
      return Array.from(proteins).sort();
    },
  },
  mounted() {
    this.initPpiChart();
    this.loadTsvData();
    window.addEventListener('resize', this.handleResize);
  },
  beforeDestroy() {
    window.removeEventListener('resize', this.handleResize);
    if (this.chartInstance) {
      this.chartInstance.dispose();
    }
  },
  methods: {
    initPpiChart() {
      this.chartInstance = echarts.init(this.$refs.ppiChart);

      // --- 关键交互逻辑 ---

      // 1. 鼠标滑过节点
      this.chartInstance.on('mouseover', (params) => {
        if (params.dataType === 'node' && !this.isCardLocked) {
          this.cardGene = params.name;
        }
      });

      // 2. 鼠标离开节点
      this.chartInstance.on('mouseout', (params) => {
        if (params.dataType === 'node' && !this.isCardLocked) {
          this.cardGene = null;
        }
      });

      // 3. 点击节点锁定
      this.chartInstance.on('click', (params) => {
        if (params.dataType === 'node') {
          this.isCardLocked = true;
          this.cardGene = params.name;
          this.selectedProtein = params.name;

          // 触发 ECharts 的原生高亮焦点效果
          this.chartInstance.dispatchAction({
            type: 'focusNodeAdjacency',
            seriesIndex: 0,
            name: params.name
          });
        }
      });

      // 4. 点击空白处解锁 (使用 getZr 监听画布底层点击)
      this.chartInstance.getZr().on('click', (event) => {
        if (!event.target) {
          this.isCardLocked = false;
          this.cardGene = null;
          this.chartInstance.dispatchAction({
            type: 'unfocusNodeAdjacency',
            seriesIndex: 0
          });
        }
      });
    },

    handleResize() {
      this.chartInstance && this.chartInstance.resize();
    },

    async loadTsvData() {
      this.isLoading = true;
      try {
        const isProd = process.env.NODE_ENV === 'production';
        const publicPath = isProd ? '/autophagy/' : '/';

        const ppiPath = (publicPath + 'static/data/string_interactions.tsv').replace(/\/+/g, '/');
        const corePath = (publicPath + 'static/data/core_gene.txt').replace(/\/+/g, '/');

        const ppiRes = await fetch(ppiPath);
        if (!ppiRes.ok) throw new Error(`PPI Data error: ${ppiRes.status}`);
        const ppiText = await ppiRes.text();

        let coreGeneSet = new Set();
        try {
          const coreRes = await fetch(corePath);
          if (coreRes.ok) {
            const coreText = await coreRes.text();
            coreText.split(/\r?\n/).forEach(g => {
              if (g.trim()) coreGeneSet.add(g.trim().toUpperCase());
            });
          }
        } catch (e) {
          console.warn('Core genes file missing.');
        }

        this.coreGeneSet = coreGeneSet;
        this.parseTsvContent(ppiText);

      } catch (err) {
        console.error('Data Load Error:', err);
        this.isLoading = false;
        if (this.$message) this.$message.error('Failed to load network data');
      }
    },

    parseTsvContent(text) {
      const lines = text.split(/\r?\n/).filter(line => line.trim() !== '');
      const proteinSet = new Set();
      const edgeMap = new Map();

      for (let i = 0; i < lines.length; i++) {
        if (lines[i].startsWith('#')) continue;
        const row = lines[i].split('\t');
        if (row.length < 13) continue;

        const p1 = row[0].trim();
        const p2 = row[1].trim();
        const score = parseFloat(row[12]);

        if (!p1 || !p2 || isNaN(score)) continue;

        const edgeId = [p1, p2].sort().join('|');
        if (edgeMap.has(edgeId)) {
          if (score > edgeMap.get(edgeId).score) {
            edgeMap.set(edgeId, {
              source: p1, target: p2, score,
              exp: row[9] || '0', db: row[10] || '0', text: row[11] || '0'
            });
          }
        } else {
          edgeMap.set(edgeId, {
            source: p1, target: p2, score,
            exp: row[9] || '0', db: row[10] || '0', text: row[11] || '0'
          });
          proteinSet.add(p1); proteinSet.add(p2);
        }
      }

      this.rawPpiData = Array.from(edgeMap.values()).sort((a, b) => b.score - a.score);
      this.allProteins = Array.from(proteinSet).sort();
      this.startProgressiveRender();
    },

    startProgressiveRender() {
      this.renderQueue = [];
      this.loadProgress = 0;
      let currentIndex = 0;
      this.isLoading = true;

      const renderStep = () => {
        const nextBatch = this.rawPpiData
          .slice(currentIndex, currentIndex + this.batchSize)
          .filter(edge => edge.score >= this.minScore);

        this.renderQueue.push(...nextBatch);
        this.refreshChart();

        currentIndex += this.batchSize;
        this.loadProgress = (currentIndex / this.rawPpiData.length) * 100;

        if (currentIndex < this.rawPpiData.length && this.renderQueue.length < 1500) {
          requestAnimationFrame(renderStep);
        } else {
          this.isLoading = false;
        }
      };
      requestAnimationFrame(renderStep);
    },

    getLineColor(score) {
      if (score >= 0.9) return '#ef4444';
      if (score >= 0.7) return '#3b82f6';
      return '#94a3b8';
    },

    refreshChart() {
      if (!this.chartInstance) return;

      const nodeMap = new Map();
      const links = [];

      this.renderQueue.forEach(item => {
        [item.source, item.target].forEach(name => {
          if (!nodeMap.has(name)) nodeMap.set(name, { name, value: 0 });
          nodeMap.get(name).value++;
        });
        links.push({
          source: item.source,
          target: item.target,
          lineStyle: {
            color: this.getLineColor(item.score),
            width: item.score * 1.5,
            opacity: item.score >= 0.9 ? 0.6 : 0.3,
            curveness: 0.15
          },

        });
      });

      const nodes = Array.from(nodeMap.values()).map(node => {
        const isCore = this.coreGeneSet.has(node.name.toUpperCase());

        // 颜色插值逻辑：基于度数计算 (范围设为 1 到 40)
        const minV = 1, maxV = 40;
        const ratio = Math.min(Math.max((node.value - minV) / (maxV - minV), 0), 1);

        // 从 浅绿 (220, 252, 231) 渐变到 浅粉 (251, 207, 232)
        const r = Math.round(220 + (251 - 220) * ratio);
        const g = Math.round(252 + (207 - 252) * ratio);
        const b = Math.round(231 + (232 - 231) * ratio);
        const gradientColor = `rgb(${r}, ${g}, ${b})`;

        return {
          name: node.name,
          symbolSize: 30, // 固定节点大小
          value: node.value,
          itemStyle: {
            // 核心基因保留黄色，普通基因使用渐变色
            color: isCore ? '#fbbf24' : gradientColor,
            borderColor: isCore ? '#b45309' : '#94a3b8',
            borderWidth: isCore ? 2 : 1
          },
          label: {
            show: node.value > 0 || isCore,
            position: 'inside',
            fontSize: 9,
            fontWeight: 600,
            color: '#334155' // 深灰色文字确保在浅色背景下清晰
          }
        };
      });
      this.chartInstance.setOption({
        backgroundColor: '#ffffff',
        tooltip: { show: false }, // 彻底关掉原生 Tooltip，改用 Vue 卡片
        legend: {
          orient: 'vertical',
          right: 20,
          top: 20,
          data: [{ name: 'Core Autophagy Genes', itemStyle: { color: '#fbbf24' } }],
          textStyle: { fontSize: 12, fontWeight: 'bold' }
        },
        series: [{
          name: 'Core Autophagy Genes', // 对应 legend 的 data 名
          type: 'graph',
          layout: 'force',
          data: nodes,
          links: links,
          roam: true,
          draggable: true,
          focusNodeAdjacency: true,
          force: { repulsion: 200, edgeLength: [100, 150], gravity: 0.1 },
          emphasis: {
            focus: 'adjacency', // 聚焦相邻节点，让其他节点变淡
            label: {
              show: true,
              fontWeight: 'bold',
              fontSize: 12
            },
            itemStyle: {
              shadowBlur: 10,
              shadowColor: 'rgba(0,0,0,0.3)'
            }
          },
          lineStyle: { curveness: 0.15 }
        }]
      }, false);

      if (this.isCardLocked && this.selectedProtein) {
        this.$nextTick(() => {
          this.chartInstance.dispatchAction({
            type: 'focusNodeAdjacency',
            seriesIndex: 0,
            name: this.selectedProtein
          });
        });
      }
    },

    // 辅助工具方法
// --- 修改后的 onProteinChange 方法 ---
    onProteinChange() {
      if (!this.selectedProtein || !this.chartInstance) return;

      const target = this.selectedProtein;
      this.cardGene = target;
      this.isCardLocked = true;

      // 1. 获取当前图表的数据状态
      const option = this.chartInstance.getOption();
      const series = option.series[0];

      // 2. 找到目标节点的坐标
      // 注意：在 force 布局稳定后，series.data 中会包含节点的 x 和 y
      const targetNode = series.data.find(n => n.name === target);

      // 3. 计算手动高亮逻辑（邻居变亮，非邻居变淡）
      const neighbors = new Set([target]);
      this.renderQueue.forEach(link => {
        if (link.source === target) neighbors.add(link.target);
        if (link.target === target) neighbors.add(link.source);
      });

      const newNodes = series.data.map(node => {
        const isRelated = neighbors.has(node.name);
        return {
          ...node,
          itemStyle: {
            ...node.itemStyle,
            opacity: isRelated ? 1 : 0.1
          },
          label: {
            ...node.label,
            show: isRelated
          }
        };
      });

      const newLinks = series.links.map(link => {
        const isRelated = link.source === target || link.target === target;
        return {
          ...link,
          lineStyle: {
            ...link.lineStyle,
            opacity: isRelated ? 1 : 0.05
          }
        };
      });

      // 4. 更新图表样式
      this.chartInstance.setOption({
        series: [{
          data: newNodes,
          links: newLinks
        }]
      }, false);

      // 5. 【核心新增】将节点平移至中心
      // 如果能找到节点的物理坐标，则进行中心定位
      if (targetNode && targetNode.x !== undefined) {
        // ECharts 关系图通过指定 center 来偏移视角
        // center 是相对于当前缩放视角的 [x, y]
        this.chartInstance.setOption({
          series: [{
            center: [targetNode.x, targetNode.y]
          }]
        }, false);
      }

      // 6. 滚动页面到表格
      this.$nextTick(() => {
        const el = this.$el.querySelector('.ppi-result-table-wrap');
        if (el) el.scrollIntoView({ behavior: 'smooth', block: 'start' });
      });
    },
    onFilterChange() { this.startProgressiveRender(); },
    clearSelection() {
      this.selectedProtein = '';
      this.isCardLocked = false;
      this.cardGene = null;

      // 1. 恢复原始布局和颜色
      this.refreshChart();

      // 2. 【核心新增】重置图表的中心点和缩放比例
      // 将 center 设为 null 让其回到初始默认位置
      this.chartInstance.setOption({
        series: [{
          center: null,
          zoom: 1 // 恢复缩放比例
        }]
      }, false);
    },
    scoreColor(score) {
      if (score >= 0.9) return '#10b981';
      if (score >= 0.7) return '#3b82f6';
      return '#94a3b8';
    },
    exportPpiData() {
      if (!this.filteredInteractions.length) return;
      let csv = 'Protein A,Protein B,Score,Exp,DB,Text\n';
      this.filteredInteractionsSorted.forEach(row => {
        csv += `${row.source},${row.target},${row.score},${row.exp},${row.db},${row.text}\n`;
      });
      const blob = new Blob([csv], { type: 'text/csv' });
      const url = window.URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url;
      a.download = `PPI_Interactions_${this.selectedProtein}.csv`;
      a.click();
    }
  }
};
</script>

<style scoped>
/* 基础布局 */
.ppi-network-wrap { display: flex; flex-direction: column; background: #ffffff; padding: 24px; border-radius: 16px; box-shadow: 0 4px 20px rgba(0,0,0,0.05); }
.ppi-title { font-size: 24px; font-weight: 700; color: #1e293b; margin: 0 0 8px 0; }
.ppi-description { color: #64748b; font-size: 14px; line-height: 1.6; margin-bottom: 20px;}
.ppi-controls { margin-bottom: 20px; padding: 16px; background: #f8fafc; border: 1px solid #f1f5f9; border-radius: 12px; display: flex; align-items: center; flex-wrap: wrap; gap: 16px; }
.ppi-chart-container { width: 100%; height: 750px; background: #fff; }

/* 浮动卡片样式 - 替代原生的 Tooltip */
.ppi-floating-card {
  position: absolute;
  top: 20px;
  left: 20px;
  width: 270px;
  background: white;
  border-radius: 12px;
  box-shadow: 0 10px 30px rgba(0,0,0,0.15);
  z-index: 100;
  overflow: hidden;
  border: 2px solid #e2e8f0;
  pointer-events: auto; /* 关键：允许点击卡片内部 */
}
.ppi-floating-card.is-locked { border-color: #3b82f6; box-shadow: 0 10px 35px rgba(59, 130, 246, 0.2); }
.card-header { padding: 12px 15px; color: white; }
.header-main { display: flex; justify-content: space-between; align-items: center; }
.gene-name { font-size: 18px; font-weight: bold; }
.header-sub { font-size: 11px; opacity: 0.8; margin-top: 4px; }
.card-body { max-height: 280px; overflow-y: auto; padding: 10px 15px; scrollbar-width: thin; }
.neighbor-row { display: flex; justify-content: space-between; padding: 6px 0; border-bottom: 1px dashed #e2e8f0; }
.n-name { color: #3b82f6; font-weight: 600; font-size: 13px; }
.n-score { color: #94a3b8; font-size: 11px; font-family: monospace; }
.card-footer { background: #f8fafc; padding: 8px; font-size: 11px; text-align: center; color: #94a3b8; border-top: 1px solid #f1f5f9; }

/* 表格区域样式 */
.ppi-result-table-wrap { margin-top: 24px; border: 1px solid #e2e8f0; border-radius: 12px; padding: 16px; border-left: 5px solid #3b82f6; }
.ppi-table-header { display: flex; justify-content: space-between; align-items: center; margin-bottom: 16px; }
.ppi-data-table { width: 100%; border-collapse: collapse; }
.ppi-data-table th { text-align: left; padding: 12px; background: #f8fafc; color: #475569; font-size: 13px; }
.ppi-data-table td { padding: 12px; border-bottom: 1px solid #f1f5f9; }
.ppi-data-table tr.hover { background-color: #f0f9ff; }
.evidence-tags { display: flex; gap: 4px; }
.evidence-tags .tag { font-size: 10px; background: #f1f5f9; padding: 2px 6px; border-radius: 4px; color: #64748b; }
.highlight { color: #3b82f6; font-weight: bold; background: #eff6ff; padding: 2px 6px; border-radius: 4px; }
.mono { font-family: 'Courier New', Courier, monospace; font-weight: 600; }
.btn-small { padding: 8px 16px; border-radius: 8px; border: none; cursor: pointer; font-weight: 600; }
.btn-small.primary { background: #1e293b; color: #fff; }

.ppi-loading-tag { font-size: 13px; color: #3b82f6; background: #eff6ff; padding: 6px 14px; border-radius: 20px; }
.ppi-dot { display: inline-block; width: 10px; height: 10px; background: #3b82f6; border-radius: 50%; margin-right: 6px; }
</style>
