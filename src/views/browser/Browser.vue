<template>
  <div class="browser">

    <!-- Title -->
    <div class="gene-browser-title">
      <p>Autophagy-Associated Genes</p>
    </div>

    <div
      class="summary"
      v-loading="loadingShow"
      element-loading-text="data loading..."
    >

      <!-- ================= Filter Panel ================= -->
      <div class="filter-panel">

        <span
          v-if="isInitState"
          class="init-state-tag"
        >
          All autophagy-associated genes (Homo sapiens)
        </span>

        <el-checkbox-button
          v-model="onlyCore"
          :disabled="isGeneLocked"
          style="margin-left: 20px"
        >
          Core autophagy genes
        </el-checkbox-button>

        <el-select
          v-model="selectedPhase"
          clearable
          placeholder="Filter by PAHSE"
          class="phase-select"
          :disabled="isGeneLocked"
        >
          <el-option
            v-for="p in pahseOptions"
            :key="p"
            :label="p"
            :value="p"
          />
        </el-select>

        <el-autocomplete
          v-model="geneKeyword"
          :fetch-suggestions="querySearchGene"
          placeholder="Search gene symbol"
          clearable
          class="gene-search"
          @select="handleGeneSelect"
        />
      </div>
      <!-- ================================================= -->

      <!-- ================= Table ================= -->
      <div class="summary-table">

        <!-- Footnote + Export -->
        <div class="table-toolbar">
          <div class="table-footnote">
            Core autophagy genes were curated based on experimental evidence from the literature,
            including genetic perturbation, biochemical validation, and functional assays directly
            implicating these genes in autophagy regulation.
          </div>

          <div class="export-buttons">
            <el-button
              size="mini"
              plain
              icon="el-icon-download"
              @click="exportTable('csv')"
            >
              CSV
            </el-button>
            <el-button
              size="mini"
              plain
              icon="el-icon-download"
              @click="exportTable('tsv')"
            >
              TSV
            </el-button>
          </div>
        </div>

        <el-table
          :data="datashow"
          border
          stripe
          style="width: 100%; min-height: 638px"
        >
          <!-- Gene Symbol -->
          <el-table-column
            prop="symbol"
            label="Gene Symbol"
            min-width="140"
            v-slot:default="scope"
          >
            <router-link
              :to="{
                path: '/geneDetail',
                query: {
                  gene: scope.row.symbol,
                  species: 'Homo sapiens'
                }
              }"
            >
              {{ scope.row.symbol }}
            </router-link>
          </el-table-column>

          <!-- Autophagy Category -->
          <el-table-column
            label="Autophagy Category"
            min-width="260"
            v-slot:default="scope"
          >
            <span
              :class="scope.row.core_GENE === 'Y'
                ? 'core-gene-text'
                : 'associated-gene-text'"
            >
              {{ scope.row.core_GENE === 'Y'
              ? 'Core autophagy gene'
              : 'Autophagy-associated gene' }}
            </span>
          </el-table-column>

          <el-table-column
            label="NCBI ID"
            min-width="120"
            v-slot:default="scope"
          >
            <a
              v-if="scope.row.ensembl_ID"
              :href="`https://www.ncbi.nlm.nih.gov/gene/${scope.row.ensembl_ID}`"
              target="_blank"
              rel="noopener noreferrer"
              class="ncbi-link"
            >
              {{ scope.row.ensembl_ID }}
            </a>
            <span v-else>-</span>
          </el-table-column>

          <el-table-column
            prop="pahse"
            label="PAHSE"
            min-width="180"
          />

          <el-table-column
            label="Annotation"
            min-width="520"
            v-slot:default="scope"
          >
            <div class="annotation-cell">
              <div
                :class="[
                  'annotation-text',
                  { expanded: isExpanded(scope.$index) }
                ]"
              >
                {{ scope.row.annotation }}
              </div>
              <span
                v-if="isLongText(scope.row.annotation)"
                class="annotation-toggle"
                @click="toggleExpand(scope.$index)"
              >
                <i
                  :class="isExpanded(scope.$index)
                    ? 'el-icon-arrow-up'
                    : 'el-icon-arrow-down'"
                />
              </span>
            </div>
          </el-table-column>
        </el-table>

        <el-pagination
          class="table-pagination"
          background
          layout="prev, pager, next, total"
          :page-size="pagesize"
          :current-page="currentPage + 1"
          :total="filteredData.length"
          @current-change="page"
        />
      </div>
    </div>
  </div>
</template>

<script>
export default {
  name: 'Browser',

  data () {
    return {
      rawData: [],
      filteredData: [],
      datashow: [],
      totalPage: [],

      pagesize: 10,
      currentPage: 0,

      loadingShow: false,

      onlyCore: false,
      selectedPhase: '',
      geneKeyword: '',

      pahseOptions: [],
      allgene: [],

      expandedRowSet: new Set()
    }
  },

  computed: {
    /* 🔒 单基因搜索锁 */
    isGeneLocked () {
      return !!this.geneKeyword
    },

    /* 初始化状态 */
    isInitState () {
      return (
        !this.geneKeyword &&
        !this.selectedPhase &&
        !this.onlyCore
      )
    }
  },

  created () {
    this.loadingShow = true

    this.$http
      .get('http://121.37.88.191:8990/args/Species/Homo sapiens')
      .then(res => {
        this.rawData = res.data.filter(
          i => i.pahse && i.pahse !== '/'
        )

        const normalizePhase = p =>
          p
            .trim()
            .replace(/[–—]/g, '-')   // 统一各种 dash
            .replace(/\s+/g, ' ')    // 压缩多空格

        const pahseOrder = [
          'Initiation',
          'Nucleation-Elongation-Maturation',
          'Fusion',
          'Degradation'
        ]

        this.pahseOptions = [
          ...new Set(
            this.rawData.map(i => normalizePhase(i.pahse))
          )
        ].sort(
          (a, b) =>
            pahseOrder.indexOf(a) - pahseOrder.indexOf(b)
        )
        this.applyFilters()
      })

    this.$http
      .get('http://121.37.88.191:8990/args/homogene')
      .then(res => {
        this.allgene = res.data || []
        this.loadingShow = false
      })
  },

  watch: {
    onlyCore () {
      this.applyFilters()
    },
    selectedPhase () {
      this.applyFilters()
    },
    geneKeyword (val) {
      if (!val) this.applyFilters()
    }
  },

  methods: {
    exportTable (type) {
      const sep = type === 'tsv' ? '\t' : ','
      const header = [
        'Gene Symbol',
        'Autophagy Category',
        'NCBI ID',
        'PAHSE',
        'Annotation'
      ]

      const rows = this.filteredData.map(i => [
        i.symbol,
        i.core_GENE === 'Y'
          ? 'Core autophagy gene'
          : 'Autophagy-associated gene',
        i.ensembl_ID,
        i.pahse,
        `"${(i.annotation || '').replace(/"/g, '""')}"`
      ])

      const content =
        header.join(sep) + '\n' +
        rows.map(r => r.join(sep)).join('\n')

      const blob = new Blob([content], {
        type: 'text/plain;charset=utf-8;'
      })

      const name = `autophagy_genes_${type}.txt`
      const link = document.createElement('a')
      link.href = URL.createObjectURL(blob)
      link.download = name
      link.click()
      URL.revokeObjectURL(link.href)
    },

    applyFilters () {
      let data = [...this.rawData]

      // 🔒 Gene search
      if (this.geneKeyword) {
        const key = this.geneKeyword.toUpperCase()
        data = data.filter(
          i => i.symbol && i.symbol.toUpperCase() === key
        )
        this.setPage(data)
        return
      }

      // Phase
      if (this.selectedPhase) {
        data = data.filter(i => i.pahse === this.selectedPhase)
      }

      // Core
      if (this.onlyCore) {
        data = data.filter(i => i.core_GENE === 'Y')
      }

      this.setPage(data)
    },

    setPage (data) {
      this.filteredData = data
      this.totalPage = []

      const pageNum = Math.ceil(data.length / this.pagesize) || 1
      for (let i = 0; i < pageNum; i++) {
        this.totalPage[i] = data.slice(
          i * this.pagesize,
          (i + 1) * this.pagesize
        )
      }

      this.currentPage = 0
      this.datashow = this.totalPage[0] || []
      this.expandedRowSet.clear()
    },

    page (p) {
      this.currentPage = p - 1
      this.datashow = this.totalPage[this.currentPage]
    },

    querySearchGene (query, cb) {
      const res = this.allgene
        .filter(g => g.toUpperCase().includes(query.toUpperCase()))
        .map(g => ({ value: g }))
      cb(res)
    },

    handleGeneSelect (item) {
      this.geneKeyword = item.value
      this.applyFilters()
    },

    isExpanded (i) {
      return this.expandedRowSet.has(i)
    },
    toggleExpand (i) {
      this.expandedRowSet.has(i)
        ? this.expandedRowSet.delete(i)
        : this.expandedRowSet.add(i)
      this.expandedRowSet = new Set(this.expandedRowSet)
    },
    isLongText (t) {
      return t && t.length > 120
    }
  }
}
</script>

<style scoped>
/* ================= Layout ================= */
.browser {
  width: 1400px;
  margin: 0 auto;
  background: white;
  font-family: -apple-system, BlinkMacSystemFont,
  "Segoe UI", Roboto, "Helvetica Neue",
  Arial, "Noto Sans", sans-serif;
  color: #1f2937;
}

/* ================= Title ================= */
.gene-browser-title {
  padding: 30px 0 20px;
}

.gene-browser-title p {
  font-size: 26px;
  font-weight: 600;
  letter-spacing: 0.3px;
  color: #0f172a;
  border-left: 4px solid #2563eb;
  padding-left: 14px;
}

/* ================= Filter Panel ================= */
.filter-panel {
  display: flex;
  align-items: center;
  gap: 14px;
  margin: 10px 0 22px 20px;
  flex-wrap: wrap;
}

/* 初始化状态提示 */
.init-state-tag {
  font-size: 13px;
  color: #1e3a8a;
  background: #eef2ff;
  padding: 6px 12px;
  border-radius: 4px;
  font-weight: 500;
  border: 1px solid #c7d2fe;
}

/* Element 组件统一“科研风” */
.el-checkbox-button__inner {
  font-size: 13px;
  font-weight: 500;
  padding: 8px 14px;
}

.phase-select {
  width: 180px;
}

.gene-search {
  width: 260px;
}

/* disabled 时的明确“拉黑”感 */
.el-select.is-disabled .el-input__inner,
.el-autocomplete.is-disabled .el-input__inner {
  background-color: #f9fafb;
  color: #9ca3af;
  cursor: not-allowed;
}

/* ================= Table ================= */
.summary-table {
  width: 100%;
  margin: 0 auto;
}


.el-table {
  font-size: 14px;
}

.el-table th {
  background-color: #f8fafc;
  color: #0f172a;
  font-weight: 600;
  font-size: 13.5px;
}

.el-table td {
  font-size: 14px;
  color: #1f2937;
}

/* gene link */
.el-table a {
  color: #2563eb;
  font-weight: 500;
  text-decoration: none;
}

.el-table a:hover {
  text-decoration: underline;
}

/* ================= Category Text ================= */
.core-gene-text {
  font-weight: 600;
  color: #7c1d1d;
  letter-spacing: 0.2px;
}

.core-gene-text::before {
  content: "●";
  font-size: 10px;
  margin-right: 6px;
  color: #7c1d1d;
  vertical-align: middle;
}

.associated-gene-text {
  color: #4b5563;
  font-weight: 400;
}

/* ================= Annotation ================= */
.annotation-cell {
  display: flex;
  gap: 8px;
  align-items: flex-start;
}

.annotation-text {
  line-height: 1.55;
  font-size: 13.5px;
  color: #374151;
  display: -webkit-box;
  -webkit-line-clamp: 2;
  -webkit-box-orient: vertical;
  overflow: hidden;
}

.annotation-text.expanded {
  -webkit-line-clamp: unset;
}

.annotation-toggle {
  cursor: pointer;
  color: #6b7280;
  padding-top: 2px;
}

.annotation-toggle:hover {
  color: #2563eb;
}

/* ================= Pagination ================= */
.el-pagination {
  font-size: 13px;
}

.el-pagination .el-pager li {
  font-weight: 500;
  padding: 0 0 20px 0;
}

/* ================= Loading ================= */
.el-loading-text {
  font-size: 14px;
  letter-spacing: 0.3px;
}
/* ===== Table toolbar ===== */
.table-toolbar {
  display: flex;
  justify-content: space-between;
  align-items: flex-start;
  margin: 6px 0 10px;
  gap: 12px;
}

.table-footnote {
  max-width: 70%;
  font-size: 12.5px;
  line-height: 1.5;
  color: #475569;
}

.export-buttons {
  display: flex;
  gap: 8px;
}

.export-buttons .el-button {
  font-size: 12px;
}


</style>
