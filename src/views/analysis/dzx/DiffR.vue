<template>
  <div id="diffr" class="diffr-root">
    <!-- Header -->
    <div class="diffr-header card">
      <div class="header-left">
        <h2 class="title"><span class="accent">mRNA</span> Expression</h2>
        <p class="subtitle">
          <span class="marker">›</span>
          The function of this module is to analyse the differential expression of genes in tumour and normal samples in pan-cancer.
        </p>
        <p class="subtitle">
          <span class="marker">›</span>
          There are two kinds of analysis results in this module: box plot across tumour/normal and a differential expression result table.
        </p>
      </div>
      <div class="header-right">
      </div>
    </div>

    <!-- Search / Form -->
    <div class="diffr-controls card">
      <el-form :inline="true" class="diffr-form" @submit.native.prevent>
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
          @click="getDiffPic"
        >
          <i class="el-icon-picture"></i>&nbsp;Show
        </el-button>

        <el-button
          class="download-img-btn"
          type="success"
          icon="el-icon-download"
          :disabled="!show || !img64"
          @click="downloadDiffImg"
        >
          Download Image
        </el-button>
      </el-form>
    </div>

    <el-divider></el-divider>

    <!-- Content: Image or Empty -->
    <div v-show="!show" class="empty-wrap">
      <el-empty description="Wait For Your Click" />
    </div>

    <div v-loading="loading" v-show="show" class="content-wrap">
      <div class="image-card card">
        <div class="image-toolbar">
          <div class="img-info">
            <strong>{{ gene }}</strong>
          </div>
          <div>
            <el-button
              type="primary"
              size="mini"
              icon="el-icon-download"
              :disabled="!img64"
              @click="downloadDiffImg"
            >
              Download
            </el-button>
          </div>
        </div>

        <div class="image-container">
          <el-image
            :src="'data:image/png;base64,' + img64"
            fit="contain"
            preview
            class="diff-image"
          />
        </div>
      </div>

      <!-- Table -->
      <div class="table-card card">
        <div class="table-header">
          <h3 class="table-title">Differential Expression Results</h3>
          <el-button
            type="primary"
            size="mini"
            icon="el-icon-download"
            :disabled="!diffList || diffList.length === 0"
            @click="downloadDiffData"
          >
            Download CSV
          </el-button>
        </div>

        <div class="table-body">
          <el-table
            :data="diffList"
            stripe
            border
            :height="360"
            style="width: 100%;"
          >
            <el-table-column prop="gene" label="Gene" width="140" />
            <el-table-column prop="cancerType" label="Cancer Type" min-width="160" />
            <el-table-column prop="logFC" label="logFC" width="120" />
            <el-table-column prop="aveExpr" label="AveExpr" width="120" />
            <el-table-column prop="adjP" label="Adj.P" width="120" />
          </el-table>
        </div>
      </div>
    </div>
  </div>
</template>

<script>
import GeneSelect from "../../GeneSelect.vue";

export default {
  name: "DiffR",
  components: {GeneSelect},
  data() {
    return {
      show: false,
      allGenes: [],
      options: [],
      gene: "ABHD5",
      img64: "",
      loading: false,
      diffList: [],
      allGene: false,
    };
  },
  methods: {
    remoteMethod(query) {
      if (query !== "") {
        this.options = this.allGenes.filter((item) =>
          item.toLowerCase().includes(query.toLowerCase())
        );
      } else {
        this.options = [];
      }
    },
    getDiffPic() {
      this.show = true;
      this.loading = true;
      this.img64 = "";
      // 保持原有 API 调用逻辑
      this.$http.get(this.api.rURL + "/diffpic/" + this.gene).then((res) => {
        this.img64 = res.data;
        this.$http.get(this.api.dzxURL + "/diff/" + this.gene).then((res) => {
          this.diffList = res.data;
        }).finally(() => {
          this.loading = false;
        });
      }).catch(() => {
        // 即使图片请求失败也停止 loading
        this.loading = false;
      });
    },
    downloadDiffImg() {
      const imgHref = this.api.dzxURL + "/diff/down/img/" + this.gene;
      const a = document.createElement("a");
      a.href = imgHref;
      a.click();
    },
    downloadDiffData() {
      const dataHref = this.api.dzxURL + "/diff/down/data/" + this.gene;
      const a = document.createElement("a");
      a.href = dataHref;
      a.click();
    },
  },
  mounted() {
    this.$http.get("http://121.37.88.191:8990/args/homogene").then((res) => {
      this.allGenes = res.data;
    });
  },
};
</script>

<style scoped>
/* 主题色 / 变量 */
:root {
  --primary: #3a8ee6;
  --accent: #e6903a;
  --card-bg: #ffffff;
  --muted: #6b6b6b;
  --surface-shadow: 0 6px 18px rgba(57, 94, 164, 0.08);
}

/* 根容器 */
.diffr-root {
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
  box-shadow: var(--surface-shadow);
  margin-bottom: 16px;
  text-align: left;
}

/* Header */
.diffr-header {
  display: flex;
  justify-content: space-between;
  align-items: flex-start;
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
.marker {
  display: inline-block;
  color: var(--accent);
  margin-right: 8px;
  font-weight: 700;
}

/* Controls / form */
.diffr-controls {
  padding: 12px 18px;
}
.diffr-form {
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
  width: 320px;
  min-width: 180px;
}
.action-btn {
  min-width: 96px;
}
.download-img-btn {
  margin-left: 8px;
}

/* Empty wrapper */
.empty-wrap {
  padding: 60px 0;
  display: flex;
  justify-content: center;
  align-items: center;
}

/* Content layout */
.content-wrap {
  display: grid;
  grid-template-columns: 1fr;
  gap: 16px;
}

/* Image card */
.image-card {
  padding: 12px;
}
.image-toolbar {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 12px;
}
.image-container {
  display: flex;
  justify-content: center;
  align-items: center;
  min-height: 420px;
  border-radius: 8px;
  background: #fafbfd;
  padding: 12px;
  border: 1px solid rgba(58, 142, 230, 0.06);
}
.diff-image {
  max-height: 600px;
  max-width: 100%;
  object-fit: contain;
}

/* Table card */
.table-card {
  padding: 12px;
}
.table-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 10px;
}
.table-title {
  margin: 0;
  font-size: 16px;
  color: #2d2d2d;
}

/* Responsive small screens */
@media (max-width: 880px) {
  .gene-select {
    width: 100%;
    min-width: 0;
  }
  .diffr-form {
    flex-direction: column;
    align-items: stretch;
  }
  .image-container {
    min-height: 280px;
  }
}
</style>
