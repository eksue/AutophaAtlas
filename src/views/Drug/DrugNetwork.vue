<template>
  <div class="drug-network-container">
    <div class="toolbar">
      <div class="left el-controls">
        <!-- Action 选择 -->
        <el-select
          v-model="actionFilter"
          placeholder="All actions"
          size="small"
          @change="applyFilters"
          style="width: 180px;"
        >
          <el-option
            label="All actions"
            value="all"
          />
          <el-option
            v-for="a in availableActions"
            :key="a"
            :label="a"
            :value="a"
          />
        </el-select>

        <!-- 最小度数 -->
        <div class="degree-wrap">
          <span class="degree-label">Min degree</span>
          <el-input-number
            v-model="minDegree"
            :min="0"
            size="small"
            controls-position="right"
            @change="applyFilters"
          />
        </div>

        <!-- Reset -->
        <el-button
          size="small"
          type="primary"
          plain
          icon="el-icon-refresh"
          @click="resetLayout"
        >
          Reset layout
        </el-button>
      </div>


      <div class="right">
        <button @click="exportPNG" class="btn">Export PNG</button>
        <button @click="exportJSON" class="btn">Export JSON</button>
      </div>
    </div>

    <div ref="chartRef" class="network-chart"></div>

    <div class="info">
      Nodes: {{ filteredNodes.length }} | Links: {{ filteredLinks.length }}
      <span v-if="lastClick" class="lastclick"> | Last click: {{ lastClick }}</span>
    </div>
  </div>
</template>

<script>
import * as echarts from "echarts";
import drugNetwork from "@/assets/DrugNetwork/drug_gene_network_echarts.json";

export default {
  name: "DrugNetwork",
  data() {
    return {
      chart: null,
      rawData: drugNetwork || { nodes: [], links: [], categories: [] },
      normalized: { nodes: [], links: [], categories: [] },
      filteredNodes: [],
      filteredLinks: [],
      searchTerm: "",
      actionFilter: "all",
      availableActions: [],
      minDegree: 0,
      actionColorMap: {
        inhibitor: "#d73027",
        activator: "#1a9850",
        agonist: "#4575b4",
        antagonist: "#fdae61",
        other: "#999999"
      },
      forceRepulsion: 200,
      forceEdgeLength: 80,
      lastClick: null
    };
  },
  mounted() {
    this.chart = echarts.init(this.$refs.chartRef);
    window.addEventListener("resize", this.onResize);
    this.normalizeRawData();
    this.applyFiltersAndRender();
  },
  beforeDestroy() {
    window.removeEventListener("resize", this.onResize);
    if (this.chart) this.chart.dispose();
  },
  methods: {
    normalizeRawData() {
      const raw = this.rawData || {};
      if (raw.nodes && raw.links) {
        this.normalized = {
          nodes: raw.nodes.map(n => Object.assign({}, n)),
          links: raw.links.map(l => Object.assign({}, l)),
          categories: raw.categories || [{ name: "drug" }, { name: "gene" }]
        };
      } else if (Array.isArray(raw)) {
        const nodeMap = new Map();
        const links = [];
        raw.forEach(r => {
          const drug = (r.drug_name || r.drugbank_id || "").toString();
          const gene = (r.gene_name || "").toString();
          const action = (r.action || "other").toString().toLowerCase();
          if (!drug || !gene) return;
          if (!nodeMap.has(drug)) nodeMap.set(drug, { id: drug, name: drug, category: "drug", symbolSize: 36 });
          if (!nodeMap.has(gene)) nodeMap.set(gene, { id: gene, name: gene, category: "gene", symbolSize: 20 });
          links.push({ source: drug, target: gene, action });
        });
        this.normalized = {
          nodes: Array.from(nodeMap.values()),
          links,
          categories: [{ name: "drug" }, { name: "gene" }]
        };
      } else {
        this.normalized = { nodes: [], links: [], categories: [] };
      }

      // drop duplicate links (same source/target/action)
      const seen = new Set();
      this.normalized.links = this.normalized.links.filter(l => {
        const k = `${l.source}||${l.target}||${(l.action||"").toLowerCase()}`;
        if (seen.has(k)) return false;
        seen.add(k);
        return true;
      });
// actions set（只保留有证据的作用类型用于筛选）
      const ALLOWED_ACTIONS = [
        "inhibitor",
        "agonist",
        "antagonist",
        "inverse agonist",
        "activator"
      ];

      const actions = new Set();
      this.normalized.links.forEach(l => {
        const a = (l.action || "").toLowerCase();
        if (ALLOWED_ACTIONS.includes(a)) {
          actions.add(a);
        }
      });

      this.availableActions = Array.from(actions).sort();

    },

    applyFiltersAndRender() {
      // compute degree
      const deg = {};
      this.normalized.nodes.forEach(n => (deg[n.id] = 0));
      this.normalized.links.forEach(l => {
        deg[l.source] = (deg[l.source] || 0) + 1;
        deg[l.target] = (deg[l.target] || 0) + 1;
      });

      // minDegree filter (prune low-degree nodes first)
      const nodeSet = new Set(this.normalized.nodes.filter(n => (deg[n.id] || 0) >= (this.minDegree || 0)).map(n => n.id));

      // filter links by nodeSet and action
      let linksFilt = this.normalized.links.filter(l => nodeSet.has(l.source) && nodeSet.has(l.target));
      if (this.actionFilter && this.actionFilter !== "all") {
        linksFilt = linksFilt.filter(l => (l.action || "other").toLowerCase() === this.actionFilter);
      }

      // search filter
      const s = (this.searchTerm || "").trim().toLowerCase();
      if (s) {
        const matched = new Set();
        this.normalized.nodes.forEach(n => {
          if ((n.id && n.id.toLowerCase().includes(s)) || (n.name && n.name.toLowerCase().includes(s))) matched.add(n.id);
        });
        this.normalized.links.forEach(l => {
          if ((l.action||"").toLowerCase().includes(s)) { matched.add(l.source); matched.add(l.target); }
        });
        linksFilt = linksFilt.filter(l => matched.has(l.source) || matched.has(l.target));
      }

      // final nodes are those used in linksFilt
      const used = new Set();
      linksFilt.forEach(l => { used.add(l.source); used.add(l.target); });
      const nodesFilt = this.normalized.nodes.filter(n => used.has(n.id));

      this.filteredNodes = nodesFilt;
      this.filteredLinks = linksFilt;
      this.renderChart();
    },

    renderChart() {
      const nodesForE = this.filteredNodes.map(n => ({
        id: n.id,
        name: n.name || n.id,
        category: n.category === "drug" ? 0 : 1,
        symbolSize: n.symbolSize || (n.category === "drug" ? 36 : 20),
        itemStyle: {
          color: n.category === "drug" ? "#5470C6" : "#91CC75",
          shadowBlur: 15,
          shadowColor: "rgba(255,255,255,0.2)",
          shadowOffsetX: 0,
          shadowOffsetY: 0
        }
      }));
      const edgeColors = this.filteredLinks.map(l => this.actionColorMap[(l.action || "other").toLowerCase()] || this.actionColorMap.other);
      const linksForE = this.filteredLinks.map((l, idx) => ({
        source: l.source,
        target: l.target,
        lineStyle: { color: edgeColors[idx], curveness: 0.1 },
        action: l.action
      }));

      const option = {
        title: {
          text: "Drug–Gene Network",
          left: "left",
          top: 10,
          textStyle: {
            color: "#ffffff",
            fontSize: 20,
            fontWeight: "bold"
          }
        },
        backgroundColor: "#0f1117",
        tooltip: {
          formatter: params => {
            if (params.dataType === "edge") {
              const d = params.data;
              return `${d.source} → ${d.target}<br/>Action: ${d.action || "unknown"}`;
            }
            return `${params.data.name || params.data.id}<br/>category: ${this.normalized.categories && this.normalized.categories[params.data.category] ? this.normalized.categories[params.data.category].name : ''}`;
          }
        },
        legend: { data: this.normalized.categories.map(c => c.name),
          textStyle: { color: "#eaeaea" }   // 图例文字变亮
        },
        series: [{
          type: "graph",
          layout: "force",
          roam: true,
          force: { repulsion: this.forceRepulsion, edgeLength: this.forceEdgeLength },
          label: { show: true, position: "right", formatter: "{b}" },
          data: nodesForE,
          links: linksForE,
          categories: this.normalized.categories,
          emphasis: { focus: "adjacency" },
          edgeSymbol: ["none", "arrow"],
          edgeSymbolSize: 8
        }]
      };

      this.chart.setOption(option);
      this.chart.off("click");
      this.chart.on("click", params => {
        if (params.dataType === "node") {
          this.lastClick = `node:${params.data.id}`;
          this.$emit("node-click", params.data);
        } else if (params.dataType === "edge") {
          this.lastClick = `edge:${params.data.source}->${params.data.target}`;
          this.$emit("edge-click", params.data);
        }
      });
    },

    resetLayout() {
      // nudge repulsion to force re-layout
      this.forceRepulsion += 1;
      this.applyFiltersAndRender();
      setTimeout(() => { this.forceRepulsion -= 1; this.applyFiltersAndRender(); }, 100);
    },

    exportPNG() {
      if (!this.chart) return;
      const url = this.chart.getDataURL({ pixelRatio: 2, backgroundColor: "#fff" });
      const a = document.createElement("a");
      a.href = url;
      a.download = "drug_gene_network.png";
      document.body.appendChild(a);
      a.click();
      a.remove();
    },

    exportJSON() {
      const out = { nodes: this.filteredNodes, links: this.filteredLinks, categories: this.normalized.categories };
      const blob = new Blob([JSON.stringify(out, null, 2)], { type: "application/json;charset=utf-8" });
      const url = URL.createObjectURL(blob);
      const a = document.createElement("a");
      a.href = url;
      a.download = "drug_gene_network_subnet.json";
      document.body.appendChild(a);
      a.click();
      a.remove();
      URL.revokeObjectURL(url);
    },

    applyFilters() {
      this.applyFiltersAndRender();
    },

    onResize() {
      if (this.chart) this.chart.resize();
    }
  }
};
</script>

<style scoped>
.drug-network-container { display:flex; flex-direction:column; gap:8px; font-family: Arial, Helvetica, sans-serif }
.toolbar { display:flex; justify-content:space-between; align-items:center; gap:8px }
.toolbar .left { display:flex; gap:8px; align-items:center }
.toolbar .right { display:flex; gap:8px; align-items:center }
.search { padding:6px 8px; border-radius:4px; border:1px solid #ddd }
.select { padding:6px 8px; border-radius:4px }
.mini-num { width:64px; padding:3px 6px }
.btn { padding:6px 10px; border-radius:4px; background:#2d8cf0; color:#fff; border:none; cursor:pointer }
.btn:hover { opacity:0.9 }
.network-chart { width:100%; height:680px; border-radius:6px; border:1px solid #eee }
.info { color:#666; font-size:13px }
.lastclick { margin-left:12px; color:#333 }
</style>
