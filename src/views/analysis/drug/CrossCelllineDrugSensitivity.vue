<template>
  <div class="cp-root">
    <!-- Header -->
    <div class="card header-card">
      <div class="header-left">
        <h2 class="title"><span class="accent">Cross-Cellline Drug Sensitivity Analysis</span></h2>
        <p class="subtitle">
          Analyze drug susceptibility across cell lines for a selected gene.
        </p>
        <p class="subtitle small-desc">
          <!-- English description requested -->
          <strong>Description:</strong>
        <ol style="margin:6px 0 0 18px; padding:0;">
          <li><strong>Ranking basis:</strong> Drugs are ranked by the absolute value of Spearman correlation between drug sensitivity (IC50) and ABL1 expression.</li>
        </ol>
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
<!--          :loading="loadingGenes"-->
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
          :loading="overallLoading"
          @click="fetchImages"
        >
          <i class="el-icon-picture"></i>&nbsp;Run
        </el-button>

        <el-button
          type="success"
          icon="el-icon-download"
          :disabled="!currentImageUrl"
          @click="exportPng"
        >
          Export PNG
        </el-button>

        <el-button
          type="primary"
          plain
          icon="el-icon-document"
          :disabled="!currentImageUrl"
          @click="exportPdf"
          style="margin-left:8px"
        >
          Export PDF
        </el-button>

        <!-- Toggle which image to show -->
        <el-radio-group v-model="visibleImage" size="small" style="margin-left:16px">
          <el-radio-button label="combined">Combined plot</el-radio-button>
          <el-radio-button label="matrix">Expression matrix</el-radio-button>
        </el-radio-group>
      </el-form>
    </div>

    <el-divider />

    <!-- Empty / Loading -->
    <div v-show="!anyFetched && !overallLoading" class="empty-wrap card">
      <el-empty description="Click Run to load results" />
    </div>

    <div v-show="overallLoading" class="card content-card">
      <el-row :gutter="16" type="flex" align="middle" justify="center" style="min-height:240px">
        <el-col :span="24" style="text-align:center">
          <el-spinner type="flower" />
          <div style="margin-top:8px;color:var(--muted)">Loading images — large files may take a few seconds.</div>
        </el-col>
      </el-row>
    </div>

    <!-- Content -->
    <div v-show="!overallLoading && anyFetched" class="card content-card">
      <div class="content-grid">
        <div class="content-left">
          <div class="content-toolbar">
            <div class="img-info"><strong>{{ gene }}</strong> — <small>{{ visibleImageLabel }}</small></div>
            <div>
              <el-button
                type="primary"
                size="mini"
                icon="el-icon-download"
                :disabled="!currentImageUrl"
                @click="exportPng"
              >
                PNG
              </el-button>
              <el-button
                type="primary"
                size="mini"
                plain
                icon="el-icon-document"
                :disabled="!currentImageUrl"
                @click="exportPdf"
                style="margin-left:8px"
              >
                PDF
              </el-button>
            </div>
          </div>

          <div class="image-wrap">
            <!-- Show placeholder / error / image depending on state -->
            <div v-if="visibleImage === 'combined'">
              <div v-if="combinedError" class="no-image">Failed to load combined plot.</div>
              <img
                v-else-if="combinedLoaded"
                :src="combinedUrl"
                class="drug-image"
                alt="combined plot"
                @load="onImgLoad('combined')"
                @error="onImgError('combined')"
                crossorigin="anonymous"
              />
              <div v-else class="no-image">Combined plot not available yet.</div>
            </div>

            <div v-else>
              <div v-if="matrixError" class="no-image">Failed to load expression matrix plot.</div>
              <img
                v-else-if="matrixLoaded"
                :src="matrixUrl"
                class="drug-image"
                alt="matrix plot"
                style="max-height: 90vh"
                @load="onImgLoad('matrix')"
                @error="onImgError('matrix')"
                crossorigin="anonymous"
              />
              <div v-else class="no-image">Expression matrix not available yet.</div>
            </div>
          </div>

          <div class="note" v-if="note">{{ note }}</div>
        </div>
      </div>
    </div>
  </div>
</template>

<script>
/*
  CrossCelllineDrugSensitivity.vue
  - Name: CrossCelllineDrugSensitivity
  - Loads two large images asynchronously (without Promise.all)
  - Builds URLs using IMG_PREFIX + gene + file names (as provided)
*/
import jsPDF from "jspdf";
import GeneSelect from "../../GeneSelect.vue";

export default {
  name: "CrossCelllineDrugSensitivity",
  components: {GeneSelect},
  data() {
    return {
      // image state
      combinedLoaded: false,
      combinedError: false,
      matrixLoaded: false,
      matrixError: false,
      combinedUrl: "",
      matrixUrl: "",

      // UI state
      gene: "ABL1",
      allGenes: [],
      options: [],
      loadingGenes: false,
      note: "",
      visibleImage: "combined", // 'combined' or 'matrix'

      // control flags
      fetchingCombined: false,
      fetchingMatrix: false,
    };
  },
  computed: {
    // base prefix (modify if needed)
    IMG_PREFIX() {
      // use the prefix you gave; modify if you want a variable prefix
      return "http://tmliang.cn/pic/yxn/drugResults";
    },
    combinedFilename() {
      // pattern: <GENE>_combined_top_drugs.png
      return `${encodeURIComponent(this.gene)}_combined_top_drugs.png`;
    },
    matrixFilename() {
      // pattern: <GENE>_expr_pointmatrix_drug_vs_cellline_top40.png
      return `${encodeURIComponent(this.gene)}_expr_pointmatrix_drug_vs_cellline_top40.png`;
    },
    combinedFullUrl() {
      return `${this.IMG_PREFIX}/${this.combinedFilename}`;
    },
    matrixFullUrl() {
      return `${this.IMG_PREFIX}/${this.matrixFilename}`;
    },
    // overall loading: true if any image currently fetching
    overallLoading() {
      return this.fetchingCombined || this.fetchingMatrix;
    },
    anyFetched() {
      return this.combinedLoaded || this.matrixLoaded || this.combinedError || this.matrixError;
    },
    currentImageUrl() {
      return this.visibleImage === "combined" ? (this.combinedLoaded ? this.combinedUrl : null) : (this.matrixLoaded ? this.matrixUrl : null);
    },
    visibleImageLabel() {
      return this.visibleImage === "combined" ? "Combined top drugs" : "Expression matrix (top cell lines)";
    },
  },
  methods: {
    remoteMethod(query) {
      if (!query) {
        this.options = [];
        return;
      }
      this.options = (this.allGenes || []).filter((item) =>
        item.toLowerCase().includes(query.toLowerCase())
      );
    },

    // entry point: fetch both images (two independent async flows)
    fetchImages() {
      if (!this.gene) {
        this.$message.warning("Please enter or select a gene.");
        return;
      }

      // reset states
      this.combinedLoaded = this.matrixLoaded = false;
      this.combinedError = this.matrixError = false;
      this.combinedUrl = this.matrixUrl = "";
      this.note = "";
      // start two independent fetch flows (do NOT use Promise.all)
      this.fetchCombined();
      this.fetchMatrix();
    },

    // fetch combined image: try HEAD first to check existence, then set src
    fetchCombined() {
      this.fetchingCombined = true;
      this.combinedError = false;
      const url = this.combinedFullUrl;

      // Attempt a lightweight HEAD-like request if available; if not, fallback to trying to load the image by setting img.src.
      // Many servers don't support HEAD; to keep compatibility we simply assign src to an Image to test load/error.
      const img = new Image();
      img.crossOrigin = "anonymous";
      img.onload = () => {
        // image exists and loaded
        this.combinedLoaded = true;
        this.combinedUrl = url;
        this.fetchingCombined = false;
        this.note = "";
      };
      img.onerror = () => {
        this.combinedLoaded = false;
        this.combinedError = true;
        this.combinedUrl = "";
        this.fetchingCombined = false;
        this.note = `Combined plot not found at ${url}`;
        console.warn("Combined image load failed:", url);
      };
      // start loading
      img.src = url;
    },

    // fetch matrix image separately (independent)
    fetchMatrix() {
      this.fetchingMatrix = true;
      this.matrixError = false;
      const url = this.matrixFullUrl;

      const img = new Image();
      img.crossOrigin = "anonymous";
      img.onload = () => {
        this.matrixLoaded = true;
        this.matrixUrl = url;
        this.fetchingMatrix = false;
        // do not overwrite note if combined had an error; append
        if (!this.note) this.note = "";
      };
      img.onerror = () => {
        this.matrixLoaded = false;
        this.matrixError = true;
        this.matrixUrl = "";
        this.fetchingMatrix = false;
        const msg = `Expression matrix plot not found at ${url}`;
        this.note = this.note ? this.note + " | " + msg : msg;
        console.warn("Matrix image load failed:", url);
      };
      img.src = url;
    },

    // image element load/error handlers (not strictly necessary since we use Image() prefetch)
    onImgLoad(which) {
      // no-op, kept for compatibility or analytics
      // console.log(which, "img element loaded");
    },
    onImgError(which) {
      // fallback: mark error
      if (which === "combined") {
        this.combinedError = true;
        this.combinedLoaded = false;
      } else {
        this.matrixError = true;
        this.matrixLoaded = false;
      }
    },

    // Export current visible image as PNG (download)
// 强制下载：优先通过 fetch->blob -> a.download；若失败（CORS 或 fetch 错误），回退到后端下载链接
    async exportPng() {
      const url = this.currentImageUrl;
      if (!url) {
        this.$message.warning("No image to export.");
        return;
      }

      const safeGene = (this.gene || "gene").replace(/[/\\?%*:|"<> ]/g, "_");
      const suffix = this.visibleImage === "combined" ? "combined_top_drugs" : "expr_pointmatrix_top40";
      const filename = `${safeGene}_${suffix}.png`;

      try {
        // 尝试 fetch 图片资源为 blob（需要服务器允许 CORS）
        const resp = await fetch(url, { mode: "cors" });
        if (!resp.ok) throw new Error("Network response was not ok: " + resp.status);
        const blob = await resp.blob();

        // 创建下载链接并触发
        const blobUrl = window.URL.createObjectURL(blob);
        const a = document.createElement("a");
        a.href = blobUrl;
        a.download = filename;
        document.body.appendChild(a);
        a.click();
        a.remove();
        window.URL.revokeObjectURL(blobUrl);
        this.$message.success("Download started.");
        return;
      } catch (err) {
        console.warn("exportPng fetch->blob failed, falling back to server download. Error:", err);
        // 回退到后端下载 endpoint（假设后端能响应 attachment）
        // 你可以调整为你的后端下载地址（示例保留你之前的 host/path）
        const fallbackUrl = `http://tmliang.cn/pic/yxn/drugResults/${encodeURIComponent(this.gene)}_${this.visibleImage === 'combined' ? 'combined_top_drugs.png' : 'expr_pointmatrix_drug_vs_cellline_top40.png'}`;

        // If you have a backend endpoint that forces download, use it, e.g.:
        // const fallbackUrl = `http://121.37.88.191:8989/down/drug/${encodeURIComponent(this.gene)}`;

        // Try opening fallback in new tab but with download hint — many servers ignore a.download cross-origin,
        // so we use location.href to navigate (will open, but if server sets Content-Disposition it will download).
        try {
          const a2 = document.createElement('a');
          a2.href = fallbackUrl;
          a2.target = '_blank';
          // Note: setting download on cross-origin links is often ignored by browsers, but keep it harmless.
          a2.download = filename;
          document.body.appendChild(a2);
          a2.click();
          a2.remove();
          this.$message.info("If direct blob download failed due to CORS, opened fallback URL. If server sets attachment header it will download.");
        } catch (e2) {
          console.error("Fallback download also failed", e2);
          this.$message.error("Download failed. Server may block cross-origin requests. Try backend download endpoint.");
        }
      }
    },

    // Export current visible image into a PDF using jsPDF
    async exportPdf() {
      const url = this.currentImageUrl;
      if (!url) {
        this.$message.warning("No image to export.");
        return;
      }

      try {
        // Load image as blob (fetch) then embed in PDF so it will be consistent cross-browser.
        const resp = await fetch(url, { mode: "cors" });
        if (!resp.ok) throw new Error("Failed to fetch image for PDF.");
        const blob = await resp.blob();
        const reader = new FileReader();
        reader.onloadend = () => {
          const base64data = reader.result;
          try {
            const doc = new jsPDF({
              orientation: "landscape",
              unit: "px",
              format: "a4",
            });
            const pageW = doc.internal.pageSize.getWidth();
            const pageH = doc.internal.pageSize.getHeight();
            const margin = 20;
            const imgW = pageW - margin * 2;
            const imgH = pageH - margin * 2;
            doc.addImage(base64data, "PNG", margin, margin, imgW, imgH);
            const safeGene = (this.gene || "gene").replace(/[/\\?%*:|"<> ]/g, "_");
            const suffix = this.visibleImage === "combined" ? "combined_top_drugs" : "expr_pointmatrix_top40";
            doc.save(`${safeGene}_${suffix}.pdf`);
          } catch (e) {
            console.error("pdf save failed", e);
            this.$message.error("Export PDF failed.");
          }
        };
        reader.readAsDataURL(blob);
      } catch (e) {
        console.error("exportPdf error:", e);
        this.$message.error("Export PDF failed to fetch image.");
      }
    },
  },
  mounted() {
    // try load a gene list from your dev endpoint similar to original component
    this.loadingGenes = true;
    this.$http
      .get("http://121.37.88.191:8990/args/homogene")
      .then((res) => {
        this.allGenes = res.data || [];
      })
      .catch(() => {
        this.allGenes = [];
      })
      .finally(() => {
        this.loadingGenes = false;
      });

    // optionally pre-fetch ABL1 images once mounted
    // do not auto-run; wait user click to avoid unnecessary network usage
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

.cp-root {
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
.header-card { padding: 18px; display:flex; gap:12px; }
.title { margin: 0 0 6px 0; font-size: 22px; color: #222; }
.title .accent { color: var(--primary); font-weight: 700; }
.subtitle { margin: 6px 0; font-size: 13px; color: #4a4a4a; }
.small-desc { font-size: 12px; color: #555; margin-top: 8px; }

/* controls */
.controls-card { padding: 12px 18px; }
.controls-form { display: flex; align-items: center; gap: 12px; flex-wrap: wrap; }
.form-label { font-weight: 600; min-width: 60px; }
.gene-select { width: 360px; min-width: 160px; }
.action-btn { min-width: 92px; }

/* empty */
.empty-wrap { padding: 60px 0; display:flex; justify-content:center; align-items:center; }

/* content */
.content-card { padding: 12px; }
.content-grid { display: flex; gap: 18px; align-items: flex-start; flex-wrap: wrap; }
.content-left { flex: 1 1 100%; min-width: 320px; background: #fff; border-radius: 8px; padding: 12px; box-shadow: var(--shadow); }
.content-toolbar { display:flex; justify-content:space-between; align-items:center; margin-bottom:8px; }
.image-wrap { display:flex; justify-content:center; align-items:center; min-height:420px; background:#fafbfd; border-radius:8px; padding:12px; border:1px solid rgba(58,142,230,0.06); }
.drug-image { max-width:100%; max-height:100%; object-fit:contain; }
.no-image { color:#888; }
.note { margin-top: 8px; color: #777; font-size: 13px; }

/* responsive */
@media (max-width: 980px) {
  .content-grid { flex-direction: column; }
  .content-left { flex: 1 1 100%; min-width: unset; }
  .image-wrap { min-height: 280px; }
}
</style>
