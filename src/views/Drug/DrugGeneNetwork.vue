<template>
  <div class="drug-gene-network" style="display: flex;">
    <!-- 左侧榜单 -->
    <div style="width: 220px; padding: 10px; font-size: 14px;">
      <h4 style="margin-bottom: 10px;">Top 5 Interaction Scores</h4>
      <div
        v-for="(item, index) in topInteractions"
        :key="index"
        style="display: flex; align-items: center; margin-bottom: 8px;"
      >
        <div
          :style="{
            width: '14px',
            height: '14px',
            borderRadius: '3px',
            backgroundColor: colorMap[(item.anti_neoplastic || '').toUpperCase()] || '#999',
            marginRight: '8px',
          }"
        ></div>
        <span style="flex: 1; white-space: nowrap; overflow: hidden; text-overflow: ellipsis;">
          {{ item.drug_name }}
        </span>
        <span style="font-weight: bold;">{{ item.interactionScore }}</span>
      </div>
      <div style="margin-top: 16px; border-top: 1px solid #ddd; padding-top: 10px;">
        <h4 style="margin-bottom: 6px;">Legend</h4>
        <div style="display: flex; align-items: center; margin-bottom: 6px;">
          <div
            style="width: 14px; height: 14px; border-radius: 3px; background-color: #e74c3c; margin-right: 8px;"
          ></div>
          <span>Antineoplastic drug</span>
        </div>
        <div style="display: flex; align-items: center;">
          <div
            style="width: 14px; height: 14px; border-radius: 3px; background-color: #3498db; margin-right: 8px;"
          ></div>
          <span>Non-antineoplastic drug</span>
        </div>
      </div>
    </div>

    <!-- 右侧ECharts图 -->
    <div ref="chart" style="flex: 1; height: 600px;"></div>
  </div>
</template>

<script>
import * as echarts from "echarts";

export default {
  name: "DrugGeneNetwork",
  props: {
    interactions: {
      type: Array,
      default: () => [],
    },
  },
  data() {
    return {
      chart: null,
      colorMap: {
        TRUE: "#e74c3c", // 抗肿瘤红
        FALSE: "#3498db", // 非抗肿瘤蓝
      },
    };
  },
  computed: {
    topInteractions() {
      return [...this.interactions]
        .sort((a, b) => parseFloat(b.interactionScore) - parseFloat(a.interactionScore))
        .slice(0, 5);
    },
  },
  watch: {
    interactions: {
      handler() {
        this.$nextTick(() => this.initChart());
      },
      deep: true,
      immediate: true,
    },
  },
  methods: {
    initChart() {
      if (!this.$refs.chart) return;

      if (this.chart) {
        this.chart.dispose();
      }

      this.chart = echarts.init(this.$refs.chart);

      if (!this.interactions || this.interactions.length === 0) return;

      // 获取分数范围
      const scores = this.interactions
        .map(i => parseFloat(i.interactionScore))
        .filter(s => !isNaN(s));
      const minScore = Math.min(...scores);
      const maxScore = Math.max(...scores);

      const scaleSize = score => {
        if (isNaN(score)) return 6;
        const minSize = 6, maxSize = 22;
        if (maxScore === minScore) return (minSize + maxSize) / 2;
        return ((score - minScore) / (maxScore - minScore)) * (maxSize - minSize) + minSize;
      };

      // 构建节点与边
      const nodesMap = new Map();
      const links = [];

      this.interactions.forEach(item => {
        const drugId = item.drug_name;
        const geneId = item.gene_name;
        const score = parseFloat(item.interactionScore);
        const color = this.colorMap[(item.anti_neoplastic || "").toUpperCase()] || "#999";

        if (!nodesMap.has(drugId)) {
          nodesMap.set(drugId, {
            id: drugId,
            name: drugId,
            category: 0,
            symbolSize: scaleSize(score),
            itemStyle: { color },
          });
        }

        if (!nodesMap.has(geneId)) {
          nodesMap.set(geneId, {
            id: geneId,
            name: geneId,
            category: 1,
            symbolSize: scaleSize(score),
            itemStyle: { color },
          });
        }

        links.push({
          source: drugId,
          target: geneId,
          value: item.interaction_type,
          lineStyle: {
            width: Math.max(score * 2, 1),
            color: "#aaa",
          },
          tooltip: {
            show: true,
            backgroundColor: "rgba(255, 255, 255, 0.95)",
            borderColor: "#ccc",
            borderWidth: 1,
            textStyle: {
              color: "#333",
              fontSize: 13,
            },
            extraCssText: "text-align: left;",
            formatter: `
              <b>${item.drug_name}</b> ↔ <b>${item.gene_name}</b><br/>
              Interaction Type：${item.interaction_type}<br/>
              Score：${item.interactionScore}<br/>
              Source DB：${item.interaction_source_db_name}<br/>
              Approved：${item.approved}<br/>
              Anti-Neoplastic：${item.anti_neoplastic}
            `,
          },
        });
      });

      const nodes = Array.from(nodesMap.values());

      const option = {
        backgroundColor: "#fff",
        tooltip: { show: true },
        legend: {show : false},
        series: [
          {
            type: "graph",
            layout: "force",
            roam: true,
            draggable: true,
            focusNodeAdjacency: true,
            categories: [{ name: "Drug" }, { name: "Gene" }],
            data: nodes,
            links: links,
            label: { show: true, position: "right", fontSize: 12 },
            force: { repulsion: 160, edgeLength: 120 },
            lineStyle: { opacity: 0.8, curveness: 0.2 },
          },
        ],
      };

      this.chart.setOption(option);
      window.addEventListener("resize", this.resizeChart);
    },
    resizeChart() {
      if (this.chart) this.chart.resize();
    },
  },
  beforeDestroy() {
    if (this.chart) {
      this.chart.dispose();
      this.chart = null;
    }
    window.removeEventListener("resize", this.resizeChart);
  },
};
</script>

<style scoped>
.drug-gene-network h4 {
  font-weight: bold;
  color: #333;
  border-bottom: 1px solid #ddd;
  padding-bottom: 4px;
}
</style>
