<template>
  <div id="drug-index">
    <!-- 🟣 1. 搜索与筛选区 -->
    <section class="drug-section search-section">
      <h2 style="color: #2c3e50;text-shadow: 0 2px 2px rgba(73,73,73,0.2) ">Drug-Target Gene Overview</h2>
      <p style="margin:0; color:#6b7280;">
        This section provides drug–gene target information retrieved through either drug or gene queries.
        The interaction data are sourced from the <strong>DrugBank</strong> database (data version downloaded on June 27, 2025).
      </p>
      <DrugNetwork></DrugNetwork>

      <div class="search-bar">
        <!-- 左侧：搜索类型切换 -->
<!--        <div class="type-switch">-->
<!--          <button-->
<!--            :class="['type-btn', searchType === 'gene' ? 'active' : '']"-->
<!--            @click="setSearchType('gene')"-->
<!--            style="font-size: 16px"-->
<!--          >-->
<!--            Gene-->
<!--          </button>-->
<!--          <button-->
<!--            :class="['type-btn', searchType === 'drug' ? 'active' : '']"-->
<!--            @click="setSearchType('drug')"-->
<!--            style="font-size: 16px"-->

<!--          >-->
<!--            Drug-->
<!--          </button>-->
<!--        </div>-->
        <!-- 左侧：Gene 输入标识 -->
        <div class="type-switch">
          <div class="type-btn active" style="font-size:16px; cursor: default;">
            Gene
          </div>
        </div>

        <!-- 中间输入框 -->
<!--        <gene-select v-model="searchValue"/>-->
        <gene-select v-model="searchValue" mode="drugbank" />

        <!-- 右侧搜索按钮 -->
        <el-button
          size="small"
          type="primary"
          style="height: 40px"
          icon="el-icon-search"
          class="search-btn"
          @click="handleSearch"
        >
          Search
        </el-button>
      </div>

      <!-- 主交互结果表（DrugTargetTable） -->
      <DrugTargetTable
        v-if="targetValue"
        :target-gene="targetValue"
        :search-type="searchType"
        @data-loaded="handleDataLoaded"
        @first-row-load="handleFirstRowLoaded"
        @select-drug="handleSelectDrug"
      />
      <DrugBasicInfo :drugbankId="selectedDrugId"   ref="drugInfoSection"/>

    </section>

    <!-- 🟣 2. 药物摘要卡片区 -->
    <section class="drug-section summary-section">
      <h2 style="color: #2c3e50;text-shadow: 0 2px 2px rgba(73,73,73,0.2) ">Drug–Gene Interaction Overview</h2>
      <p style="margin:0; color:#6b7280;">
        This section presents drugs associated with the selected target gene, along with corresponding interaction strength scores.
        All data are derived from the <strong>DGIdb</strong>.
      </p>

      <div style="margin-top:14px; color:#374151; line-height:1.6;text-align: left;margin-left: 20px">
        <h3 style="font-size:18px; color:#334155;">Data Source</h3>
        <p>
          DGIdb integrates curated drug–gene relationship information from multiple high-quality resources such as
          <em>GuideToPharmacology</em>, <em>JAX-CKB</em>, <em>OncoKB</em>, <em>CIVIC</em>, <em>TTD</em>, <em>PharmGKB</em>, and <em>ChEMBL</em>.
          It provides a unified platform for querying interactions, evidence levels, and drug properties.
        </p>

        <h3 style="font-size:18px; color:#334155;">Interaction Score</h3>
        <p>
          The <strong>interaction score</strong> is a ranking metric used to quantify the strength and reliability of a reported
          drug–gene interaction. It reflects the amount of supporting evidence as well as the specificity of the drug and gene involved.
        </p>

        <div style="margin-top:1rem;">
          <button
            @click="showFormula = !showFormula"
            style="background:none; border:none; color:#334155; cursor:pointer; font-weight:600; font-size:18px;">
            {{ showFormula ? 'Formula ▲' : 'Formula ▼' }}
          </button>

          <transition name="fade">
            <div v-if="showFormula" style="margin-top:0.5rem; color:#4b5563; border-left:3px solid #0c245b; padding-left:1rem;">
              <p><strong>Formula:</strong></p>
              <p><em>Interaction Score</em> = Evidence Score × Relative Drug Specificity × Relative Gene Specificity</p>
              <p><strong>Evidence Score:</strong> Publication Count + Source Count</p>
              <p><strong>Relative Drug Specificity:</strong> (Average known gene partners for all drugs) / (Known gene partners for the given drug)</p>
              <p><strong>Relative Gene Specificity:</strong> (Average known drug partners for all genes) / (Known drug partners for the given gene)</p>
            </div>
          </transition>
        </div>


      </div>

      <DrugGeneInteractions
        v-if="targetValue"
        :target-query="targetValue"
        :search-type="searchType"
        @interactions-loaded="handleInteractionsLoaded"
      />
    </section>

    <AutophagyDrugResults />

  </div>
</template>

<script>
import DrugTargetTable from "./DrugTargetTable.vue";
import DrugGeneInteractions from "./DrugGeneInteractions.vue";
import DrugGeneNetwork from "./DrugGeneNetwork.vue";
import DrugBasicInfo from "./DrugBasicInfo.vue"
import DrugNetwork from "./DrugNetwork.vue";
import GeneSelect from "../GeneSelect.vue";
import AutophagyDrugResults from "./AutophagyDrugResults.vue";


export default {
  name: "DrugIndex",
  components: {
    GeneSelect,
    DrugNetwork,
    DrugTargetTable,
    DrugGeneInteractions,
    DrugGeneNetwork,
    DrugBasicInfo,
    AutophagyDrugResults,
  },
  data() {
    return {
      drugList: [],
      selectedDrug: null,
      drugStats: {},
      hasResult: false,
      searchValue: "ABL1",
      targetValue: "",
      searchType: "gene",
      networkData: [],
      selectedDrugId:"",
      showFormula:false
    };
  },
  methods: {
    handleSelectDrug(id) {
      this.selectedDrugId = id;
      this.$nextTick(() => {
        const el = this.$refs.drugInfoSection
          ? (this.$refs.drugInfoSection.$el || this.$refs.drugInfoSection)
          : null;
        if (el) {
          const top = el.getBoundingClientRect().top + window.scrollY - 80;
          window.scrollTo({
            top,
            behavior: "smooth"
          });
        }
      });
    },
    handleFirstRowLoaded(id){
      this.selectedDrugId =id;
    },
    setSearchType(type) {
      this.searchType = type === "drug" ? "drug" : "gene";
    },
    handleSearch() {
      const v = (this.searchValue || "").trim();
      if (!v) {
        if (this.$message && this.$message.warning) {
          this.$message.warning("请输入搜索关键词");
        } else {
          alert("请输入搜索关键词");
        }
        return;
      }
      this.targetValue = v;
    },
    handleDataLoaded(hasData) {
      console.log("子组件是否有数据：", hasData);
      this.hasResult = hasData;
    },
    handleInteractionsLoaded(data) {
      console.log("✅ Received network data from DrugGeneInteractions:", data);
      this.networkData = data;
    },
  },
  mounted() {
    this.handleSearch();
  }
};
</script>

<style scoped>
#drug-index {
  background-color: #ffffff;
  max-width: 1400px;
  margin: 0 auto;
  min-height: 100vh;
  color: #3e2f74;
}



.drug-section {
  background-color: #fff;
  border-radius: 16px;
  padding: 20px;
  margin-bottom: 24px;
  box-shadow: 0 4px 10px rgba(150, 130, 220, 0.1);
}

.drug-section h2 {
  color: #6b4fe0;
  margin-bottom: 8px;
}

.section-desc {
  font-size: 14px;
  color: #7a6ea6;
  margin-bottom: 16px;
}

.search-bar {
  display: flex;
  align-items: center;
  gap: 10px;
  margin: 12px 0;
}

.type-switch {
  display: flex;
  border-radius: 6px;
  overflow: hidden;
  border: 1px solid #d9d9d9;
}

.type-btn {
  padding: 6px 10px;
  border: none;
  background: white;
  cursor: pointer;
  font-size: 13px;
}

.type-btn.active {
  background: #3a8ee6;
  color: #fff;
}

.search-input {
  width: 320px;
  padding: 6px 10px;
  font-size: 14px;
  border: 1px solid #ccc;
  border-radius: 6px;
}

.search-input:focus {
  border-color: #3a8ee6;
  font-size: 16px;
}

.search-btn {
  background-color: #3a8ee6;
  color: white;
  border: none;
  padding: 6px 14px;
  border-radius: 6px;
  cursor: pointer;
}

.search-btn:hover {
  background-color: #2f76c2;
}
</style>
