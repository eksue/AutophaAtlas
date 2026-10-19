<template>
  <div class="tf-network-wrap">
    <div class="controls" style="z-index: 0">
      <div style="position: relative;width: 100%;">
        <h2 style="color: #2c3e50;text-shadow: 0 2px 2px rgba(73,73,73,0.2)">
          Transcription Factor-Autophagy Gene Network
        </h2>
      </div>
      <div>
        <p style="margin:0; color:#6b7280;">This part of the data is based on the <strong>TRRUST database</strong> (human data only).
          A network diagram was constructed by selecting all <strong>305 genes</strong> and <strong>49 core genes</strong> in this database, and you can click "Selected Gene" to view detailed information about the genes you are interested in.</p>
      </div>
    </div>

    <div class="controls">
      <label style="font-weight: bold; display:flex; align-items:center;">
        Autophagy Gene source:
        <el-select
          v-model="currentSource"
          filterable
          placeholder="Select gene set"
          style="margin-left:12px; width: 200px;"
          @change="onSourceChange"
        >
          <el-option
            label="305 genes (full)"
            value="full"
          />
          <el-option
            label="49 core genes"
            value="core"
          />
        </el-select>
      </label>


      <label style="margin-left:12px;font-weight: bold; display:flex; align-items:center;">
        Selected Gene:
        <el-select
          v-model="selectedGene"
          filterable
          placeholder="Select gene"
          style="margin-left:8px; width: 220px;"
          @change="onGeneChange"
        >
          <el-option
            v-for="g in activeSearchGenes"
            :key="g"
            :label="g"
            :value="g"
          />
        </el-select>

        <el-button
          size="mini"
          type="default"
          @click="clearSelection"
          style="margin-left:8px;"
        >
          Clear
        </el-button>
      </label>

      <label style="margin-left:12px;font-weight: bold; display:flex; align-items:center;">
        Max nodes:
        <input type="range" min="50" max="2000" step="10" v-model.number="maxNodesLocal" @change="onMaxNodesChange" style="margin-left:8px;"/>
        <span style="margin-left:8px; min-width:44px; text-align:center;">{{ maxNodesLocal }}</span>
      </label>

      <div class="legend" style="margin-left:12px;">
        <span class="legend-item"><i class="dot tf-dot"></i> Activation</span>
        <span class="legend-item"><i class="dot tg-dot"></i> Repression</span>

      </div>
    </div>
    <el-alert
      v-if="showSourceHint"
      type="info"
      show-icon
      :closable="true"
      @close="showSourceHint = false"
      style="margin-top: 10px; border-radius: 10px;"
    >
      <template #title>
        Network source notice
      </template>
      <span>
    The current TF network displays interactions related to
    <strong>49 core autophagy genes</strong> by default.
    To explore the complete network based on
    <strong>305 autophagy-related genes</strong>,
    please switch the <em>Autophagy Gene source</em> selector above.
  </span>
    </el-alert>


    <div ref="chart" class="tf-network-chart"></div>

    <!-- Filtered table below -->
    <div v-if="filteredLinks && filteredLinks.length" class="result-table-wrap">
      <div class="table-header">
        <h3>Filtered interactions — <span class="muted">{{ selectedGene }}</span></h3>
        <div class="table-actions">
          <button @click="clearSelection" class="small">Clear</button>
          <button @click="exportCSV" class="small primary">Export CSV</button>
        </div>
      </div>

      <table class="result-table">
        <thead>
        <tr>

          <th>TF </th>
          <th>Target Gene</th>
          <th style="width: 12rem">Function</th>
          <th style="width: 8rem">PMID</th>
        </tr>
        </thead>
        <tbody>
        <tr v-for="(r, idx) in filteredLinksSorted" :key="idx" @mouseover="hoverRow(idx)" @mouseleave="hoverRow(-1)" :class="{hover: hoverIdx===idx}">

          <td><span class="mono tf-name">{{ r.source }}</span></td>
          <td><span class="mono tg-name">{{ r.target }}</span></td>
          <td>{{ r.raw && r.raw.Function ? r.raw.Function : (r.lineStyle && r.lineStyle._functionName ? r.lineStyle._functionName : '-') }}</td>
          <td>
            <a v-if="r.info" :href="pmidLink(r.info)" target="_blank" rel="noopener noreferrer">{{ r.info }}</a>
            <span v-else>-</span>
          </td>
        </tr>
        </tbody>
      </table>
      <div class="table-footer">
        Showing <strong>{{ filteredLinks.length }}</strong> interaction(s).
      </div>
    </div>

    <div v-if="error" class="error">{{ error }}</div>
  </div>
</template>

<script>
import interactionsRaw from '../../../jsScript/tfnetwork/result/homogene_interactions.json';
import interactionRawCore from '../../../jsScript/tfnetwork/result/AutophaAtlasGene1104v2_interactions.json'

import * as echarts from "echarts";

export default {
  name: 'autoTFMounted',
  props: {
    includeUnknown: {type: Boolean, default: false},
    minNodeSize: {type: Number, default: 8},
    maxNodeSize: {type: Number, default: 36},
    maxNodes: { type: Number, default: 300 }
  },
  data() {
    return {
      chart: null,
      error: null,
      rawEdges: [],
      currentSource: 'core',
      currentNodes: [],
      currentLinks: [],

      selectedGene: '',
      activeSearchGenes: [],
      showSourceHint: true,

      maxNodesLocal: this.maxNodes,

      // LINE COLORS: keep red/blue meaning (activation/repression)
      colorActivation: '#ff4c4c', // red (activation)
      colorRepression: '#4c8bff', // blue (repression)
      colorOther: '#94a3b8',      // neutral

      // node border colors for roles
      colorTF: '#2a5eaa',
      colorTG: '#ff8c00',
      colorNeutral: '#6b7280',

      hoverIdx: -1,

      intersectionGenes: [
        "ABL1","ABL2","AKT2","APP","ARF6","ATG5","ATG7","AURKA","BAD","BBC3","BCL2L1","BCL2L11","BECN1",
        "BIRC2","BIRC5","BST2","CAMP","CAPNS1","CAT","CCND1","CDKN2A","CHEK1","CHUK","CTNNB1","CTSL",
        "CXCL12","CXCR3","DAP3","DCN","DICER1","E2F1","EP300","EPHB2","ERN1","FADD","FAS","FN1","GNRH2",
        "HIVEP2","HSF1","HSP90AA1","IKBKB","IL2","ITGB4","KDR","KRT18","LAPTM4B","MAP1LC3A","MAP1LC3B",
        "MAPK14","MDM2","MEFV","MET","MITF","MMP10","MTDH","NDRG1","NFE2L2","NOD2","NOS1","NOS2","NOS3",
        "PDK1","PDK2","PDK4","PIK3CA","PKM","PLD1","PLG","PTEN","PTGER2","RPTOR","S100A9","SDHB","SHC1",
        "SIRT1","SIRT2","SIRT6","SMAD2","SMAD4","SMPD1","SNAI1","SNF8","SOD2","SPHK1","SQSTM1","STIM1",
        "STK11","TFE3","TFEB","TGFB1","THBS2","TNF","TNFRSF10B","TNFSF10","TP53INP1","TP63","TP73","TRIM21",
        "TRIM22","TSG101","ULK1","VCP","XPO1","YWHAQ"
      ],
      intersectionCoreGenes:[
        "AKT2", "ATG5", "ATG7", "BAD", 'BCL2L1', 'BECN1', 'CTSL', 'ERN1', 'MAP1LC3A', 'MAP1LC3B', 'PIK3CA',
        'PTEN', 'RPTOR', 'SQSTM1', 'STK11', 'TNF', 'ULK1'
      ]
    };
  },
  mounted() {
    this.initChart();
    try {
      this.loadFromCurrentSource();
      this.activeSearchGenes = this.intersectionCoreGenes.slice(); // default core
    } catch (err) {
      this.error = '解析数据失败: ' + (err && err.message ? err.message : String(err));
    }
    window.addEventListener('resize', this.onResize);
  },
  beforeDestroy() {
    window.removeEventListener('resize', this.onResize);
    if (this.chart) {
      this.chart.dispose();
      this.chart = null;
    }
  },
  watch: {
    maxNodes(val) {
      this.maxNodesLocal = val;
    }
  },
  computed: {
    filteredLinks() {
      const g = (this.selectedGene || '').trim();
      if (!g) return [];
      const up = g.toUpperCase();
      return this.currentLinks.filter(l => (''+l.source).toUpperCase() === up || (''+l.target).toUpperCase() === up);
    },
    filteredLinksSorted() {
      return this.filteredLinks.slice().sort((a,b) => {
        if (a.source === b.source) return a.target.localeCompare(b.target);
        return a.source.localeCompare(b.source);
      });
    }
  },
  methods: {
    initChart() {
      this.chart = echarts.init(this.$refs.chart);
    },
    onResize() {
      if (this.chart) this.chart.resize();
    },

    // color helpers (lighten + gradient)
    hexBlendWithWhite(hex, amount = 0.55) {
      try {
        let h = hex.replace('#','');
        if (h.length === 3) h = h.split('').map(c => c + c).join('');
        const r = parseInt(h.substring(0,2),16);
        const g = parseInt(h.substring(2,4),16);
        const b = parseInt(h.substring(4,6),16);
        const mix = (v) => Math.round(v + (255 - v) * amount);
        const rr = mix(r), gg = mix(g), bb = mix(b);
        const toHex = (v) => ('0' + v.toString(16)).slice(-2);
        return `#${toHex(rr)}${toHex(gg)}${toHex(bb)}`;
      } catch (e) {
        return hex;
      }
    },

    makeGradientColor(baseHex) {
      const light = this.hexBlendWithWhite(baseHex, 0.55);
      return new echarts.graphic.LinearGradient(0, 0, 1, 0, [
        { offset: 0, color: light },
        { offset: 1, color: baseHex }
      ]);
    },

    onSourceChange() {
      this.loadFromCurrentSource();
      this.selectedGene = '';
      if (this.currentSource === 'full') this.activeSearchGenes = this.intersectionGenes.slice();
      else this.activeSearchGenes = this.intersectionCoreGenes.slice();
      this.restoreGraphStyle();
    },

    onGeneInput() {},
    onGeneChange() {
      const g = (this.selectedGene || '').trim();
      if (!g) { this.clearSelection(); return; }
      this.highlightSelected(g);
      this.$nextTick(() => {
        const el = this.$el.querySelector('.result-table-wrap');
        if (el) el.scrollIntoView({ behavior: 'smooth', block: 'start' });
      });
    },

    resetAndOpenList() {
      this.selectedGene = '';
      this.$nextTick(() => {
        const el = this.$el.querySelector('input[list="geneOptions"]');
        if (el) el.dispatchEvent(new Event('input'));
      });
    },

    clearSelection() {
      this.selectedGene = '';
      this.restoreGraphStyle();
    },

    onMaxNodesChange() {
      this.loadFromCurrentSource();
      if (this.$message) this.$message({ message: `Network node limit set to ${this.maxNodesLocal}`, type: 'info' });
    },

    loadFromCurrentSource() {
      let src = (this.currentSource === 'core') ? interactionRawCore : interactionsRaw;
      this.rawEdges = Array.isArray(src) ? src : [];
      const filtered = this.rawEdges.filter(r => this.includeUnknown ? true : ((r.Function || '').toLowerCase() !== 'unknown'));
      const { nodes, links, truncated } = this.buildGraph(filtered, this.maxNodesLocal || this.maxNodes);

      // save originals
      this.currentNodes = nodes.map(n => Object.assign({}, n));
      this.currentLinks = links.map(l => Object.assign({}, l));

      if (truncated) {
        console.warn(`[TF network] Data truncated to ${this.maxNodesLocal} nodes for clearer visualization.`);
        if (this.$message) this.$message({ message: `Network trimmed to ${this.maxNodesLocal} nodes for readability.`, type: 'info' });
      }

      this.renderGraph(nodes, links);
    },

    buildGraph(edgeList, maxNodes) {
      const nodeMap = new Map();
      const links = [];
      const edgeSet = new Set();

      const sourceCount = new Map();
      const targetCount = new Map();

      for (const e of edgeList) {
        const TF = (e.TF || '').trim();
        const TG = (e.Target_gene || '').trim();
        if (!TF || !TG) continue;
        const edgeKey = `${TF}|||${TG}|||${(e.Function || '').trim()}`;
        if (edgeSet.has(edgeKey)) continue;
        edgeSet.add(edgeKey);

        const incNode = name => {
          if (!nodeMap.has(name)) nodeMap.set(name, { name, degree: 0 });
          nodeMap.get(name).degree += 1;
        };
        incNode(TF);
        incNode(TG);

        sourceCount.set(TF, (sourceCount.get(TF) || 0) + 1);
        targetCount.set(TG, (targetCount.get(TG) || 0) + 1);

        const func = (e.Function || '').trim().toLowerCase();
        let baseColor;
        if (func === 'activation') baseColor = this.colorActivation;
        else if (func === 'repression') baseColor = this.colorRepression;
        else baseColor = this.colorOther;

        const grad = this.makeGradientColor(baseColor);

        links.push({ source: TF, target: TG, info: e.PMID || '', lineStyle: { color: grad, curveness: 0.02, _functionName: e.Function || '' }, raw: e });
      }

      const allNodes = Array.from(nodeMap.values());
      if (allNodes.length === 0) return { nodes: [], links: [], truncated: false };

      // create nodes with role border + autophagy fill
      const nodesWithRole = allNodes.map(info => {
        const sCnt = sourceCount.get(info.name) || 0;
        const tCnt = targetCount.get(info.name) || 0;
        let roleBorder = this.colorNeutral;
        if (sCnt > tCnt) roleBorder = this.colorTF;
        else if (tCnt > sCnt) roleBorder = this.colorTG;

        // if autophagy gene -> fill yellow (priority)
        const isAuto = this.intersectionGenes.some(x => String(x).toUpperCase() === String(info.name).toUpperCase());

        return {
          id: info.name,
          name: info.name,
          symbolSize: 30,
          value: info.degree,
          draggable: true,
          itemStyle: {
            color: isAuto ? '#ff9900' : '#ffffff', // yellow fill for autophagy genes
            opacity: 1,
            borderColor: roleBorder,
            borderWidth: 2
          },
          label: {
            show: true,
            position: 'right',
            formatter: '{b}',
            color: roleBorder,
            fontSize: 11,
            fontWeight: '600',
            distance: 8,
            align: 'left',
            verticalAlign: 'middle',

          }
        };
      });

      // sampling if needed
      if (allNodes.length <= maxNodes) {
        return { nodes: nodesWithRole, links, truncated: false };
      }

      const degrees = allNodes.map(n => n.degree).sort((a,b)=>a-b);
      const numBuckets = 10;
      const bucketCutoffs = [];
      for (let i = 1; i < numBuckets; i++) {
        const idx = Math.floor((degrees.length - 1) * (i / numBuckets));
        bucketCutoffs.push(degrees[idx]);
      }

      const buckets = Array.from({length: numBuckets}, () => []);
      for (const n of allNodes) {
        let bi = 0;
        while (bi < bucketCutoffs.length && n.degree > bucketCutoffs[bi]) bi++;
        buckets[bi].push(n);
      }

      const perBucket = Math.ceil(maxNodes / numBuckets);
      const selectedSet = new Set();

      for (const b of buckets) {
        if (!b || b.length === 0) continue;
        b.sort((a,b)=>b.degree - a.degree);
        const take = Math.min(perBucket, b.length);
        for (let i = 0; i < take; i++) selectedSet.add(b[i].name);
      }

      if (selectedSet.size < maxNodes) {
        const remaining = allNodes.filter(n => !selectedSet.has(n.name)).sort((a,b)=>b.degree - a.degree);
        let idx = 0;
        while (selectedSet.size < maxNodes && idx < remaining.length) {
          selectedSet.add(remaining[idx].name);
          idx++;
        }
      }

      const finalNodes = nodesWithRole.filter(n => selectedSet.has(n.id));
      const finalLinks = links.filter(l => selectedSet.has(l.source) && selectedSet.has(l.target));

      return { nodes: finalNodes, links: finalLinks, truncated: true };
    },

    renderGraph(nodes, links) {
      if (!this.chart) this.initChart();

      // build graphic legend (right side inside chart)
      const graphicLegend = [
        {
          type: 'group',
          right: 18,
          top: '12%',
          children: [
            // TF-preferred
            {
              type: 'circle',
              shape: { cx: 0, cy: 0, r: 8 },
              style: { fill: '#ffffff', stroke: this.colorTF, lineWidth: 2 }
            },
            {
              type: 'text',
              left: 18,
              top: -6,
              style: { text: 'TF', fill: this.colorTF, font: '12px Microsoft YaHei' }
            },
            // Target-preferred (below)
            {
              type: 'circle',
              top: 26,
              shape: { cx: 0, cy: 26, r: 8 },
              style: { fill: '#ffffff', stroke: this.colorTG, lineWidth: 2 }
            },
            {
              type: 'text',
              left: 18,
              top: 26,
              style: { text: 'Target Gene', fill: this.colorTG, font: '12px Microsoft YaHei' }
            },

            // Autophagy gene (yellow)
            {
              type: 'circle',
              top: 56,
              shape: { cx: 0, cy: 78, r: 8 },
              style: { fill: '#ff9900', stroke: '#b8860b', lineWidth: 2 }
            },
            {
              type: 'text',
              left: 18,
              top: 56,
              style: { text: 'Autophagy gene', fill: '#0f172a', font: '12px Microsoft YaHei' }
            }
          ]
        }
      ];

      const option = {
        backgroundColor: '#fff',
        tooltip: {
          formatter: params => {
            if (params.dataType === 'edge') {
              const raw = params.data.raw || {};
              return [`<b>${raw.TF || params.data.source} → ${raw.Target_gene || params.data.target}</b>`, `Function: ${raw.Function || 'N/A'}`, raw.PMID ? `PMID: ${raw.PMID}` : ''].filter(Boolean).join('<br/>');
            } else {
              return `<b>${params.data.name}</b><br/>Degree: ${params.data.value || 0}`;
            }
          }
        },
        graphic: graphicLegend,
        series: [{
          name: 'TF-TG Network',
          type: 'graph',
          layout: 'force',
          data: nodes,
          links: links,
          roam: true,
          focusNodeAdjacency: true,
          zoom: 0.6,
          edgeSymbol: ['none', 'arrow'],
          edgeSymbolSize: 8,
          // default link style; per-link gradient comes from link.lineStyle.color
          lineStyle: { width: 1.0, curveness: 0.02, opacity: 0.95 },
          force: { repulsion: 260, edgeLength: [120, 240] },
          label: {
            show: false // per-node label controls visibility (we set show: true there)
          }
        }]
      };
      this.chart.setOption(option, true);
    },

    highlightSelected(gene) {
      if (!gene || !this.chart) return;
      const g = gene.trim();
      if (!g) return;

      const highlightSet = new Set();
      highlightSet.add(g);

      this.currentLinks.forEach(l => {
        if (l.source === g) highlightSet.add(l.target);
        if (l.target === g) highlightSet.add(l.source);
      });

      // case-insensitive fallback
      const nodeNameMap = new Map(this.currentNodes.map(n => [n.name, n]));
      if (!nodeNameMap.has(g)) {
        const found = this.currentNodes.find(n => n.name.toUpperCase() === g.toUpperCase());
        if (found) {
          highlightSet.clear();
          highlightSet.add(found.name);
          this.currentLinks.forEach(l => {
            if (l.source === found.name) highlightSet.add(l.target);
            if (l.target === found.name) highlightSet.add(l.source);
          });
        }
      }

      const newNodes = this.currentNodes.map(n => {
        const isH = highlightSet.has(n.name);
        const borderColor = (n.itemStyle && n.itemStyle.borderColor) ? n.itemStyle.borderColor : this.colorNeutral;
        // if autophagy (fill yellow) keep fill when highlighted
        const fill = n.itemStyle && n.itemStyle.color ? n.itemStyle.color : '#ffffff';
        return Object.assign({}, n, {
          itemStyle: Object.assign({}, n.itemStyle || {}, {
            color: isH ? fill : '#f6f6f6',
            opacity: isH ? 1 : 0.25,
            borderColor: isH ? borderColor : '#e0e0e0'
          }),
          label: Object.assign({}, n.label || {}, {
            show: true,
            color: isH ? (n.label && n.label.color ? n.label.color : borderColor) : '#bdbdbd'
          })
        });
      });

      const newLinks = this.currentLinks.map(l => {
        const isH = highlightSet.has(l.source) || highlightSet.has(l.target);
        // maintain red/blue meaning: choose base color from raw.Function
        const baseColor = (l.raw && l.raw.Function && l.raw.Function.toLowerCase() === 'activation') ? this.colorActivation
          : (l.raw && l.raw.Function && l.raw.Function.toLowerCase() === 'repression') ? this.colorRepression
            : this.colorOther;
        const grad = this.makeGradientColor(baseColor);
        return Object.assign({}, l, {
          lineStyle: Object.assign({}, l.lineStyle || {}, {
            color: grad,
            opacity: isH ? 1 : 0.06,
            width: isH ? 1.6 : 0.6,
            curveness: (l.lineStyle && typeof l.lineStyle.curveness !== 'undefined') ? l.lineStyle.curveness : 0.02
          })
        });
      });

      this.chart.setOption({
        series: [{
          data: newNodes,
          links: newLinks
        }]
      }, false);
    },

    restoreGraphStyle() {
      if (!this.chart) return;
      const restoredNodes = this.currentNodes.map(n => Object.assign({}, n, {
        itemStyle: Object.assign({}, n.itemStyle || {}, { color: n.itemStyle && n.itemStyle.color ? n.itemStyle.color : '#ffffff', opacity: 1, borderColor: n.itemStyle && n.itemStyle.borderColor ? n.itemStyle.borderColor : this.colorNeutral }),
        label: Object.assign({}, n.label || {}, { show: n.label && n.label.show ? true : true, color: n.label && n.label.color ? n.label.color : (n.itemStyle && n.itemStyle.borderColor ? n.itemStyle.borderColor : this.colorNeutral) })
      }));
      const restoredLinks = this.currentLinks.map(l => {
        const baseColor = (l.raw && l.raw.Function && l.raw.Function.toLowerCase() === 'activation') ? this.colorActivation
          : (l.raw && l.raw.Function && l.raw.Function.toLowerCase() === 'repression') ? this.colorRepression
            : this.colorOther;
        const grad = this.makeGradientColor(baseColor);
        return Object.assign({}, l, {
          lineStyle: Object.assign({}, l.lineStyle || {}, { color: grad, opacity: 0.95, width: 1.0, curveness: (l.lineStyle && typeof l.lineStyle.curveness !== 'undefined') ? l.lineStyle.curveness : 0.02 })
        });
      });

      this.chart.setOption({
        series: [{
          data: restoredNodes,
          links: restoredLinks
        }]
      }, false);
    },

    pmidLink(pmid) {
      const id = String(pmid).trim();
      if (!id) return '#';
      return `https://pubmed.ncbi.nlm.nih.gov/${encodeURIComponent(id)}/`;
    },

    hoverRow(i) { this.hoverIdx = i; },

    exportCSV() {
      const rows = [['TF','Target','Function','PMID']];
      for (const r of this.filteredLinksSorted) {
        const func = (r.raw && r.raw.Function) ? r.raw.Function.replace(/,/g, ';') : '';
        rows.push([r.source, r.target, func, r.info || '']);
      }
      const csv = rows.map(r => r.map(c => `"${String(c).replace(/"/g,'""')}"`).join(',')).join('\n');
      const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url;
      a.download = `${this.selectedGene || 'filtered'}_interactions.csv`;
      document.body.appendChild(a);
      a.click();
      setTimeout(() => { URL.revokeObjectURL(url); a.remove(); }, 5000);
    }
  }
};
</script>

<style scoped>
.tf-network-wrap {
  display: flex;
  flex-direction: column;
  background: #ffffff;
  padding: 20px;
  border-radius: 16px;
  box-shadow: 0 4px 14px rgba(0,0,0,0.06);
}

/* header */
.tf-network-wrap h2 {
  font-size: 22px;
  font-weight: 700;
  color: #153e75;
  margin: 0;
  padding-bottom: 4px;
}

/* controls */
.controls {
  width: 95%;
  padding: 12px 14px;
  background: #f8fafc;
  border: 1px solid #e6eefc;
  border-radius: 12px;
  display: flex;
  position: sticky;
  top:60px;
  z-index: 999;
  align-items: center;
  gap: 12px;
  flex-wrap: wrap;
  margin-bottom: 18px;
}

.controls select,
.controls input {
  padding: 6px 10px;
  font-size: 14px;
  border: 1px solid #dbeafe;
  border-radius: 8px;
  transition: all 0.15s;
  outline: none;
  background: #fff;
}

.controls select:focus,
.controls input:focus {
  border-color: #60a5fa;
  box-shadow: 0 0 0 6px rgba(96,165,250,0.08);
}

.controls button {
  padding: 6px 10px;
  border: none;
  border-radius: 8px;
  background: #1e40af;
  color: #fff;
  font-weight: 500;
  cursor: pointer;
}

.controls button:hover { opacity: 0.95; }

/* legend */
.legend {
  display: flex;
  align-items: center;
  gap: 12px;
}
.legend-item {
  display: flex;
  align-items: center;
  font-size: 13px;
  color: #1f2937;
  padding: 4px 6px;
  background: #f0f7ff;
  border-radius: 6px;
}
.dot { width: 12px; height: 12px; border-radius: 50%; margin-right: 6px; }
.dot.tf-dot { background: #ff4c4c; border: 1px solid #2a5eaa; }
.dot.tg-dot { background: #4c8bff; border: 1px solid #ff8c00; }
.dot.other { background: #94a3b8; }
.dot.autophagy { background: #ff9900; border: 1px solid #b8860b; }

/* chart */
.tf-network-chart {
  width: 100%;
  height: 700px;
  border-radius: 12px;
  border: 1px solid #eef6ff;
  background: #ffffff;
  margin-top: 10px;
  box-shadow: 0 6px 18px rgba(20,54,120,0.03);
}

/* result table */
.result-table-wrap {
  margin-top: 18px;
  width: 100%;
  background: #fbfdff;
  border: 1px solid #e6f0ff;
  border-radius: 10px;
  padding: 12px;
  box-shadow: 0 6px 18px rgba(20,54,120,0.03);
}

.table-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 8px;
}
.table-header h3 {
  margin: 0;
  font-size: 16px;
  color: #0f172a;
}
.table-header .muted { color: #3b82f6; font-weight: 600; }

.table-actions .small {
  padding: 6px 10px;
  border-radius: 8px;
  border: none;
  margin-left: 8px;
  cursor: pointer;
  background: #e6f0ff;
  color: #0f172a;
}
.table-actions .small.primary {
  background: #0f172a;
  color: #ffffff;
}

/* table layout */
.result-table {
  width: 100%;
  border-collapse: collapse;
  font-size: 13px;
  color: #0f172a;
}
.result-table thead th {
  text-align: left;
  padding: 10px 12px;
  background: linear-gradient(90deg,#eaf4ff,#f8fbff);
  color: #08306b;
  font-weight: 700;
  border-bottom: 1px solid #e6f0ff;
}
.result-table tbody td {
  padding: 10px 12px;
  font-size: 16px;
  text-align: left;
  border-bottom: 1px dashed #eef6ff;
}
.result-table tbody tr:nth-child(even) {
  background: #ffffff;
}
.result-table tbody tr:nth-child(odd) {
  background: #fbfdff;
}
.result-table tbody tr.hover {
  background: linear-gradient(90deg,#eef8ff,#f8fcff);
}

/* monospace and color hints for the table */
.mono { font-family: ui-monospace, SFMono-Regular, Menlo, Monaco, "Roboto Mono", monospace; }
.tf-name { color: #1e40af; font-weight: 600; }
.tg-name { color: #b45309; font-weight: 600; }

/* table footer */
.table-footer {
  padding-top: 8px;
  color: #475569;
  font-size: 13px;
}

/* error */
.error {
  color: #b00020;
  text-align: center;
  padding: 12px;
  font-weight: 600;
}
</style>
