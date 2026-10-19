<template>
  <div class="sl-wrap">
    <div class="controls" style="z-index:0">
      <div style="width:100%;display:flex;flex-direction:column">
        <h2>Synthetic Lethality — AutophaAtlas</h2>
        <p class="subtitle">Source: <code></code> </p>
      </div>
    </div>
    <div>
<!--      <synthetic-lethal-network/>-->
    </div>

    <div class="controls">
      <label style="font-weight: 600; display:flex; align-items:center; gap:12px;">
        Gene:
        <!-- Element UI select: filterable, clearable, allow-create (lets user type custom value) -->
        <el-select
          ref="geneSelect"
          v-model="filterGene"
          filterable
          allow-create
          placeholder="type or select gene..."
          :popper-append-to-body="false"
          @change="onFilterChange"
          @clear="onClearGene"
          style="min-width:260px;"
        >
          <el-option
            v-for="g in presetGenes"
            :key="g"
            :label="g"
            :value="g"
          />
        </el-select>
      </label>

      <label style="font-weight:600;margin-left:12px">
        Cell line:
        <select v-model="filterCellLine" @change="onFilterChange">
          <option value="">All</option>
          <option v-for="t in cellLineOptions" :key="t" :value="t">{{ t }}</option>
        </select>
      </label>

      <div style="margin-left:auto;display:flex;gap:8px;align-items:center">
        <button @click="refreshData" class="btn primary">Refresh</button>
        <button @click="exportCSV" class="btn">Export CSV</button>
      </div>
    </div>

    <!-- stats + chart in one row -->
    <div class="sl-row">

      <!-- stats for top3 cell lines -->
      <div class="sl-stats">
        <strong>Top 3 Cell lines</strong>
        <table style="margin-top:6px; border-collapse: collapse; width:100%;">
          <thead>
          <tr>
            <th style="text-align:left;padding:6px 10px;">Cell line</th>
            <th style="text-align:right;padding:6px 10px;">Count</th>
          </tr>
          </thead>
          <tbody>
          <tr v-for="(item, idx) in top3CellLines" :key="item.name">
            <td style="padding:6px 10px;">{{ item.name }}</td>
            <td style="padding:6px 10px; text-align:right;">{{ item.count }}</td>
          </tr>
          <tr v-if="top3CellLines.length===0">
            <td colspan="2" style="padding:6px 10px;">No data</td>
          </tr>
          </tbody>
        </table>
      </div>

      <!-- chart -->
      <div ref="chart" class="sl-chart"></div>

    </div>


    <!-- result table -->
    <div v-if="filteredData.length" class="result-table-wrap">
      <div class="table-header">
        <h3>Filtered results <span class="muted">({{ filteredData.length }})</span></h3>
      </div>

      <table class="result-table">
        <thead>
        <tr>
          <th>Gene A</th>
          <th>Gene B</th>
          <th>GeminiSensitive</th>
          <th>Cell line</th>
        </tr>
        </thead>
        <tbody>
        <tr v-for="(r, idx) in pagedFiltered" :key="idx">
          <td class="mono geneA">{{ r.geneA }}</td>
          <td class="mono geneB">{{ r.geneB }}</td>
          <td>{{ r.geminiSensitive != null ? r.geminiSensitive : '-' }}</td>
          <td>{{ r.cellLine || '-' }}</td>
        </tr>
        </tbody>
      </table>

      <div class="table-footer">
        <div style="display:flex;align-items:center;gap:12px">
          <div>Showing {{ (page-1)*pageSize + 1 }} - {{ Math.min(page*pageSize, filteredData.length) }} of {{ filteredData.length }}</div>
          <div style="margin-left:auto;display:flex;gap:8px;align-items:center">
            <button class="btn" @click="prevPage" :disabled="page===1">Prev</button>
            <span>Page {{ page }} / {{ totalPages }}</span>
            <button class="btn" @click="nextPage" :disabled="page===totalPages">Next</button>
          </div>
        </div>
      </div>
    </div>

    <div v-if="error" class="error">{{ error }}</div>
    <div v-if="loading" class="loading">loading…</div>
  </div>
</template>

<script>
import axios from 'axios';
import * as echarts from 'echarts';
import SyntheticLethalNetwork from "./SyntheticLethalNetwork.vue";

// simple debounce helper
function debounce(fn, ms=300) {
  let t;
  return function(...args) {
    clearTimeout(t);
    t = setTimeout(()=> fn.apply(this, args), ms);
  };
}

export default {
  name: 'SynthLethalModule',
  components: {SyntheticLethalNetwork},
  props: {
    apiUrl: { type: String, default: 'http://121.37.88.191:8990/sl/search' },
    pageSize: { type: Number, default: 50 },
    cacheTTL: { type: Number, default: 24 * 60 * 60 * 1000 },
    initialGene: { type: String, default: 'ABL1' }
  },
  data() {
    return {
      // fixed preset gene list (as requested)
      presetGenes: [
        "ABL1","VCP","TP73","PRKDC","EP300","IL2","HSF1","USP10","CDKN2D","CHEK1","SIRT6","SIRT1"
      ],

      loading: false,
      error: null,
      rawData: [],      // raw rows array from backend
      normalized: [],   // normalized records
      chart: null,
      filterGene: '',
      filterCellLine: '',
      page: 1
    };
  },
  computed: {
    cellLineOptions() {
      const s = new Set();
      for (const it of this.normalized) if (it.cellLine) s.add(it.cellLine);
      return Array.from(s).sort();
    },
    filteredData() {
      const g = (this.filterGene || '').trim().toUpperCase();
      const t = (this.filterCellLine || '').trim();
      return this.normalized.filter(it => {
        const matchGene = !g || ((it.geneA && it.geneA.toUpperCase().includes(g)) || (it.geneB && it.geneB.toUpperCase().includes(g)));
        const matchCell = !t || (it.cellLine === t);
        return matchGene && matchCell;
      });
    },
    pagedFiltered() {
      const start = (this.page-1) * this.pageSize;
      return this.filteredData.slice(start, start + this.pageSize);
    },
    totalPages() {
      return Math.max(1, Math.ceil(this.filteredData.length / this.pageSize));
    },
    // top 3 cell lines by count in current normalized list
    top3CellLines() {
      const counts = {};
      for (const it of this.normalized) {
        const c = it.cellLine || 'Unknown';
        counts[c] = (counts[c] || 0) + 1;
      }
      const arr = Object.keys(counts).map(k => ({ name: k, count: counts[k] }));
      arr.sort((a,b)=>b.count - a.count);
      return arr.slice(0,3);
    }
  },
  mounted() {
    this.initChart();
    if (!this.filterGene && this.initialGene) this.filterGene = this.initialGene;
    // debounce input handling
    this._onFilterInputDebounced = debounce(() => this.onFilterChange(), 300);
    // initial load
    if (this.filterGene) this.loadWithCache({ useCache: true, gene: this.filterGene });
    window.addEventListener('resize', this.onResize);
  },
  beforeDestroy() {
    window.removeEventListener('resize', this.onResize);
    if (this.chart) { this.chart.dispose(); this.chart = null; }
  },
  methods: {
    cacheKey(gene) {
      const g = (gene || '').trim().toUpperCase() || '__ALL__';
      return `sl_cache_${g}`;
    },
    readCache(gene) {
      try {
        const raw = localStorage.getItem(this.cacheKey(gene));
        if (!raw) return null;
        const obj = JSON.parse(raw);
        if (!obj || !obj.ts || !obj.data) return null;
        if ((Date.now() - obj.ts) > this.cacheTTL) {
          localStorage.removeItem(this.cacheKey(gene));
          return null;
        }
        return obj.data;
      } catch (e) { return null; }
    },
    writeCache(gene, data) {
      try { localStorage.setItem(this.cacheKey(gene), JSON.stringify({ ts: Date.now(), data })); } catch(e){/*ignore*/}
    },

    async loadWithCache(opts = { useCache: true, gene: '' }) {
      const gene = (opts.gene || this.filterGene || '').trim();
      if (!gene) {
        this.rawData = []; this.normalized = []; this.renderChart(); return;
      }
      this.loading = true; this.error = null;
      try {
        if (opts.useCache) {
          const c = this.readCache(gene);
          if (c && Array.isArray(c)) {
            this.rawData = c;
            this.normalizeAll();
            this.renderChart();
            this.loading = false;
            return;
          }
        }
        const res = await axios.get(this.apiUrl, { params: { gene } });
        // backend returns { total, gene, rows: [ ... ] }
        let data = [];
        if (res.data) {
          if (Array.isArray(res.data)) data = res.data;
          else if (Array.isArray(res.data.rows)) data = res.data.rows;
          else if (Array.isArray(res.data.data)) data = res.data.data;
        }
        this.rawData = data;
        this.writeCache(gene, data);
        this.normalizeAll();
        this.renderChart();
        this.loading = false;
      } catch (err) {
        console.error(err);
        this.error = 'Failed to load synthetic lethal data: ' + (err && err.message ? err.message : String(err));
        this.loading = false;
      }
    },

    async refreshData() {
      this.page = 1;
      await this.loadWithCache({ useCache: false, gene: this.filterGene });
    },

    // tolerant field getter
    _getField(obj, ...candidates) {
      for (const n of candidates) {
        if (obj[n] !== undefined) return obj[n];
      }
      return undefined;
    },

    normalizeItem(item) {
      if (!item || typeof item !== 'object') return null;
      const geneA = this._getField(item, 'geneA', 'GeneA', 'gene_a', 'geneA') || null;
      const geneB = this._getField(item, 'geneB', 'GeneB', 'gene_b', 'geneB') || null;
      // gemini could come as 'geminisensitive' (lowercase) per your example
      const gsRaw = this._getField(item, 'geminisensitive', 'geminiSensitive', 'gemini_sensitive', 'GEMINIsensitive', 'GEMINI') ;
      let geminiSensitive = null;
      if (gsRaw !== undefined && gsRaw !== null && gsRaw !== '') {
        const num = Number(gsRaw);
        geminiSensitive = Number.isNaN(num) ? String(gsRaw) : num;
      }
      const cellLine = this._getField(item, 'cellline', 'cellLine', 'Cellline', 'cell_line') || null;
      return {
        geneA: geneA ? String(geneA).trim() : null,
        geneB: geneB ? String(geneB).trim() : null,
        geminiSensitive,
        cellLine: cellLine ? String(cellLine).trim() : null,
        raw: item
      };
    },

    normalizeAll() {
      this.normalized = (this.rawData || []).map(it => this.normalizeItem(it)).filter(Boolean);
      this.page = 1;
    },

    initChart() {
      this.chart = echarts.init(this.$refs.chart);
    },
    onResize() { if (this.chart) this.chart.resize(); },

    renderChart() {
      if (!this.chart) this.initChart();
      const counts = {};
      for (const it of this.normalized) {
        const t = it.cellLine || 'Unknown';
        counts[t] = (counts[t] || 0) + 1;
      }
      const cellLines = Object.keys(counts).sort((a,b)=>counts[b]-counts[a]);
      const values = cellLines.map(t => counts[t]);

      const option = {
        backgroundColor: '#fff',
        title: { text: 'Count by Cell line', left: 'center', textStyle: { color: '#0f172a', fontSize: 14 } },
        tooltip: { trigger: 'axis', axisPointer: { type: 'shadow' } },
        xAxis: { type: 'category', data: cellLines, axisLabel: { rotate: 45, interval:0 } },
        yAxis: { type: 'value' },
        grid: { left: '8%', right: '6%', bottom: 120 },
        series: [{
          type: 'bar',
          data: values,
          itemStyle: {
            color: new echarts.graphic.LinearGradient(0,0,1,0, [
              { offset: 0, color: '#bfdbfe' },
              { offset: 1, color: '#2563eb' }
            ])
          },
          emphasis: { itemStyle: { color: '#1e40af' } }
        }]
      };

      this.chart.setOption(option, true);
      this.chart.off('click');
      this.chart.on('click', params => {
        if (params && params.name) {
          this.filterCellLine = params.name === 'Unknown' ? '' : params.name;
          this.onFilterChange();
          this.$nextTick(()=> {
            const el = this.$el.querySelector('.result-table-wrap');
            if (el) el.scrollIntoView({ behavior: 'smooth', block: 'start' });
          });
        }
      });
    },

    // input handlers
    onFilterInput() {
      // debounce backend calls; also update chart only after normalization
      this._onFilterInputDebounced();
    },
    onFilterChange() {
      this.page = 1;
      const g = (this.filterGene || '').trim();
      if (g.length > 0) {
        this.loadWithCache({ useCache: true, gene: g });
      } else {
        this.rawData = [];
        this.normalized = [];
        this.renderChart();
      }
    },
    onClearGene() {
      // when cleared via clear button
      this.filterGene = '';
      this.onFilterChange();
    },

    prevPage() { if (this.page>1) this.page--; },
    nextPage() { if (this.page < this.totalPages) this.page++; },

    exportCSV() {
      const rows = [['geneA','stageGeneA','geneB','stageGeneB','geminiSensitive','cellLine']];
      for (const r of this.filteredData) {
        rows.push([r.geneA||'', r.stageGeneA||'', r.geneB||'', r.stageGeneB||'', r.geminiSensitive!=null?r.geminiSensitive:'', r.cellLine||'']);
      }
      const csv = rows.map(r => r.map(c => `"${String(c).replace(/"/g,'""')}"`).join(',')).join('\n');
      const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url;
      a.download = `sl_filtered_export_${(this.filterGene||'all')}.csv`;
      document.body.appendChild(a);
      a.click();
      setTimeout(()=> { URL.revokeObjectURL(url); a.remove(); }, 3000);
    }
  }
};
</script>

<style scoped>
/* reuse the same visual language as your completed component */
.sl-wrap {
  display:flex;
  flex-direction:column;
  background: #fff;
  padding: 20px;
  border-radius: 12px;
  box-shadow: 0 6px 18px rgba(20,54,120,0.03);
}

/* header */
.sl-wrap h2 { font-size: 20px; margin:0; color:#153e75; }
.subtitle { margin:4px 0 0; color:#6b7280; font-size:13px }

/* controls */
.controls {
  width:95%;
  padding:12px 14px;
  background:#f8fafc;
  border:1px solid #e6eefc;
  border-radius:12px;
  display:flex;
  align-items:center;
  gap:12px;
  flex-wrap:wrap;
  margin-bottom:16px;
}

.controls input, .controls select {
  padding:6px 10px;
  border-radius:8px;
  border:1px solid #dbeafe;
  outline:none;
  background:#fff;
  font-size:13px;
}

.controls input:focus, .controls select:focus {
  box-shadow:0 0 0 6px rgba(96,165,250,0.08);
  border-color:#60a5fa;
}

.btn {
  padding:6px 10px;
  border-radius:8px;
  border:none;
  cursor:pointer;
  background:#e6f0ff;
  color:#0f172a;
}
.btn.primary { background:#0f172a;color:#fff; }

.sl-chart {
  width:80%;
  height:360px;
  border-radius:10px;
  border:1px solid #eef6ff;
  background:#fff;
  margin-top:10px;
}

.result-table-wrap {
  margin-top:18px;
  width:100%;
  background:#fbfdff;
  border:1px solid #e6f0ff;
  border-radius:10px;
  padding:12px;
}
.sl-row {
  display: flex;
  align-items: flex-start;
  gap: 24px;
  width: 100%;
  margin-top: 12px;
}

.sl-stats {
  flex: 0 0 260px;   /* 左侧固定宽度 */
  margin-top: 60px;
}

.sl-chart {
  flex: 1;          /* 右侧自动撑满 */
  height: 360px;
}

.result-table { width:100%; border-collapse:collapse; font-size:13px; color:#0f172a; }
.result-table thead th { text-align:left; padding:10px; background:linear-gradient(90deg,#eaf4ff,#f8fbff); color:#08306b; font-weight:700; border-bottom:1px solid #e6f0ff; }
.result-table tbody td { padding:10px; border-bottom:1px dashed #eef6ff; }
.mono { font-family: ui-monospace, SFMono-Regular, Menlo, Monaco, "Roboto Mono", monospace; }
.geneA { color:#1e40af; font-weight:600; }
.geneB { color:#b45309; font-weight:600; }

.table-footer { padding-top:8px; color:#475569; font-size:13px; display:flex; align-items:center; gap:8px; justify-content:space-between; }

.error { color:#b00020; text-align:center; padding:12px; font-weight:600; }
.loading { color:#2563eb; text-align:center; padding:8px; font-weight:600; }
</style>
