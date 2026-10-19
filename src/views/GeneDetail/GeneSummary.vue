<template>
  <div class="gene-summary">
    <div class="header">
      <h2 class="title">{{ geneSymbol }} Gene Information</h2>
      <p class="species">Species: <span style="font-style: italic">{{ speciesName }}</span></p>
    </div>

    <!-- ✅ 骨架屏 -->
    <el-skeleton v-if="loading" animated>
      <template slot="template">
        <el-skeleton-item variant="h1" style="width: 40%" />
        <el-skeleton-item variant="text" style="width: 20%" />
        <el-skeleton-item
          v-for="i in 6"
          :key="i"
          variant="rect"
          style="height: 48px; margin-top: 12px;"
        />
        <el-skeleton-item
          variant="rect"
          style="height: 200px; margin-top: 20px;"
        />
      </template>
    </el-skeleton>

    <div v-else-if="error" class="error">{{ error }}</div>

    <div v-else class="summary-content">
      <div class="info-grid">
        <div class="info-item">
          <span class="label">Ensembl ID:</span>
          <span class="value">{{ geneData.ensemblGeneId }}</span>
        </div>

        <div class="info-item">
          <span class="label">Entrez ID:</span>
          <span class="value">{{ geneData.entrezGeneId }}</span>
        </div>

        <div class="info-item">
          <span class="label">Gene Type:</span>
          <span class="value">{{ geneData.geneBiotype }}</span>
        </div>

        <!-- ✅ 同一行：染色体 + molecule + disease -->
        <!-- Chromosome -->
        <div class="info-item">
          <span class="label">Chromosome:</span>
          <span class="value">
    {{ chromosomeName }}: {{ startPosition }} - {{ endPosition }}
  </span>
        </div>

        <!-- Molecule Activity -->
        <div
          class="info-item"
          v-if="browserInfo.molecule_Activity"
        >
          <span class="label">Molecule Activity:</span>
          <span class="value">
    {{ browserInfo.molecule_Activity }}
  </span>
        </div>

        <!-- Disease / Function -->
        <div
          class="info-item"
          v-if="browserInfo.disease_or_Function"
        >
          <span class="label">Disease / Function:</span>
          <span class="value">
    {{ browserInfo.disease_or_Function }}
  </span>
        </div>
      </div>

      <div class="description-section">
        <h3 class="section-title">Gene Description</h3>
        <p class="description">{{ geneData.geneDescription }}</p>
      </div>

      <div class="summary-section">
        <h3 class="section-title">Gene Summary</h3>
        <p class="description">{{ geneData.geneSummary }}</p>
      </div>

      <div class="ids-section">
        <h3 class="section-title">Orthologous Genes</h3>
        <div class="ids-grid">
          <div class="id-item">
            <span class="id-label">Mus musculus ortholog:</span>
            <span class="id-value">{{ geneData.mmusculusHomologEnsemblGene || 'None' }}</span>
          </div>
          <div class="id-item">
            <span class="id-label">Macaca mulatta ortholog:</span>
            <span class="id-value">{{ geneData.mmulattaHomologEnsemblGene || 'None' }}</span>
          </div>
          <div class="id-item">
            <span class="id-label">Danio rerio ortholog:</span>
            <span class="id-value">{{ geneData.drerioHomologEnsemblGene || 'None' }}</span>
          </div>
        </div>
      </div>

      <!-- GO -->
      <div class="go-section">
        <h3 class="section-title">GO Functional Annotations</h3>

        <div class="filter-area" v-if="filteredData.length">
          <el-select v-model="selectedNamespace" placeholder="Select Namespace" style="width: 200px;">
            <el-option
              v-for="item in namespaceOptions"
              :key="item.value"
              :label="item.label"
              :value="item.value"
            />
          </el-select>
        </div>

        <div v-if="filteredData.length" class="go-table-container">
          <table class="go-table">
            <thead>
            <tr>
              <th class="go-header">GO ID</th>
              <th class="go-header">Function Name</th>
              <th class="go-header">Namespace</th>
            </tr>
            </thead>
            <tbody>
            <tr
              v-for="(term, index) in pagedData"
              :key="term.goId"
              :class="index % 2 === 0 ? 'even-row' : 'odd-row'"
            >
              <td class="go-cell go-id">
                <a
                  :href="`http://amigo.geneontology.org/amigo/term/${term.goId}`"
                  target="_blank"
                  class="go-link"
                >
                  {{ term.goId }}
                </a>
              </td>
              <td class="go-cell go-name">{{ term.name1006 }}</td>
              <td class="go-cell go-namespace">
                  <span class="namespace-tag" :class="getNamespaceClass(term.namespace1003)">
                    {{ getNamespaceText(term.namespace1003) }}
                  </span>
              </td>
            </tr>
            </tbody>
          </table>
        </div>

        <div v-if="filteredData.length" class="pagination-container">
          <el-pagination
            background
            layout="prev, pager, next, sizes, total"
            :total="filteredData.length"
            :page-sizes="[5, 10, 20, 50]"
            :page-size="pageSize"
            :current-page.sync="currentPage"
            @current-change="handlePageChange"
            @size-change="handleSizeChange"
          />
        </div>

        <div v-else class="no-data">
          No GO functional data available
        </div>
      </div>
    </div>
  </div>
</template>

<script>
export default {
  name: "GeneSummary",
  props: {
    gene: String,
    species: String
  },
  data() {
    return {
      loading: false,
      error: null,
      geneSymbol: this.gene || this.$route.query.gene,
      speciesName: this.species || this.$route.query.species,
      geneData: { goTerms: [] },

      // ✅ NEW：browser 接口信息
      browserInfo: {
        molecule_Activity: '',
        disease_or_Function: ''
      },

      currentPage: 1,
      pageSize: 10,
      selectedNamespace: ''
    };
  },
  computed: {
    chromosomeName() {
      return this.geneData.chromosomeName
        ? `chr${this.geneData.chromosomeName}`
        : '';
    },
    startPosition() {
      return this.geneData.startPosition
        ? this.geneData.startPosition.toLocaleString()
        : '';
    },
    endPosition() {
      return this.geneData.endPosition
        ? this.geneData.endPosition.toLocaleString()
        : '';
    },
    filteredData() {
      return this.geneData.goTerms.filter(t =>
        this.selectedNamespace ? t.namespace1003 === this.selectedNamespace : true
      );
    },
    pagedData() {
      const start = (this.currentPage - 1) * this.pageSize;
      return this.filteredData.slice(start, start + this.pageSize);
    },
    namespaceOptions() {
      return [...new Set(this.geneData.goTerms.map(t => t.namespace1003))].map(ns => ({
        value: ns,
        label: this.getNamespaceText(ns)
      }));
    }
  },
  mounted() {
    this.fetchGeneData();
    this.fetchBrowserInfo(); // ✅ NEW
  },
  methods: {
    async fetchGeneData() {
      this.loading = true;
      try {
        const res = await this.$http.get(
          `http://121.37.88.191:8990/api/gene/${this.geneSymbol}/human`
        );

        if (!res.data || !res.data.length) {
          this.error = 'No gene data found';
          return;
        }

        const map = new Map();
        res.data.forEach(item => {
          if (!item.goId || !item.name1006 || !item.namespace1003) return;
          if (!map.has(item.goId)) {
            map.set(item.goId, {
              goId: item.goId,
              name1006: item.name1006,
              namespace1003: item.namespace1003
            });
          }
        });

        this.geneData = {
          ...res.data[0],
          goTerms: Array.from(map.values())
        };
      } catch (e) {
        this.error = 'Failed to fetch gene data';
      } finally {
        this.loading = false;
      }
    },

    // ✅ NEW：browser 接口
    async fetchBrowserInfo() {
      try {
        const res = await this.$http.get(
          `http://121.37.88.191:8990/args/browser/${this.geneSymbol}`
        );

        if (res.data) {
          this.browserInfo.molecule_Activity =
            res.data.molecule_Activity || '';

          this.browserInfo.disease_or_Function =
            res.data.disease_or_Function || '';
        }
      } catch (e) {
        // 静默失败，不影响主流程
      }
    },

    getNamespaceClass(ns) {
      return {
        biological_process: 'namespace-bp',
        molecular_function: 'namespace-mf',
        cellular_component: 'namespace-cc'
      }[ns] || 'namespace-default';
    },
    getNamespaceText(ns) {
      return {
        biological_process: 'Biological Process',
        molecular_function: 'Molecular Function',
        cellular_component: 'Cellular Component'
      }[ns] || ns;
    },
    handlePageChange(p) {
      this.currentPage = p;
    },
    handleSizeChange(s) {
      this.pageSize = s;
      this.currentPage = 1;
    }
  }
};
</script>

<style
  scoped>

  .loading,
  .error {
    text-align: center;
    padding: 40px;
    font-size: 16px;
  }

  .loading {
    color: #2196F3;
  }

  .error {
    color: #f44336;
  }

  .gene-summary {
    font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
    max-width: 1200px;
    margin: 0 auto;
    padding: 20px;
    color: #333;
  }

  .header {
    border-bottom: 2px solid #35499b;
    padding-bottom: 15px;
    margin-bottom: 25px;
  }

  .title {
    color: #35499b;
    margin: 0 0 8px 0;
    font-size: 28px;
  }

  .species {
    color: #727272;
    font-size: 16px;
    margin: 0;
    font-weight: 500;
  }

  .summary-content {
    display: flex;
    flex-direction: column;
    gap: 25px;
  }

  .info-grid {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(300px, 1fr));
    gap: 15px;
  }

  .info-item {
    display: flex;
    justify-content: space-between;
    padding: 12px 15px;
    background: linear-gradient(to right, #ffffff 0%, #ffffff 20%, #f3f9ff);
    border-radius: 6px;
    border-left: 4px solid #35499b;
  }

  .label {
    font-weight: 600;
    color: #1976D2;
  }

  .value {
    color: #0D47A1;
    font-weight: 500;
  }

  /* GO Table Styles */
  .go-section {
    background: linear-gradient(to right, #ffffff 0%, #ffffff 20%, #f3f9ff);
    padding: 20px;
    border-radius: 8px;
    border: 1px solid #BBDEFB;
  }

  .go-table-container {
    overflow-x: auto;
  }

  .go-table {
    width: 100%;
    border-collapse: collapse;
    margin-top: 10px;
  }

  .go-header {
    background: #35499b;
    color: white;
    padding: 12px 15px;
    text-align: center;
    font-weight: 600;
    border: none;
  }

  .go-header:first-child {
    border-radius: 6px 0 0 0;
  }

  .go-header:last-child {
    border-radius: 0 6px 0 0;
  }

  .go-cell {
    padding: 12px 15px;
    border-bottom: 1px solid #E3F2FD;
    vertical-align: top;
  }

  .even-row {
    background-color: #F8FBFE;
  }

  .odd-row {
    background-color: white;
  }

  .go-id {
    font-family: monospace;
    font-weight: 500;
    font-size: 16px;
    width: 20%;
  }

  .go-name {
    width: 50%;
    line-height: 1.4;
  }

  .go-namespace {
    width: 30%;
  }

  .go-link {
    color: #1565C0;
    text-decoration: none;
    font-weight: 500;
  }

  .go-link:hover {
    text-decoration: underline;
    color: #0D47A1;
  }

  .namespace-tag {
    display: inline-block;
    padding: 4px 8px;
    border-radius: 12px;
    font-size: 12px;
    font-weight: 500;
    color: white;
  }

  .namespace-bp {
    background-color: #4CAF50;
  }

  .namespace-mf {
    background-color: #2196F3;
  }

  .namespace-cc {
    background-color: #FF9800;
  }

  .namespace-default {
    background-color: #9E9E9E;
  }

  .no-data {
    text-align: center;
    padding: 40px;
    color: #757575;
    font-style: italic;
  }

  .description-section,
  .summary-section,
  .ids-section {
    background: linear-gradient(to right, #ffffff 0%, #ffffff 20%, #f3f9ff);
    padding: 20px;
    border-radius: 8px;
    border: 1px solid #BBDEFB;
  }

  .section-title {
    color: #35499b;
    margin-top: 0;
    margin-bottom: 15px;
    font-size: 20px;
    border-bottom: 1px solid #BBDEFB;
    padding-bottom: 8px;
    text-shadow: 0 2px 2px rgba(0, 0, 0, 0.2);
  }

  .description {
    line-height: 1.6;
    color: #37474F;
    text-align: justify;
  }

  .ids-grid {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(250px, 1fr));
    gap: 12px;
  }

  .id-item {
    display: flex;
    flex-direction: column;
    padding: 10px;
    background-color: #effaff;
    border-radius: 4px;
  }

  .id-label {
    font-size: 16px;
    color: #1976D2;
    font-weight: 500;
    margin-bottom: 5px;
  }

  .id-value {
    font-family: monospace;
    color: #0D47A1;
    font-size: 13px;
    word-break: break-all;
  }

  /* Responsive Design */
  @media (max-width: 768px) {
    .info-grid {
      grid-template-columns: 1fr;
    }

    .ids-grid {
      grid-template-columns: 1fr;
    }

    .gene-summary {
      padding: 15px;
    }

    .go-table {
      font-size: 14px;
    }

    .go-header,
    .go-cell {
      padding: 8px 10px;
    }
  }

  .filter-area {
    margin-bottom: 15px;
    display: flex;
    gap: 10px;
    align-items: center;
  }

  .pagination-container {
    text-align: right;
    margin-top: 16px;
  }

  /* Element UI 选择器样式优化 */
  ::v-deep(.el-select .el-input.is-focus .el-input__inner) {
    border-color: #7c3aed !important;
    box-shadow: 0 0 0 2px rgba(124, 58, 237, 0.2);
    transition: all 0.2s ease;
  }

  ::v-deep(.el-select:hover .el-input__inner) {
    border-color: #a855f7 !important;
  }
</style>
