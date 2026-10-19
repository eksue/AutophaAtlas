<template>
  <div class="methy-root">
    <!-- Header -->
    <div class="card header-card">
      <div class="header-left">
        <h2 class="title"><span class="accent">DNA Methylation</span></h2>
        <p class="subtitle">
          The function of this module is to analyse the methylation of genes in pan-cancer.
        </p>
      </div>
    </div>

    <!-- Controls -->
    <div class="card controls-card">
      <el-form :inline="true" class="controls-form" @submit.native.prevent>
        <label class="form-label">Gene</label>
        <gene-select v-model="gene" />

<!--        <el-select-->
<!--          v-model="gene"-->
<!--          filterable-->
<!--          remote-->
<!--          placeholder="Please enter gene symbol"-->
<!--          :remote-method="remoteMethod"-->
<!--          :loading="loading"-->
<!--          class="gene-select"-->
<!--          @change="getMethyByGene"-->
<!--        >-->
<!--          <el-option-->
<!--            v-for="option in options"-->
<!--            :label="option"-->
<!--            :value="option"-->
<!--            :key="option"-->
<!--          />-->
<!--        </el-select>-->

        <el-button
          type="primary"
          class="action-btn"
          :loading="loading"
          @click="getMethyByGene"
        >
          <i class="el-icon-picture"></i>&nbsp;Run
        </el-button>

<!--        <el-button-->
<!--          class="download-btn"-->
<!--          type="success"-->
<!--          icon="el-icon-download"-->
<!--          :disabled="!methyList || methyList.length === 0"-->
<!--          @click="downloadMethyData"-->
<!--        >-->
<!--          Download Data-->
<!--        </el-button>-->

        <el-button
          class="export-btn"
          type="primary"
          plain
          :disabled="!chartInstance || !hasData"
          @click="exportChartImage"
        >
          Export PNG
        </el-button>
      </el-form>
    </div>

    <el-divider />

    <!-- Result / Empty -->
    <div v-if="!show && !loading" class="empty-wrap card">
      <el-empty description="Wait For Your Click" />
    </div>

    <div v-loading="loading" v-show="show" class="card chart-card">
      <div class="chart-toolbar">
        <div class="chart-info"><strong>{{ gene }}</strong></div>
      </div>
      <div id="methy" ref="methyChart" class="chart-container"></div>
    </div>
  </div>
</template>

<script>
import GeneSelect from "../../GeneSelect.vue";

export default {
  name: "Methy",
  components: {GeneSelect},
  data() {
    return {
      methyList: [],
      allGenes: [],
      options: [],
      gene: "ABHD5",
      loading: false,
      show: false,
      chartInstance: null,
      hasData: false,
      resizeHandler: null,
    };
  },
  methods: {
    // 远程模糊搜索
    remoteMethod(query) {
      if (query !== "") {
        this.options = this.allGenes.filter((item) =>
          item.toLowerCase().includes(query.toLowerCase())
        );
      } else {
        this.options = [];
      }
    },

    // 请求并渲染
    getMethyByGene() {
      if (!this.gene) {
        this.$message.warning("Please choose a gene.");
        return;
      }
      this.loading = true;
      this.show = false;
      this.methyList = [];
      this.hasData = false;

      this.$http
        .get(this.api.dzxURL + "/methy/" + this.gene)
        .then((res) => {
          this.methyList = res.data || [];
          this.hasData = Array.isArray(this.methyList) && this.methyList.length > 0;
          this.$nextTick(() => {
            setTimeout(() => {
              this.renderMethyChart();
              this.chartInstance && this.chartInstance.resize();
            }, 50);
            this.show = true
          });

        })
        .catch((err) => {
          console.error("methy fetch error:", err);
          this.$message.error("Failed to load methylation data.");
        })
        .finally(() => {
          this.loading = false;
        });
    },

    // 绘图
    renderMethyChart() {
      const container = this.$refs.methyChart;
      if (!container) return;

      if (!this.chartInstance) {
        this.chartInstance = this.$echarts.init(container);
        this.resizeHandler = () => this.chartInstance && this.chartInstance.resize();
        window.addEventListener("resize", this.resizeHandler);
      } else {
        this.chartInstance.clear();
      }

      if (!this.hasData) {
        this.chartInstance.setOption({ title: { text: "No data", left: "center", top: "40%" } });
        return;
      }

      const data = [];
      const cancers = [];
      for (let i = 0; i < this.methyList.length; i++) {
        const item = this.methyList[i];
        data.push(item.dataList || []);
        cancers.push(item.cancer || `C${i}`);
      }

      const option = {
        title: [{ text: "DNA Methylation", left: "center" }],
        tooltip: { trigger: "item", axisPointer: { type: "shadow" } },
        grid: { left: "10%", right: "10%", bottom: "12%", top: 60 },
        dataset: [
          { source: data },
          {
            transform: {
              type: "boxplot",
              config: {
                itemNameFormatter: function (param) {
                  return cancers[param.value] || param.value;
                },
              },
            },
          },
          { fromDatasetIndex: 1, fromTransformResult: 1 },
        ],
        xAxis: {
          type: "category",
          name: "Cancer Type",
          nameGap: 40,
          nameLocation: "middle",
          nameTextStyle: { color: "#000", fontSize: 14 },
          axisLabel: { interval: 0, rotate: 40 },
        },
        yAxis: {
          type: "value",
          name: "Methylation Beta Value",
          nameRotate: 90,
          nameGap: 40,
          nameLocation: "middle",
          nameTextStyle: { color: "#000", fontSize: 14 },
          show: true,
          splitArea: { show: true },
        },
        series: [
          { name: "boxplot", type: "boxplot", datasetIndex: 1, itemStyle: { borderColor: "#3a8ee6" } },
          { name: "outlier", type: "scatter", datasetIndex: 2, symbolSize: 4 },
        ],
        animationDuration: 700,
      };

      this.chartInstance.setOption(option);
    },

    // 后端下载数据（如果后端提供）
    downloadMethyData() {
      const href = this.api.dzxURL + "/methy/down/data/" + this.gene;
      const a = document.createElement("a");
      a.href = href;
      a.click();
    },

    // 导出 PNG（前端）
    exportChartImage() {
      if (!this.chartInstance) return;
      const url = this.chartInstance.getDataURL({ pixelRatio: 2, backgroundColor: "#fff" });
      const a = document.createElement("a");
      a.href = url;
      a.download = `${this.gene}_methylation.png`;
      document.body.appendChild(a);
      a.click();
      a.remove();
    },
  },

  mounted() {
    // 获取基因列表
    this.$http.get("http://121.37.88.191:8990/args/homogene").then((res) => {
      this.allGenes = res.data || [];
    });
    this.chartInstance = null;
  },

  beforeDestroy() {
    if (this.chartInstance) {
      this.chartInstance.dispose();
      this.chartInstance = null;
    }
    if (this.resizeHandler) {
      window.removeEventListener("resize", this.resizeHandler);
      this.resizeHandler = null;
    }
  },
};
</script>

<style scoped>
:root {
  --primary: #3a8ee6;
  --card-bg: #ffffff;
  --muted: #6b6b6b;
  --shadow: 0 6px 18px rgba(57, 94, 164, 0.06);
}

.methy-root {
  max-width: 1300px;
  margin: 18px auto;
  font-family: "PingFang SC", "Helvetica Neue", Arial, sans-serif;
  color: var(--muted);
}

/* card */
.card {
  background: var(--card-bg);
  border-radius: 10px;
  padding: 16px;
  text-align: left;
  box-shadow: var(--shadow);
  margin-bottom: 16px;
}

/* header */
.header-card { display:flex; gap:12px; padding:18px; }
.title { margin:0 0 6px 0; font-size:22px; color:#222; }
.title .accent { color:var(--primary); font-weight:700; }
.subtitle { margin:6px 0; font-size:13px; line-height:1.45; color:#4a4a4a; }

/* controls */
.controls-card { padding:12px 18px; }
.controls-form { display:flex; align-items:center; gap:12px; flex-wrap:wrap; }
.form-label { font-weight:600; min-width:60px; }
.gene-select { width:360px; min-width:180px; }
.action-btn { min-width:92px; }
.download-btn { margin-left:8px; }
.export-btn { margin-left:8px; }

/* empty */
.empty-wrap { padding:60px 0; display:flex; justify-content:center; align-items:center; }

/* chart */
.chart-card { padding:12px; }
.chart-toolbar { display:flex; justify-content:space-between; align-items:center; margin-bottom:12px; }
.chart-container { width:100%; min-height:420px; height:600px; border-radius:8px; background:#fafbfd; padding:12px; border:1px solid rgba(58,142,230,0.06); }
.chart-card {
  padding: 0 !important;
}

.chart-container {
  width: 100%;
  height: 600px;
  min-height: 420px;
  border-radius: 8px;
  background: #fafbfd;
  padding: 0 !important;
  border: none !important;
}

/* responsive */
@media (max-width:880px) {
  .gene-select { width:100%; }
  .controls-form { flex-direction:column; align-items:stretch; }
  .chart-container { height:360px; min-height:280px; }
}
</style>
