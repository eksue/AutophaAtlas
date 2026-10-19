<template>
  <div class="mut-root">
    <!-- Header -->
    <div class="card header-card">
      <div class="header-left">
        <h2 class="title"><span class="accent">Mutation</span></h2>
        <p class="subtitle">
          The function of this module is to analyse genes mutated in pan-cancer.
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
<!--          @change="fetchMut"-->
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
          @click="fetchMut"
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
    <div class="card chart-card">
      <div class="chart-toolbar">
        <div class="chart-info">
          <strong>{{ gene }}</strong>
        </div>
      </div>
      <div id="mut" ref="mutChart" class="chart-container" v-loading="loading"></div>
    </div>
  </div>
</template>

<script>
import GeneSelect from "../../GeneSelect.vue";

export default {
  name: "Mutation",
  components: {GeneSelect},
  data() {
    return {
      allGenes: [],
      options: [],
      gene: "ABHD5",
      logfcAndMutData: [], // backend response array: [{cancer, mut}, ...]
      loading: false,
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

    // 请求后端并渲染
    fetchMut() {
      if (!this.gene) {
        this.$message.warning("Please choose a gene.");
        return;
      }
      this.loading = true;
      this.hasData = false;
      this.$http
        .get(this.api.dzxURL + "/mut/" + this.gene)
        .then((res) => {
          this.logfcAndMutData = res.data || [];
          // 标记是否有有效数据
          this.hasData = Array.isArray(this.logfcAndMutData) && this.logfcAndMutData.length > 0;
          this.$nextTick(() => {
            this.renderMutChart();
          });
        })
        .catch((err) => {
          console.error("mut fetch error:", err);
          this.$message.error("Failed to load mutation data.");
          this.logfcAndMutData = [];
          this.hasData = false;
        })
        .finally(() => {
          this.loading = false;
        });
    },

    // 构建并渲染多个小饼图（网格）
    renderMutChart() {
      const container = this.$refs.mutChart;
      if (!container) return;
      // 初始化 chart
      if (!this.chartInstance) {
        this.chartInstance = this.$echarts.init(container);
        this.resizeHandler = () => this.chartInstance && this.chartInstance.resize();
        window.addEventListener("resize", this.resizeHandler);
      } else {
        this.chartInstance.clear();
      }

      // 当无数据时显示空白提示
      if (!this.hasData) {
        this.chartInstance.setOption({
          title: { text: "No data", left: "center", top: "40%" },
        });
        return;
      }

      // 准备 series（每个 cancer 一个 pie）
      const series = [];
      const titles = [];
      // grid layout params
      const perRow = 8; // 每行饼图数量，可根据容器宽度调整
      const radius = "10%";
      let x = 8;
      let y = 14;
      let leftPct = 8;
      let topPct = 14;
      let dx = Math.floor(84 / perRow); // 水平间距百分比

      for (let i = 0; i < this.logfcAndMutData.length; i++) {
        const item = this.logfcAndMutData[i];
        const cancerName = item.cancer || `C${i + 1}`;
        // ensure mut is number between 0 and 1
        const mutVal = Number(item.mut);
        const mut = isNaN(mutVal) ? 0 : Math.max(0, Math.min(1, mutVal));
        const nomut = 1 - mut;
        // center position
        const col = i % perRow;
        const row = Math.floor(i / perRow);
        const centerX = 8 + col * dx; // percentage
        const centerY = 14 + row * 22; // percentage vertical spacing

        series.push({
          name: cancerName,
          type: "pie",
          radius,
          center: [centerX + "%", centerY + "%"],
          avoidLabelOverlap: false,
          label: {
            show: false,
            position: "center",
          },
          emphasis: {
            label: { show: true, fontSize: 12, fontWeight: "bold" },
          },
          data: [
            { name: "Mutation", value: +(mut.toFixed(4)) },
            { name: "No Mutation", value: +(nomut.toFixed(4)) },
          ],
        });

        titles.push({
          subtext: cancerName,
          left: centerX + "%",
          top: centerY + 6 + "%",
          textAlign: "center",
          subtextStyle: { fontSize: 12 },
        });
      }

      const option = {
        title: titles,
        tooltip: {
          trigger: "item",
          formatter: "{b}: {c} ({d}%)",
        },
        legend: {
          show: false,
        },
        series,
      };

      this.chartInstance.setOption(option, { notMerge: true, lazyUpdate: true });
    },

    // 将当前 ECharts 导出为 PNG 并下载
    downloadChartImage() {
      if (!this.chartInstance) return;
      const url = this.chartInstance.getDataURL({ pixelRatio: 2, backgroundColor: "#fff" });
      const a = document.createElement("a");
      a.href = url;
      a.download = `${this.gene}_mutation.png`;
      document.body.appendChild(a);
      a.click();
      a.remove();
    },
  },

  mounted() {
    // 加载基因列表
    this.$http.get("http://121.37.88.191:8990/args/homogene").then((res) => {
      this.allGenes = res.data || [];
    });
    // 首次渲染空图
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

.mut-root {
  max-width: 1300px;
  margin: 18px auto;
  font-family: "PingFang SC", "Helvetica Neue", Arial, sans-serif;
  color: var(--muted);
}

/* 通用卡片 */
.card {
  background: var(--card-bg);
  border-radius: 10px;
  text-align: left;
  padding: 16px;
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

/* Chart */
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
    height: 360px;
    min-height: 280px;
  }
}
</style>
