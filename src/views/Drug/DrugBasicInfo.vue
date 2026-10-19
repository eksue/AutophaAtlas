<template>
  <div class="drug-basic-info">
    <el-skeleton v-if="loading" rows="5" animated />
    <div v-else>
      <div v-if="drugInfo" class="info-card">
        <div class="drug-info-title">
        <p style="color: #2c3e50;text-shadow: 0 2px 2px rgba(73,73,73,0.2)">
        </p>
        </div>
        <div class="drug-info-card">
          <div class="info-row info-row-name">
            <div>
              <i class="el-icon-s-grid"></i>
              <span>{{ drugInfo.drugName }}</span>
            </div>
            <div v-if="cancerDrug" style="width: 150px;height: 30px;background: #e69b3a;text-align: center;border-radius: 15px; margin-left: 20px">
              <span style="color: white;font-weight: bold;font-size: 16px;line-height: 30px">Antineoplastic</span>
            </div>
          </div>
          <el-table
            :data="[
    { label: 'DrugBank ID', value: drugInfo.drugbankId },
    { label: 'Type', value: drugInfo.drugType },
    { label: 'Groups', value: drugInfo.groups },
    { label: 'Description', value: drugInfo.description || 'NA' }
  ]"
            :border=false
            :show-header=false
            class="drug-basic-table"
          >
            <el-table-column prop="label" width="160">
              <template #default="{ row }">
                <strong>{{ row.label }}</strong>
              </template>
            </el-table-column>

            <el-table-column prop="value">
              <template #default="{ row }">
                <span>{{ row.value }}</span>
              </template>
            </el-table-column>
          </el-table>
        </div>

        <!--  肿瘤药物信息 -->
        <div v-if="cancerDrug" class="cancer-drug-card">
          <div class="drug-info-card">
            <el-table
              :data="[
    { label: 'Indications', value: cancerDrug.indications || 'NA'},
    { label: 'Targets', value: cancerDrug.targets || 'NA' },
  ]"
              :border=false
              :show-header=false
              class="drug-basic-table"
            >
              <el-table-column prop="label" width="160">
                <template #default="{ row }">
                  <strong>{{ row.label }}</strong>
                </template>
              </el-table-column>

              <el-table-column prop="value">
                <template #default="{ row }">
                  <!-- 🎯 Targets -->
                  <div v-if="row.label === 'Targets'">
                    <div class="target-list">
                      <div
                        v-for="(gene, index) in formattedTargets"
                        :key="index"
                        class="target-item"
                        :title="gene"
                      >
                        {{ gene }}
                      </div>
                    </div>
                  </div>

                  <!-- 🧬 Diseases -->
                  <div v-else-if="row.label === 'Indications'">
                    <div class="disease-list">
                      <div
                        v-for="(disease, i) in formattedDiseases"
                        :key="i"
                        class="disease-item"
                        :title="disease"
                      >
                        {{ disease }}
                      </div>
                    </div>
                  </div>

                  <span v-else>{{ row.value }}</span>
                </template>

              </el-table-column>
            </el-table>

          </div>
          <div class="info-row-lastUpdate"><b>Last Update:</b> {{ cancerDrug.lastUpdate || "NA" }}</div>
        </div>

      </div>
      <div v-else class="no-data">Select a drug to view details.</div>
    </div>
  </div>
</template>

<script>
import axios from "axios";

export default {
  name: "DrugBasicInfo",
  props: {
    drugbankId: {
      type: String,
      default: ""
    }
  },
  data() {
    return {
      loading: false,
      drugInfo: null,
      cancerDrug: null
    };
  },
  watch: {
    drugbankId: {
      immediate: true,
      handler(id) {
        if (id) this.fetchDrugInfo(id);
      }
    }
  },
  methods: {
    async fetchDrugInfo(drugbankId) {
      if (!drugbankId) {
        console.warn("⚠️ No drugbankId provided to fetchDrugInfo()");
        this.drugInfo = null;
        this.cancerDrug = null;
        return;
      }

      this.loading = true;
      try {
        // 并行请求两个接口
        const [basicRes, cancerRes] = await Promise.all([
          axios.get(`http://121.37.88.191:8990/api/drugBasic/${drugbankId}`).catch(() => null),
          axios.get(`http://121.37.88.191:8990/cancerdrug/${drugbankId}`).catch(() => null)
        ]);

        // ✅ 基础药物信息
        this.drugInfo = basicRes && basicRes.data ? basicRes.data : null;

        // ✅ 肿瘤药物信息（可能没有）
        this.cancerDrug = cancerRes && cancerRes.data ? cancerRes.data : null;

      } catch (e) {
        console.error("❌ Failed to load drug or cancer drug info:", e);
        this.drugInfo = null;
        this.cancerDrug = null;
      } finally {
        this.loading = false;
      }
    }

  },
  computed: {
    formattedTargets() {
      const t = this.cancerDrug && (this.cancerDrug.targets || this.cancerDrug.Targets);
      if (!t || typeof t !== "string") return [];
      return t.split(";").map(x => x.trim()).filter(Boolean);
    },
    formattedDiseases() {
      const d = this.cancerDrug && (this.cancerDrug.indications || this.cancerDrug.Indications);
      if (!d || typeof d !== "string") return [];
      return d.split(";").map(x => x.trim()).filter(Boolean);
    }
  },

};
</script>

<style scoped>
.drug-basic-info {;
  background: linear-gradient(to right, #ffffff 0%, #ffffff 20%, #f3f9ff);
  border-radius: 12px;
  min-height: 280px;
  padding: 16px;
  margin-top: 10px;
  box-shadow: 0 2px 6px rgba(0, 0, 0, 0.08);
}
.drug-info-title{
  font-size: 24px;
  color: #2c3250;
  text-align: center;
  font-weight: bold;
}
.info-card {
  display: flex;
  color: #3d3d3d;
  flex-direction: column;
  text-align: left;
  min-height: 250px;
  gap: 6px;
  font-size: 14px;
}
.drug-info-card{
  background: linear-gradient(to right, #ffffff 0%, #ffffff 20%, #f3f9ff);
  border-radius: 20px;
}
.no-data {
  text-align: center;
  color: #999;
}
.info-row{
  font-size: 18px;
  padding: 2px 5px 2px 5px;
  line-height: 25px;
}
.info-row-name{
  font-size: 30px;
  display: flex;
  margin-top: 10px;
  margin-bottom: 10px;
  font-weight: bold;
  color: #1e40af;
}
.info-row-lastUpdate{
  color: #7f7f7f;
  margin-top: 10px;
  font-size: 12px;
  text-align: right;
  width: 100%;
}

.drug-basic-table {
  width: 100%;
  background: transparent;
  font-size: 16px;
  --el-table-border-color: transparent;
}

/* ✅ 去掉所有边框、hover、背景 */
.drug-basic-table ::v-deep(.el-table),
.drug-basic-table ::v-deep(.el-table__header-wrapper),
.drug-basic-table ::v-deep(.el-table__body),
.drug-basic-table ::v-deep(.el-table__cell),
.drug-basic-table ::v-deep(.el-table__row),
.drug-basic-table ::v-deep(.el-table__inner-wrapper) {
  border: none !important;
  background: transparent !important;
}


/* ✅ 去掉行分隔线 */
.drug-basic-table ::v-deep(.el-table__row) {
  border-bottom: none !important;
}

/* ✅ 字体样式 */
.drug-basic-table strong {
  color: #1e40af;
  font-weight: 600;
}
.drug-basic-table span {
  color: #333;
}

.target-list {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  margin-left: 4px;
}

.target-item {
  background: #f3f9ff;
  border: 1px solid #e1eaff;
  border-radius: 12px;
  padding: 6px 10px;
  color: #1e40af;
  font-weight: 500;
  font-size: 13px;
  line-height: 18px;
  white-space: nowrap;
}

.target-item:hover {
  background: #e7efff;
  transform: translateY(-2px);
  cursor: pointer;
}
.disease-list {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  margin-left: 4px;
}

.disease-item {
  background: #fef6f6;
  border: 1px solid #ffe3e3;
  border-radius: 12px;
  padding: 6px 10px;
  color: #b91c1c;
  font-weight: 500;
  font-size: 13px;
  line-height: 18px;
  white-space: nowrap;
}

.disease-item:hover {
  background: #ffecec;
  transform: translateY(-2px);
  cursor: pointer;
}


</style>
