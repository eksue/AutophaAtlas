<template>
  <div class="sl-network-wrap">
    <div class="controls-header">
      <div class="title-section">
        <h2>Synthetic Lethality (SL) Interaction Network</h2>
        <p>Visualizing gene interactions across K562, RPE-1, and HeLa-S3 cell lines.</p>
      </div>
    </div>

    <div class="toolbar">
      <div class="search-box">
        <span class="label">Focus Gene:</span>
        <el-select
          v-model="selectedGene"
          filterable
          placeholder="Search Gene"
          @change="onGeneChange"
          size="small"
        >
          <el-option v-for="g in allGenes" :key="g" :label="g" :value="g" />
        </el-select>
        <el-button size="small" @click="clearSelection">Reset View</el-button>
      </div>

      <div class="legend-custom">
        <span class="l-item"><i class="dot k562"></i> K562</span>
        <span class="l-item"><i class="dot rpe1"></i> RPE-1</span>
        <span class="l-item"><i class="dot hela"></i> HeLa-S3</span>
      </div>
    </div>

    <div class="chart-container">
      <div ref="chart" class="sl-network-chart"></div>

      <div v-if="selectedGene" class="selection-badge">
        Selected: <strong>{{ selectedGene }}</strong>
        <span class="count">({{ filteredLinks.length }} interactions)</span>
      </div>
    </div>

    <div v-if="selectedGene && filteredLinks.length" class="detail-section">
      <div class="detail-header">
        <h3>Interaction Details for {{ selectedGene }}</h3>
        <el-button type="primary" size="mini" @click="exportCSV">Export CSV</el-button>
      </div>
      <el-table :data="filteredLinksSorted" stripe size="mini" style="width: 100%" max-height="300">
        <el-table-column prop="source" label="Gene A" />
        <el-table-column prop="target" label="Gene B" />
        <el-table-column prop="score" label="GEMINIsensitive Score (预测分数)" sortable>
          <template slot-scope="scope">
            <span :style="{ color: scope.row.score < 0 ? '#ef4444' : '#10b981', fontWeight: 'bold' }">
              {{ scope.row.score.toFixed(4) }}
            </span>
          </template>
        </el-table-column>
        <el-table-column prop="cellLine" label="Cell Line">
          <template slot-scope="scope">
            <el-tag size="mini" :color="colors[scope.row.cellLine] || colors['Other']" effect="dark" style="border:none">
              {{ scope.row.cellLine }}
            </el-tag>
          </template>
        </el-table-column>
      </el-table>
    </div>
  </div>
</template>

<script>
import * as echarts from "echarts";

export default {
  name: 'SyntheticLethalNetwork',
  data() {
    return {
      chart: null,
      rawLinks: [],
      allGenes: [],
      selectedGene: '',
      colors: {
        'K562': '#6366f1',
        'RPE-1': '#ec4899',
        'HeLa-S3': '#10b981',
        'Other': '#94a3b8'
      }
    };
  },
  computed: {
    // 过滤逻辑：找出与选中基因相关的所有连接
    filteredLinks() {
      if (!this.selectedGene) return [];
      const g = this.selectedGene.toUpperCase();
      return this.rawLinks.filter(l =>
        l.source.toUpperCase() === g || l.target.toUpperCase() === g
      );
    },
    filteredLinksSorted() {
      return [...this.filteredLinks].sort((a, b) => a.score - b.score);
    }
  },
  mounted() {
    this.initChart();
    this.loadJsonData();
    window.addEventListener('resize', this.handleResize);
  },
  beforeDestroy() {
    window.removeEventListener('resize', this.handleResize);
    if (this.chart) this.chart.dispose();
  },
  methods: {
    handleResize() { this.chart && this.chart.resize(); },

    initChart() {
      this.chart = echarts.init(this.$refs.chart);
      this.chart.on('click', (params) => {
        if (params.dataType === 'node') {
          this.selectedGene = params.name; // 这里触发 computed 属性更新列表
          this.onGeneChange();
        }
      });
    },

    async loadJsonData() {
      try {
        const response = await fetch('/autophagy/static/data/slnetwork.json');
        const resData = await response.json();
        const records = resData.RECORDS || [];

        const geneSet = new Set();
        const links = [];

        records.forEach(item => {
          if (item.GeneA && item.GeneB) {
            geneSet.add(item.GeneA);
            geneSet.add(item.GeneB);
            links.push({
              source: item.GeneA,
              target: item.GeneB,
              score: parseFloat(item.GEMINIsensitive),
              cellLine: item.Cellline || 'Other'
            });
          }
        });

        this.allGenes = Array.from(geneSet).sort();
        this.rawLinks = links;
        this.renderGraph();
      } catch (err) {
        console.error("Data Load Error:", err);
      }
    },

    renderGraph() {
      const nodeMap = new Map();
      this.rawLinks.forEach(l => {
        if (!nodeMap.has(l.source)) nodeMap.set(l.source, { cl: l.cellLine, deg: 0 });
        if (!nodeMap.has(l.target)) nodeMap.set(l.target, { cl: l.cellLine, deg: 0 });
        nodeMap.get(l.source).deg++;
        nodeMap.get(l.target).deg++;
      });

      const nodes = Array.from(nodeMap.keys()).map(name => {
        const info = nodeMap.get(name);
        const isSmall = info.deg <= 5;

        return {
          name,
          value: info.deg,
          category: this.getCatIdx(info.cl),
          symbolSize: Math.min(info.deg * 2 + 8, 45),
          label: {
            show: true,
            position: isSmall ? 'left' : 'right', // 保持：小左大右
            fontSize: isSmall ? 10 : 12,
            color: isSmall ? '#94a3b8' : '#334155'
          },
          itemStyle: { borderColor: '#fff', borderWidth: 1 }
        };
      });

      const links = this.rawLinks.map(l => ({
        source: l.source,
        target: l.target,
        lineStyle: {
          color: this.colors[l.cellLine] || this.colors['Other'], // 修复：线条颜色显式赋值
          width: 1.2,
          opacity: 0.3,
          curveness: 0.1
        }
      }));

      this.chart.setOption({
        color: [this.colors['K562'], this.colors['RPE-1'], this.colors['HeLa-S3'], this.colors['Other']],
        tooltip: {
          trigger: 'item',
          formatter: (p) => p.dataType === 'node' ? `Gene: ${p.name}` : `${p.data.source} - ${p.data.target}`
        },
        series: [{
          type: 'graph',
          layout: 'force',
          data: nodes,
          links: links,
          categories: [{name:'K562'}, {name:'RPE-1'}, {name:'HeLa-S3'}, {name:'Other'}],
          roam: true,
          draggable: true,
          emphasis: {
            focus: 'adjacency',
            lineStyle: { width: 3, opacity: 1 }
          },
          force: {
            repulsion: 200,
            gravity: 0.05,
            edgeLength: 100
          }
        }]
      }, true);
    },

    onGeneChange() {
      if (!this.selectedGene) return;
      // 视觉聚焦效果
      this.chart.dispatchAction({
        type: 'focusNodeAdjacency',
        seriesIndex: 0,
        name: this.selectedGene
      });
      // 滚动到详情区域
      this.$nextTick(() => {
        const el = this.$el.querySelector('.detail-section');
        if (el) el.scrollIntoView({ behavior: 'smooth', block: 'start' });
      });
    },

    clearSelection() {
      this.selectedGene = '';
      this.chart.dispatchAction({ type: 'unfocusNodeAdjacency', seriesIndex: 0 });
    },

    getCatIdx(cl) {
      if (cl === 'K562') return 0;
      if (cl === 'RPE-1') return 1;
      if (cl === 'HeLa-S3') return 2;
      return 3;
    },

    exportCSV() {
      const header = "GeneA,GeneB,Score,CellLine\n";
      const rows = this.filteredLinksSorted.map(r => `${r.source},${r.target},${r.score},${r.cellLine}`).join("\n");
      const blob = new Blob([header + rows], { type: 'text/csv' });
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url;
      a.download = `SL_Data_${this.selectedGene}.csv`;
      a.click();
    }
  }
};
</script>

<style scoped>
/* 保持原有样式不变 */
.sl-network-wrap { padding: 20px; background: #fcfcfc; }
.controls-header { margin-bottom: 20px; }
.title-section h2 { margin: 0; color: #1e293b; font-size: 22px; }
.title-section p { margin: 5px 0 0; color: #64748b; font-size: 14px; }
.toolbar { display: flex; justify-content: space-between; align-items: center; background: white; padding: 12px 20px; border-radius: 10px; box-shadow: 0 1px 3px rgba(0,0,0,0.05); margin-bottom: 15px; }
.search-box { display: flex; align-items: center; gap: 10px; }
.legend-custom { display: flex; gap: 15px; }
.l-item { display: flex; align-items: center; font-size: 13px; color: #64748b; }
.dot { width: 10px; height: 10px; border-radius: 50%; margin-right: 6px; }
.k562 { background: #6366f1; }
.rpe1 { background: #ec4899; }
.hela { background: #10b981; }
.chart-container { position: relative; background: white; border-radius: 12px; border: 1px solid #e2e8f0; }
.sl-network-chart { width: 100%; height: 650px; }
.selection-badge { position: absolute; top: 15px; left: 15px; background: rgba(30, 41, 59, 0.85); color: white; padding: 6px 15px; border-radius: 20px; font-size: 13px; }
.detail-section { margin-top: 25px; background: white; padding: 20px; border-radius: 12px; border: 1px solid #e2e8f0; border-left: 6px solid #6366f1; }
.detail-header { display: flex; justify-content: space-between; align-items: center; margin-bottom: 15px; }
</style>
