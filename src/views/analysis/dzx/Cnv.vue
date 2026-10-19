<template>
  <div class="cnv-root">
    <!-- Header -->
    <div class="card header-card">
      <div class="header-left">
        <h2 class="title"><span class="accent">Copy Number Variation</span></h2>
        <p class="subtitle">
          The function of this module is to analyse copy number variation of genes in pan-cancer.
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
<!--          @change="getCnvData"-->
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
          @click="getCnvData"
        >
          <i class="el-icon-picture"></i>&nbsp;Run
        </el-button>
        <el-button
          class="download-btn"
          type="success"
          icon="el-icon-download"
          :disabled="!chartInstance || !hasData"
          @click="downloadChartImage"
        >
          Export PNG
        </el-button>
      </el-form>
    </div>

    <el-divider />

    <!-- Chart -->
    <div class="card chart-card" v-loading="loading">
      <div class="chart-toolbar">
        <div class="chart-info">
          <strong>{{ gene }}</strong>
        </div>
      </div>
      <div id="cnv" class="chart-container"></div>
    </div>
  </div>
</template>

<script>
import GeneSelect from "../../GeneSelect.vue";

export default {
  name: "CNV",
  components: {GeneSelect},
  data() {
    return {
      allGenes: [],
      options: [],
      gene: "ABHD5",
      cnvList: [],
      loading: false,
      chartInstance: null,
      resizeHandler: null,
      hasData: false,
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

    // 获取 CNV 数据并绘图
    getCnvData() {
      if (!this.gene) {
        this.$message.warning("Please choose a gene.");
        return;
      }
      this.loading = true;
      this.$http
        .get(this.api.dzxURL + "/cnv/" + this.gene)
        .then((res) => {
          this.cnvList = res.data || [];
          this.hasData = Array.isArray(this.cnvList) && this.cnvList.length > 0;
          // 在 DOM 更新后初始化/更新图表，并确保容器尺寸已就绪
          this.$nextTick(() => {
            // 小延迟保证容器渲染完毕（解决 v-show / 过渡导致宽度为0的情况）
            setTimeout(() => {
              this.cnvInit();
              if (this.chartInstance && typeof this.chartInstance.resize === "function") {
                this.chartInstance.resize();
              }
            }, 60);
          });
        })
        .catch((err) => {
          console.error("cnv fetch error:", err);
          this.$message.error("Failed to load CNV data.");
          this.cnvList = [];
          this.hasData = false;
        })
        .finally(() => {
          this.loading = false;
        });
    },

    downloadCnvData() {
      const href = this.api.dzxURL + "/cnv/down/data/" + this.gene;
      const a = document.createElement("a");
      a.href = href;
      a.click();
    },

    // 初始化并渲染 ECharts 箱线图
    cnvInit() {
      const container = document.getElementById("cnv");
      if (!container) return;

      // 如果已有实例，先 dispose 再 init（避免残留）
      try {
        if (this.chartInstance) {
          try {
            this.chartInstance.dispose();
          } catch (e) {
            // ignore
          }
          this.chartInstance = null;
        }
      } catch (e) {
        // ignore
      }

      // 初始化一个新的实例并保存到 this.chartInstance
      this.chartInstance = this.$echarts.init(container);

      // 注册 resize 回调（先移除旧的）
      if (this.resizeHandler) {
        window.removeEventListener("resize", this.resizeHandler);
      }
      this.resizeHandler = () => {
        if (this.chartInstance) this.chartInstance.resize();
      };
      window.addEventListener("resize", this.resizeHandler);

      // prepare dataset and categories
      const data = [];
      const cancers = [];
      for (let i = 0; i < this.cnvList.length; i++) {
        const cnv = this.cnvList[i];
        data.push(cnv.dataList || []);
        cancers.push(cnv.cancer || `C${i}`);
      }

      const option = {
        tooltip: {
          trigger: "item",
          axisPointer: { type: "shadow" },
        },
        title: [
          { text: "CNV", left: "center", top: 8 },
          { text: "Cancer Type", left: "center", top: "92%" },
        ],
        grid: { left: "8%", right: "8%", bottom: "16%", top: 48 },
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
          position: "bottom",
          axisLabel: { interval: 0, rotate: 40, fontSize: 12 },
        },
        yAxis: {
          type: "value",
          name: "Copy Number Variance",
          nameGap: 30,
          nameLocation: "middle",
          nameTextStyle: { fontSize: 14 },
        },
        series: [
          {
            name: "boxplot",
            type: "boxplot",
            datasetIndex: 1,
            itemStyle: { borderColor: "#3a8ee6" },
            boxWidth: ["30%", "50%"],
          },
          {
            name: "outlier",
            type: "scatter",
            datasetIndex: 2,
            symbolSize: 6,
          },
        ],
        animationDuration: 800,
      };

      this.chartInstance.setOption(option);
    },

    // 导出当前 chart 为 PNG 并触发下载
    downloadChartImage() {
      if (!this.chartInstance) {
        this.$message.warning("Chart is not ready.");
        return;
      }
      try {
        const url = this.chartInstance.getDataURL({
          pixelRatio: 2,
          backgroundColor: "#fff",
        });
        const a = document.createElement("a");
        a.href = url;
        const safeGene = (this.gene || "gene").replace(/[/\\?%*:|"<> ]/g, "_");
        a.download = `${safeGene}_CNV.png`;
        document.body.appendChild(a);
        a.click();
        a.remove();
      } catch (e) {
        console.error("export png error:", e);
        this.$message.error("Export failed.");
      }
    },
  },
  mounted() {
    // 获取基因列表
    this.$http.get("http://121.37.88.191:8990/args/homogene").then((res) => {
      this.allGenes = res.data || [];
    });
  },
  beforeDestroy() {
    // 清理 chart 实例与 resize 监听
    if (this.chartInstance) {
      try {
        this.chartInstance.dispose();
      } catch (e) {
        // ignore
      }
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

.cnv-root {
  max-width: 1300px;
  margin: 18px auto;
  font-family: "PingFang SC", "Helvetica Neue", Arial, sans-serif;
  color: var(--muted);
}

/* 通用卡片 */
.card {
  background: var(--card-bg);
  border-radius: 10px;
  padding: 16px;
  text-align: left;
  box-shadow: var(--shadow);
  margin-bottom: 16px;
}

/* Header */
.header-card {
  display: flex;
  gap: 12px;
  padding: 18px;
}
.title {
  margin: 0 0 6px 0;
  font-size: 22px;
  color: #222;
}
.title .accent {
  color: var(--primary);
  font-weight: 700;
}
.subtitle {
  margin: 6px 0;
  font-size: 13px;
  line-height: 1.45;
  color: #4a4a4a;
}

/* Controls */
.controls-card {
  padding: 12px 18px;
}
.controls-form {
  display: flex;
  align-items: center;
  gap: 12px;
  flex-wrap: wrap;
}
.form-label {
  font-weight: 600;
  min-width: 60px;
}
.gene-select {
  width: 360px;
  min-width: 180px;
}
.action-btn {
  min-width: 92px;
}
.download-btn {
  margin-left: 8px;
}

/* Chart card */
.chart-card {
  padding: 12px;
}
.chart-toolbar {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 12px;
}
.chart-container {
  width: 100%;
  min-height: 420px;
  height: 600px;
  border-radius: 8px;
  background: #fafbfd;
  padding: 12px;
  border: 1px solid rgba(58, 142, 230, 0.06);
}

/* Responsive */
@media (max-width: 880px) {
  .gene-select {
    width: 100%;
  }
  .controls-form {
    flex-direction: column;
    align-items: stretch;
  }
  .chart-container {
    height: 320px;
    min-height: 280px;
  }
}
</style>
