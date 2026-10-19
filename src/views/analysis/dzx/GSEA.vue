<template>
  <div class="gsea-root">
    <!-- Header -->
    <div class="card header-card">
      <div class="header-left">
        <h2 class="title"><span class="accent">ssGSEA</span></h2>
        <p class="subtitle">
          The function of this module is to analyse differences in 28 immune cell enrichment in specified cancers in patients with varying expression of genes.
        </p>
        <p class="subtitle">
          Samples are grouped by high/low gene expression (same grouping as Survival), then ssGSEA is run using the 28 immune-cell gene sets to obtain enrichment differences between groups.
        </p>
      </div>
    </div>

    <!-- Controls -->
    <div class="card controls-card">
      <el-form :inline="true" class="controls-form" @submit.native.prevent>
        <label class="form-label">Cancer</label>
        <el-select v-model="cancer" filterable placeholder="Select cancer" class="cancer-select" >
          <el-option v-for="c in cancers" :key="c" :label="c" :value="c" />
        </el-select>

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
          @click="getPic"
        >
          <i class="el-icon-picture"></i>&nbsp;Run
        </el-button>

        <el-button
          class="download-btn"
          type="success"
          icon="el-icon-download"
          :disabled="loading || !img64"
          @click="downloadImg"
        >
          Download Image
        </el-button>
      </el-form>
    </div>

    <el-divider />

    <!-- Results -->
    <div v-show="!show" class="empty-wrap">
      <el-empty description="Wait For Your Click" />
    </div>

    <div v-loading="loading" v-show="show" class="card image-card">
      <div class="image-toolbar">
        <div class="img-info"><strong>{{ gene }}</strong> — {{ cancer }}</div>
        <div>
          <el-button
            type="primary"
            size="mini"
            icon="el-icon-download"
            :disabled="loading || !img64"
            @click="downloadImg"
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
          class="gsea-image"
        />
      </div>
    </div>
  </div>
</template>

<script>
import GeneSelect from "../../GeneSelect.vue";

export default {
  name: "GSEA",
  components: {GeneSelect},
  data() {
    return {
      show: false,
      allGenes: [],
      options: [],
      gene: "ABHD5",
      cancer: "BLCA",
      img64: "",
      loading: false,
      cancers: [],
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

    // 获取图片（并在拿到后显示）
    getPic() {
      if (!this.gene || !this.cancer) {
        this.$message.warning("Please select a gene and a cancer.");
        return;
      }
      // 开始请求
      this.loading = true;
      this.img64 = "";
      // 保持现有 API 路径
      this.$http
        .get(this.api.rURL + "/gsea/" + this.gene + "/" + this.cancer)
        .then((res) => {
          // 假设后端返回 base64 字符串（无 data:image 前缀）
          this.img64 = res.data || "";
          // 只有在拿到有效 img64 才显示结果区，避免先显示空白容器
          this.show = !!this.img64;
          if (!this.img64) {
            this.$message.warning("No image returned for this gene/cancer.");
          }
        })
        .catch((err) => {
          console.error("gsea image load error:", err);
          this.$message.error("Failed to load image.");
          this.show = false;
          this.img64 = "";
        })
        .finally(() => {
          this.loading = false;
        });
    },

    // 把 base64 转成 blob 并下载；若没有 img64 则回退到后端下载
    downloadImg() {
      // 如果存在前端 base64，则优先使用
      if (this.img64) {
        try {
          const base64 = this.img64;
          // detect and strip data header if present
          const headerIndex = base64.indexOf("base64,");
          const b64 = headerIndex >= 0 ? base64.slice(headerIndex + 7) : base64;

          const byteCharacters = atob(b64);
          const byteNumbers = new Array(byteCharacters.length);
          for (let i = 0; i < byteCharacters.length; i++) {
            byteNumbers[i] = byteCharacters.charCodeAt(i);
          }
          const byteArray = new Uint8Array(byteNumbers);
          const blob = new Blob([byteArray], { type: "image/png" });

          const url = window.URL.createObjectURL(blob);
          const a = document.createElement("a");
          a.href = url;
          // 文件名：GENE_CANCER.png
          const safeGene = (this.gene || "gene").replace(/[/\\?%*:|"<> ]/g, "_");
          const safeCancer = (this.cancer || "cancer").replace(/[/\\?%*:|"<> ]/g, "_");
          a.download = `${safeGene}_${safeCancer}.png`;
          document.body.appendChild(a);
          a.click();
          a.remove();
          window.URL.revokeObjectURL(url);
          return;
        } catch (e) {
          console.warn("Frontend base64 download failed, falling back to backend link.", e);
          // fallthrough to backend download
        }
      }

      // 后备：调用后端下载链接
      const imgHref = this.api.dzxURL + "/down/gsea/" + this.gene + "/" + this.cancer;
      const a = document.createElement("a");
      a.href = imgHref;
      a.click();
    },
  },
  mounted() {
    // 基因列表（远程）
    this.$http.get("http://121.37.88.191:8990/args/homogene").then((res) => {
      this.allGenes = res.data;
    });

    // 可替换为从后端加载的癌症列表
    this.cancers = [
      "BLCA", "BRCA", "CHOL", "COAD", "ESCA", "HNSC", "KICH", "KIRC",
      "KIRP", "LIHC", "LUAD", "LUSC", "PRAD", "READ", "STAD", "THCA", "UCEC",
    ];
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

.gsea-root {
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
.cancer-select {
  width: 180px;
}
.gene-select {
  width: 320px;
  min-width: 160px;
}
.action-btn {
  min-width: 92px;
}
.download-btn {
  margin-left: 8px;
}

/* Empty */
.empty-wrap {
  padding: 60px 0;
  display: flex;
  justify-content: center;
  align-items: center;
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
.gsea-image {
  max-height: 700px;
  max-width: 100%;
  object-fit: contain;
}

/* Responsive */
@media (max-width: 880px) {
  .cancer-select, .gene-select {
    width: 100%;
  }
  .controls-form {
    flex-direction: column;
    align-items: stretch;
  }
  .image-container {
    min-height: 280px;
  }
}
</style>
