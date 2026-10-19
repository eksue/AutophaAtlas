<template>
  <div class="tf-network-wrap">
    <div class="controls" style="z-index: 0">
      <div style="position: relative;width: 100%;">
        <h2 style="color: #2c3e50;text-shadow: 0 2px 2px rgba(73,73,73,0.2)">
          ncRNA-Autophagy Gene Network
        </h2>
      </div>
      <div>
        <p style="margin:0; color:#6b7280;">
          This part of the data is based on the <strong>miRTarBase database</strong>.
          This dataset includes experimentally supported associations between 21 human miRNAs and their corresponding target
          genes, enabling the construction of an ncRNA regulatory layer within the database.
        </p>
      </div>
    </div>

    <div class="controls" style="z-index:999">
      <!-- species + search + clear -->
      <label style="font-weight: bold">
        Species:
        <el-select
          v-model="currentSpecies"
          @change="onSpeciesChange"
          placeholder="Select species"
          size="mini"
          style="margin-left:8px; width: 200px;"
        >
          <el-option
            v-if="effectiveSpeciesOptions.length===0"
            disabled
            label="-- no species (provide prop later) --"
            value=""
          />
          <el-option
            v-for="sp in effectiveSpeciesOptions"
            :key="sp.value"
            :label="sp.value"
            :value="sp.value"
          />
        </el-select>
      </label>

      <label style="margin-left:12px;font-weight: bold; display:flex;align-items:center;">
        Selected Gene:
        <el-select
          v-model="selectedGene"
          filterable
          placeholder="selected gene..."
          size="mini"
          style="margin-left:8px; width: 220px;"
          @change="onGeneChange"
          @visible-change="val => { if (val) resetAndOpenList() }"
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
          style="margin-left:8px;"
          @click="clearSelection"
        >
          clear select
        </el-button>
      </label>

      <div class="legend" style="margin-left:12px;">
        <span class="legend-item"><i class="dot miRNA"></i> miRNA</span>
        <span class="legend-item"><i class="dot gene"></i> Target gene</span>
      </div>
    </div>

    <div ref="chart" class="tf-network-chart"></div>

    <!-- Filtered table -->
    <div v-if="filteredLinks && filteredLinks.length" class="result-table-wrap">
      <div class="table-header">
        <h3>Filtered interactions — <span class="muted">{{ selectedGene }}</span></h3>
        <div class="table-actions">
          <el-button size="mini" @click="clearSelection">Clear</el-button>
          <el-button size="mini" type="primary" @click="exportCSV">Export CSV</el-button>
        </div>
      </div>

      <table class="result-table">
        <thead>
        <tr>
          <th>miRNA</th>
          <th>Target gene</th>
          <th style="width:12rem">Support</th>
          <th style="width:8rem">PMID</th>
        </tr>
        </thead>
        <tbody>
        <tr
          v-for="(r, idx) in filteredLinksSorted"
          :key="idx"
          @mouseover="hoverRow(idx)"
          @mouseleave="hoverRow(-1)"
          :class="{hover: hoverIdx===idx}"
        >
          <td><span class="mono mi-name">{{ r.source }}</span></td>
          <td><span class="mono tg-name">{{ r.target }}</span></td>
          <td>{{ r.raw && r.raw.supportType ? r.raw.supportType : '-' }}</td>
          <td>
            <a
              v-if="r.info"
              :href="pmidLink(r.info)"
              target="_blank"
              rel="noopener noreferrer"
            >
              {{ r.info }}
            </a>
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
/*
  已实现：
  - localStorage 缓存（按 species），TTL 可配置
  - preloadAllSpecies (autoPreload prop 控制)
  - 图例、节点边框、标签右侧、表格（筛选/导出）
  - 风格对齐已完成的 TF 组件
*/
import axios from 'axios';
import * as echarts from 'echarts';

export default {
  name: 'ncGeneMounted',
  props: {
    speciesOptions: { type: Array, default: () => [] },
    geneList: { type: Array, default: () => [] },
    includeUnknown: { type: Boolean, default: false },
    minNodeSize: { type: Number, default: 8 },
    maxNodeSize: { type: Number, default: 36 },
    apiBase: { type: String, default: 'http://121.37.88.191:8990' },
    autoPreload: { type: Boolean, default: true }
  },
  data() {
    return {
      chart: null,
      error: null,
      rawEdges: [],
      currentSpecies: '',
      currentSource: 'full',
      currentNodes: [],
      currentLinks: [],

      selectedGene: '',
      activeSearchGenes: [],

      // species & per-species genes (same as your previous mapping)
      species: [
        "Homo sapiens",
        "Mus musculus",
        // "Rattus norvegicus",
        // "Danio rerio",
        // "Gallus gallus",
        // "Bos taurus",
        // "Cricetulus griseus",
        // "Sus scrofa"
      ],
      species1Gene: [ /* ... same list as before ... */
        "ABL1","ABL2","AKT2","AKT3","AMFR","APP","ARF6","ATG2B","ATG4B","ATG4C",
        "ATG5","ATG7","ATG9A","AURKA","BBC3","BCL2L1","BCL2L11","BECN1","BIRC2",
        "BIRC5","BIRC6","CAPNS1","CAT","CCND1","CDKN2A","CDKN2D","CHEK1","CHMP2B",
        "CHUK","CLTC","CTNNB1","CXCL12","CYB5A","DAPK3","DEPTOR","DICER1","DNM1L",
        "DRAM2","E2F1","EEF2K","EIF4EBP1","EIF4G1","EP300","EPHB2","ERN1","FADD",
        "FAS","FIS1","FN1","FUNDC1","GAB1","GABARAPL1","GABBR2","GNAI3","HDAC6",
        "HGS","HIVEP2","HSP90AA1","HSPG2","IKBKB","IL2","ITGB4","ITPR1","KDM4A",
        "KDR","LARP1","LEPR","LZTS1","MAP1LC3B","MAP2K1","MAPK14","MAPT","MDM2",
        "MET","MITF","MMP10","MTDH","MTMR3","MTOR","NDRG1","NFE2L2","NOD2","NOS1",
        "NOS2","NOS3","PDK1","PDK4","PIK3CA","PIK3CB","PIK3R2","PINK1","PKM","PLD1",
        "PLD2","PLK2","PRKAA2","PRKD1","PRKDC","PSAP","PTEN","PTGER2","PTPN22",
        "RAB11A","RAB1A","RPTOR","S100A8","S100A9","SHC1","SIRT1","SIRT2","SIRT6",
        "SMAD2","SMAD4","SMYD3","SNAI1","SOD2","SPHK1","STAM2","STIM1","STK11",
        "TAB2","TAB3","TBC1D14","TBC1D9","TBK1","TFEB","TGFB1","THBS2","TNF",
        "TNFRSF10B","TNFSF10","TP53INP1","TP63","TP73","TRIM13","TRIM8","TSG101",
        "UBASH3B","UBQLN1","ULK1","ULK2","USP13","VPS51","ZC3H12A"
      ],
      species2Gene: [ /* ... */ "AKT3","APP","ATG5","ATG7","ATG9A","BBC3","BCL2L1","BCL2L11","BECN1","BIRC5","CCND1","CDKN2A","CLTC","CXCL12","DICER1","E2F1","EEF2K","EP300","EPHB2","FADD","FAS","FN1","MAPK14","MAPT","MDM2","MET","MITF","MTDH","MTOR","NDRG1","NFE2L2","NOS2","PIK3R2","PINK1","PKM","PTEN","SIRT1","SMAD2","SMAD4","SNAI1","SOD2","SQSTM1","TAB2","TGFB1","TNF","ULK1","ZC3H12A","BBC3" ],
      species3Gene: [ "APP","BCL2L1","BCL2L11","BECN1","CCND1","CTNNB1","GOLGA2","HSP90AA1","IKBKB","MAPK14","MET","MITF","MTOR","PDK1","PTEN","SIRT1","SMAD4","SNAI1","SOD2" ],
      species4Gene: ["COPZ1","PIK3R2","TP63"],
      species5Gene: ["CTNNB1","FAS","FN1","MDM2","NOS2"],
      species6Gene: ["PTEN"],
      species7Gene: ["DICER1"],
      species8Gene: ["MAPK14"],

      // cache config
      cachePrefix: 'ncNetwork_cache_',
      cacheTTL: 24 * 60 * 60 * 1000 // 24 hours
    };
  },
  computed: {
    effectiveSpeciesOptions() {
      if (this.speciesOptions && this.speciesOptions.length) {
        return this.speciesOptions.map(s => (typeof s === 'string' ? { value: s, label: s } : s));
      }
      return this.species.map(s => ({ value: s, label: s }));
    },
    // table filtering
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
  mounted() {
    this.initChart();

    const opts = this.effectiveSpeciesOptions;
    if (opts && opts.length > 0) {
      if (!this.currentSpecies) this.currentSpecies = opts[0].value;

      if (!this.geneList || this.geneList.length === 0) {
        this.activeSearchGenes = this.getGenesForSpecies(this.currentSpecies).slice();
      } else {
        this.activeSearchGenes = this.geneList.slice();
      }

      // load: prefer cache
      this.loadFromSpecies({ useCache: true }).catch(() => {});

      // preload
      if (this.autoPreload) this.preloadAllSpecies();
    } else {
      this.activeSearchGenes = this.geneList && this.geneList.length ? this.geneList.slice() : [];
    }

    window.addEventListener('resize', this.onResize);
  },
  beforeDestroy() {
    window.removeEventListener('resize', this.onResize);
    if (this.chart) { this.chart.dispose(); this.chart = null; }
  },
  methods: {
    initChart() {
      this.chart = echarts.init(this.$refs.chart);
    },
    onResize() { if (this.chart) this.chart.resize(); },

    // cache helpers
    cacheKeyForSpecies(species) { return `${this.cachePrefix}${encodeURIComponent(species)}`; },
    readCache(species) {
      try {
        const raw = localStorage.getItem(this.cacheKeyForSpecies(species));
        if (!raw) return null;
        const obj = JSON.parse(raw);
        if (!obj || !obj.ts || !obj.data) return null;
        if (Date.now() - obj.ts > this.cacheTTL) { localStorage.removeItem(this.cacheKeyForSpecies(species)); return null; }
        return obj.data;
      } catch (e) { console.warn('readCache err', e); return null; }
    },
    writeCache(species, data) {
      try { localStorage.setItem(this.cacheKeyForSpecies(species), JSON.stringify({ ts: Date.now(), data })); } catch(e) { console.warn('writeCache err', e); }
    },
    clearCacheForSpecies(species) { try { localStorage.removeItem(this.cacheKeyForSpecies(species)); } catch(e){} },
    clearAllCache() { try { for (const k of Object.keys(localStorage)) if (k.startsWith(this.cachePrefix)) localStorage.removeItem(k); } catch(e){} },

    async preloadAllSpecies() {
      const speciesList = this.effectiveSpeciesOptions.map(s=>s.value).filter(s => s && s !== this.currentSpecies);
      for (const sp of speciesList) {
        const cached = this.readCache(sp);
        if (cached && Array.isArray(cached) && cached.length) continue;
        this.fetchAndCacheSpecies(sp).catch(()=>{});
      }
    },
    async fetchAndCacheSpecies(species) {
      const url = `${this.apiBase}/auto/nc/species?name=${encodeURIComponent(species)}`;
      const res = await axios.get(url);
      const data = Array.isArray(res.data) ? res.data : [];
      this.writeCache(species, data);
      return data;
    },

    async loadFromSpecies(opts = { useCache: true, forceRefresh: false }) {
      if (!this.currentSpecies) { this.error = 'Please select species first.'; return; }
      const species = this.currentSpecies;
      try {
        this.error = null;
        if (opts.useCache && !opts.forceRefresh) {
          const cached = this.readCache(species);
          if (cached && Array.isArray(cached)) {
            this.rawEdges = cached;
            const { nodes, links } = this.buildNcGraph(this.rawEdges);
            this.currentNodes = nodes.map(n=>Object.assign({}, n));
            this.currentLinks = links.map(l=>Object.assign({}, l));
            this.renderGraph(nodes, links);
            return { from: 'cache', data: cached };
          }
        }

        const url = `${this.apiBase}/auto/nc/species?name=${encodeURIComponent(species)}`;
        const res = await axios.get(url);
        const data = Array.isArray(res.data) ? res.data : [];
        this.rawEdges = data;
        this.writeCache(species, data);
        const { nodes, links } = this.buildNcGraph(this.rawEdges);
        this.currentNodes = nodes.map(n=>Object.assign({}, n));
        this.currentLinks = links.map(l=>Object.assign({}, l));
        this.renderGraph(nodes, links);
        return { from: 'network', data };
      } catch (err) {
        console.error(err);
        this.error = '加载数据失败: ' + (err && err.message ? err.message : String(err));
        throw err;
      }
    },

    getGenesForSpecies(speciesName) {
      if (!speciesName) return [];
      const idx = this.species.indexOf(speciesName);
      if (idx === -1) return [];
      const prop = `species${idx + 1}Gene`;
      return (this[prop] && Array.isArray(this[prop])) ? this[prop] : [];
    },

    onSpeciesChange() {
      this.selectedGene = '';
      this.$nextTick(()=>{ const el = this.$el.querySelector('input[list="geneOptions"]'); if (el) { el.value=''; el.dispatchEvent(new Event('input', { bubbles:true })); } });

      const localGenes = this.getGenesForSpecies(this.currentSpecies);
      if (localGenes && localGenes.length) {
        if (this.geneList && this.geneList.length) {
          const geneSet = new Set(localGenes.map(x=>x.toUpperCase()));
          this.activeSearchGenes = this.geneList.filter(g => geneSet.has(g.toUpperCase())).slice();
        } else this.activeSearchGenes = localGenes.slice();
      } else this.activeSearchGenes = (this.geneList && this.geneList.length) ? this.geneList.slice() : [];

      this.loadFromSpecies({ useCache: true }).catch(()=>{});
      this.restoreGraphStyle();
    },

    onSourceChange() {
      // preserve pattern - not used heavily here but keep placeholder
      this.restoreGraphStyle();
    },

    onGeneInput() {
      if (this.selectedGene && this.selectedGene.trim() !== '') this.restoreGraphStyle();
    },
    resetAndOpenList() { this.selectedGene=''; this.$nextTick(()=>{ const el = this.$el.querySelector('input[list="geneOptions"]'); if (el) el.dispatchEvent(new Event('input')); }); },

    onGeneChange() {
      const g = (this.selectedGene||'').trim();
      if (!g) { this.clearSelection(); return; }
      this.highlightSelected(g);
      this.$nextTick(()=>{ const el = this.$el.querySelector('.result-table-wrap'); if (el) el.scrollIntoView({behavior:'smooth', block:'start'}); });
    },

    clearSelection() { this.selectedGene=''; this.restoreGraphStyle(); },

    // build graph from edgeList
    buildNcGraph(edgeList) {
      if (!Array.isArray(edgeList)) edgeList = [];
      const nodeMap = new Map();
      const links = [];
      const edgeSet = new Set();

      const ensureNode = (name, category) => {
        if (!nodeMap.has(name)) {
          nodeMap.set(name, {
            name,
            category, // 0: miRNA, 1: gene
            value: 0,
            symbolSize: this.minNodeSize,
            draggable: true
          });
        }
      };

      for (const item of edgeList) {
        const mir = (item.miRNA || '').toString().trim();
        const tg  = (item.targetGene || '').toString().trim();
        if (!mir || !tg) continue;
        const edgeKey = `${mir}|||${tg}`;
        if (edgeSet.has(edgeKey)) continue;
        edgeSet.add(edgeKey);

        ensureNode(mir, 0);
        ensureNode(tg, 1);
        nodeMap.get(mir).value += 1;
        nodeMap.get(tg).value += 1;

        links.push({
          source: mir,
          target: tg,
          info: item.referencesPMID || '',
          raw: item,
          // subdued link color; we'll use gradient later if needed
          lineStyle: { color: '#cbd5e1' }
        });
      }

      const nodes = Array.from(nodeMap.values());
      if (nodes.length > 0) {
        let minV = Infinity, maxV = -Infinity;
        for (const n of nodes) {
          if (n.value < minV) minV = n.value;
          if (n.value > maxV) maxV = n.value;
        }
        if (minV === Infinity) { minV = 0; maxV = 0; }
        const minSize = Math.max(6, this.minNodeSize || 8);
        const maxSize = Math.max(minSize + 1, this.maxNodeSize || 36);
        const range = (maxV === minV) ? 1 : (maxV - minV);
        for (const n of nodes) {
          const normalized = (n.value - minV) / range;
          n.symbolSize = Math.round(minSize + normalized * (maxSize - minSize));
          // miRNA: orange fill, gene: white fill with blue border (align style)
          if (n.category === 0) {
            n.itemStyle = { color: '#fff7ed', borderColor: '#ff8c00', borderWidth: 2, opacity: 1 };
            n.label = { show: true, position: 'right', formatter: '{b}', color: '#ff8c00', fontSize: 11, fontWeight: 600, distance: 8,  backgroundColor: 'white', // 或 #ffffff
              padding: [2, 4], // 上下2px、左右4px内边距
              borderRadius: 2, // 可选：圆角，更美观
              };
          } else {
            n.itemStyle = { color: '#ffffff', borderColor: '#2a5eaa', borderWidth: 2, opacity: 1 };
            n.label = { show: true, position: 'right', formatter: '{b}', color: '#2a5eaa', fontSize: 11, fontWeight: 600, distance: 8,  backgroundColor: 'white', // 或 #ffffff
              padding: [2, 4], // 上下2px、左右4px内边距
              borderRadius: 2, // 可选：圆角，更美观
            };
          }
        }
      }

      return { nodes, links };
    },

    renderGraph(nodes, links) {
      if (!this.chart) this.initChart();

      // in-chart graphic legend (matches TF component style)
      const graphicLegend = [
        {
          type: 'group',
          right: 18,
          top: '8%',
          children: [
            { type: 'circle', shape: { cx: 0, cy: 0, r: 8 }, style: { fill: '#fff7ed', stroke: '#ff8c00', lineWidth: 2 } },
            { type: 'text', left: 18, top: -8, style: { text: 'miRNA', fill: '#ff8c00', font: '12px Microsoft YaHei' } },

            { type: 'circle', top: 26, shape: { cx: 0, cy: 26, r: 8 }, style: { fill: '#ffffff', stroke: '#2a5eaa', lineWidth: 2 } },
            { type: 'text', left: 18, top: 26, style: { text: 'Target gene', fill: '#2a5eaa', font: '12px Microsoft YaHei' } }
          ]
        }
      ];

      const option = {
        backgroundColor: '#fff',
        tooltip: {
          formatter: params => {
            if (params.dataType === 'edge') {
              const raw = params.data.raw || {};
              return [
                `<b>${raw.miRNA || params.data.source} → ${raw.targetGene || params.data.target}</b>`,
                raw.supportType ? `Support: ${raw.supportType}` : '',
                raw.referencesPMID ? `PMID: ${raw.referencesPMID}` : ''
              ].filter(Boolean).join('<br/>');
            } else {
              return `<b>${params.data.name}</b><br/>Degree: ${params.data.value || 0}`;
            }
          }
        },
        graphic: graphicLegend,
        series: [{
          name: 'miRNA-Target Network',
          type: 'graph',
          layout: 'force',
          data: nodes,
          links: links,
          categories: [{ name: 'miRNA' }, { name: 'Target gene' }],
          roam: true,
          focusNodeAdjacency: true,
          zoom: 0.6,
          edgeSymbol: ['none','arrow'],
          edgeSymbolSize: 8,
          lineStyle: { width: 1.0, curveness: 0.04, opacity: 0.9 },
          force: { repulsion: 100, edgeLength: [40, 120] },
          label: { show: false } // per-node label controls visibility
        }]
      };

      this.chart.setOption(option, true);
    },

// ---------------------- 更饱和的渐变生成器 ----------------------
    makeGradientColor(baseHex) {
      // 将 amount 调小会使渐变的浅色部分更接近 baseHex（即整体更暗/饱和）
      const amount = 0.30; // 原来你用 0.55 -> 改为 0.30 更深
      try {
        let h = baseHex.replace('#','');
        if (h.length === 3) h = h.split('').map(c => c + c).join('');
        const r = parseInt(h.substring(0,2),16);
        const g = parseInt(h.substring(2,4),16);
        const b = parseInt(h.substring(4,6),16);
        const mix = (v) => Math.round(v + (255 - v) * amount);
        const rr = mix(r), gg = mix(g), bb = mix(b);
        const toHex = (v) => ('0' + v.toString(16)).slice(-2);
        const light = `#${toHex(rr)}${toHex(gg)}${toHex(bb)}`;
        return new echarts.graphic.LinearGradient(0, 0, 1, 0, [
          { offset: 0, color: light },
          { offset: 1, color: baseHex }
        ]);
      } catch (e) {
        return baseHex;
      }
    },

// ---------------------- 高亮逻辑：加深并加宽高亮线条 ----------------------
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
      if (![...this.currentNodes].some(n => n.name === g)) {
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
        const borderColor = (n.itemStyle && n.itemStyle.borderColor) ? n.itemStyle.borderColor : '#94a3b8';
        const fill = (n.itemStyle && n.itemStyle.color) ? n.itemStyle.color : '#ffffff';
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

        // choose base color based on Function (保持红/蓝含义不动)
        const baseColor = (l.raw && l.raw.Function && l.raw.Function.toLowerCase() === 'activation')
          ? this.colorActivation
          : (l.raw && l.raw.Function && l.raw.Function.toLowerCase() === 'repression')
            ? this.colorRepression
            : this.colorOther;

        const grad = this.makeGradientColor(baseColor);

        return Object.assign({}, l, {
          lineStyle: Object.assign({}, l.lineStyle || {}, {
            color:  isH ? '#9b9da4' : '#bbbebe',
            // 更强对比：高亮时 opacity 更高并加宽；非高亮时更浅
            opacity: isH ? 1.0 : 0.04,
            width: isH ? 1.0 : 0.6,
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

// ---------------------- 恢复样式：把默认线条设为略浅但可见 ----------------------
    restoreGraphStyle() {
      if (!this.chart) return;
      const restoredNodes = this.currentNodes.map(n => Object.assign({}, n, {
        itemStyle: Object.assign({}, n.itemStyle || {}, { color: n.itemStyle && n.itemStyle.color ? n.itemStyle.color : '#ffffff', opacity: 1, borderColor: n.itemStyle && n.itemStyle.borderColor ? n.itemStyle.borderColor : '#2a5eaa' }),
        label: Object.assign({}, n.label || {}, { show: n.label && n.label.show ? true : true, color: n.label && n.label.color ? n.label.color : (n.itemStyle && n.itemStyle.borderColor ? n.itemStyle.borderColor : '#2a5eaa') })
      }));
      const restoredLinks = this.currentLinks.map(l => {
        const baseColor = (l.raw && l.raw.Function && l.raw.Function.toLowerCase() === 'activation') ? this.colorActivation
          : (l.raw && l.raw.Function && l.raw.Function.toLowerCase() === 'repression') ? this.colorRepression
            : this.colorOther;
        const grad = this.makeGradientColor(baseColor);
        return Object.assign({}, l, {
          lineStyle: Object.assign({}, l.lineStyle || {}, { color: grad, opacity: 0.9, width: 1.0, curveness: (l.lineStyle && typeof l.lineStyle.curveness !== 'undefined') ? l.lineStyle.curveness : 0.02 })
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
      const rows = [['miRNA','Target','Support','PMID']];
      for (const r of this.filteredLinksSorted) {
        const support = (r.raw && r.raw.supportType) ? r.raw.supportType.replace(/,/g,';') : '';
        rows.push([r.source, r.target, support, r.info || '']);
      }
      const csv = rows.map(r => r.map(c => `"${String(c).replace(/"/g,'""')}"`).join(',')).join('\n');
      const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url;
      a.download = `${this.selectedGene || 'filtered'}_miRNA_interactions.csv`;
      document.body.appendChild(a);
      a.click();
      setTimeout(() => { URL.revokeObjectURL(url); a.remove(); }, 5000);
    }
  }
};
</script>

<style scoped>
/* style aligned to the TF component you completed earlier */
.tf-network-wrap {
  display: flex;
  flex-direction: column;
  background: #ffffff;
  padding: 20px;
  border-radius: 16px;
  box-shadow: 0 4px 14px rgba(0,0,0,0.06);
}

/* header area kept small in this component */
.controls {
  width: 95%;
  padding: 12px 14px;
  background: #f8fafc;
  border: 1px solid #e6eefc;
  border-radius: 12px;
  display: flex;
  position: sticky;
  top: 60px;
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
.dot.miRNA { background: linear-gradient(90deg,#fff7ed,#ffedd5); border: 1px solid #ff8c00; }
.dot.gene  { background: linear-gradient(90deg,#e6f0ff,#dbeafe); border: 1px solid #2a5eaa; }

/* chart */
.tf-network-chart {
  width: 100%;
  height: 780px;
  border-radius: 12px;
  border: 1px solid #eef6ff;
  background: #ffffff;
  margin-top: 10px;
  box-shadow: 0 6px 18px rgba(20,54,120,0.03);
}

/* table */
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
  display:flex;
  justify-content:space-between;
  align-items:center;
  margin-bottom:8px;
}

.table-header h3 {
  margin:0; font-size:16px; color:#0f172a;
}
.table-header .muted { color:#3b82f6; font-weight:600; }

.table-actions .small {
  padding:6px 10px;
  border-radius:8px;
  border:none;
  margin-left:8px;
  cursor:pointer;
  background:#e6f0ff;
  color:#0f172a;
}
.table-actions .small.primary {
  background:#0f172a; color:#fff;
}

.result-table {
  width:100%; border-collapse:collapse; font-size:13px; color:#0f172a;
}
.result-table thead th {
  text-align:left; padding:10px 12px; background:linear-gradient(90deg,#eaf4ff,#f8fbff); color:#08306b; font-weight:700; border-bottom:1px solid #e6f0ff;
}
.result-table tbody td { padding:10px 12px; border-bottom:1px dashed #eef6ff; font-size: 16px;text-align: left}
.result-table tbody tr:nth-child(even) { background:#ffffff; }
.result-table tbody tr:nth-child(odd) { background:#fbfdff; }
.result-table tbody tr.hover { background:linear-gradient(90deg,#eef8ff,#f8fcff); }

.mono { font-family: ui-monospace, SFMono-Regular, Menlo, Monaco, "Roboto Mono", monospace; }
.mi-name { color:#b45309; font-weight:600; }
.tg-name { color:#1e40af; font-weight:600; }

.table-footer { padding-top:8px; color:#475569; font-size:13px; }

.error { color:#b00020; text-align:center; padding:12px; font-weight:600; }
</style>
