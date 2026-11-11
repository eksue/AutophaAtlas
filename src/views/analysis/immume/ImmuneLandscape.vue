<template>
  <div class="cp-root">
    <div class="card header-card">
      <div class="header-left">
        <h2 class="title"><span class="accent">Pan-cancer Immnue Landscape</span></h2>
        <p class="subtitle">
          Compare paired primary tumor and adjacent normal immune features across TCGA cancers.
        </p>
      </div>
    </div>

    <div class="card controls-card">
      <el-form :inline="true" class="controls-form" @submit.native.prevent>
        <label class="form-label">Cancer</label>
        <el-select
          v-model="cancer"
          filterable
          class="cancer-select"
          placeholder="Select a cancer type"
        >
          <el-option
            v-for="item in cancers"
            :key="item"
            :label="item"
            :value="item"
          />
        </el-select>

        <el-button
          type="primary"
          class="action-btn"
          :loading="loading"
          @click="loadPlot"
        >
          <i class="el-icon-picture"></i>&nbsp;Run
        </el-button>

        <el-button
          type="success"
          icon="el-icon-download"
          :disabled="loading || !show"
          @click="exportPng"
        >
          Export PNG
        </el-button>

        <el-button
          type="primary"
          plain
          icon="el-icon-document"
          :disabled="loading || !show"
          @click="exportPdf"
        >
          Export PDF
        </el-button>
      </el-form>
    </div>

    <el-divider />

    <div v-show="!show && !loading" class="empty-wrap card">
      <el-empty description="Wait For Your Click" />
    </div>

    <div v-loading="loading" v-show="show || loading" class="card content-card">
      <div class="content-grid">
        <div class="content-left">
          <div class="content-toolbar">
            <div class="img-info"><strong>{{ displayedCancer }}</strong></div>
            <div>
              <el-button
                type="primary"
                size="mini"
                icon="el-icon-download"
                :disabled="loading || !show"
                @click="exportPng"
              >
                PNG
              </el-button>
              <el-button
                type="primary"
                size="mini"
                plain
                icon="el-icon-document"
                :disabled="loading || !show"
                @click="exportPdf"
                style="margin-left:8px"
              >
                PDF
              </el-button>
            </div>
          </div>

          <div class="image-wrap">
            <el-image
              v-if="show"
              :src="imagePath"
              :preview-src-list="[imagePath]"
              fit="contain"
              class="landscape-image"
            />
            <div v-else class="no-image">No image available</div>
          </div>

          <div class="note" v-if="note">{{ note }}</div>
        </div>
      </div>
    </div>
  </div>
</template>

<script>
import jsPDF from "jspdf";

export default {
  name: "ImmuneLandscape",
  data() {
    return {
      cancers: [
        "BLCA", "BRCA", "COAD", "HNSC", "KICH", "KIRC", "KIRP",
        "LIHC", "LUAD", "LUSC", "PRAD", "STAD", "THCA", "UCEC"
      ],
      cancer: "HNSC",
      displayedCancer: "",
      show: false,
      loading: false,
      note: ""
    };
  },
  computed: {
    imagePath() {
      if (!this.displayedCancer) return "";
      return `static/results/immune-landscape/png/${this.displayedCancer}_paired_immune_landscape.png`;
    }
  },
  methods: {
    loadPlot() {
      if (!this.cancer) {
        this.$message.warning("Please select a cancer type.");
        return;
      }

      this.loading = true;
      this.show = false;
      this.note = "";
      const selected = this.cancer;
      const src = `static/results/immune-landscape/png/${selected}_paired_immune_landscape.png`;
      const image = new Image();

      image.onload = () => {
        this.displayedCancer = selected;
        this.show = true;
        this.loading = false;
      };
      image.onerror = () => {
        this.loading = false;
        this.note = `No immune landscape image is available for ${selected}.`;
        this.$message.error("Failed to load the immune landscape image.");
      };
      image.src = src;
    },

    downloadBlob(blob, filename) {
      const url = window.URL.createObjectURL(blob);
      const anchor = document.createElement("a");
      anchor.href = url;
      anchor.download = filename;
      document.body.appendChild(anchor);
      anchor.click();
      anchor.remove();
      window.URL.revokeObjectURL(url);
    },

    exportPng() {
      if (!this.show || !this.imagePath) {
        this.$message.warning("No image to export.");
        return;
      }

      fetch(this.imagePath)
        .then((response) => {
          if (!response.ok) throw new Error("PNG request failed");
          return response.blob();
        })
        .then((blob) => {
          this.downloadBlob(blob, `${this.displayedCancer}_paired_immune_landscape.png`);
        })
        .catch((error) => {
          console.error("export png failed", error);
          this.$message.error("Export PNG failed.");
        });
    },

    exportPdf() {
      if (!this.show || !this.imagePath) {
        this.$message.warning("No image to export.");
        return;
      }

      const image = new Image();
      image.onload = () => {
        try {
          const orientation = image.naturalWidth >= image.naturalHeight ? "landscape" : "portrait";
          const doc = new jsPDF({ orientation, unit: "pt", format: "a4" });
          const pageW = doc.internal.pageSize.getWidth();
          const pageH = doc.internal.pageSize.getHeight();
          const margin = 24;
          const scale = Math.min(
            (pageW - margin * 2) / image.naturalWidth,
            (pageH - margin * 2) / image.naturalHeight
          );
          const width = image.naturalWidth * scale;
          const height = image.naturalHeight * scale;
          const x = (pageW - width) / 2;
          const y = (pageH - height) / 2;

          doc.addImage(image, "PNG", x, y, width, height);
          doc.save(`${this.displayedCancer}_paired_immune_landscape.pdf`);
        } catch (error) {
          console.error("export pdf failed", error);
          this.$message.error("Export PDF failed.");
        }
      };
      image.onerror = () => this.$message.error("Export PDF failed.");
      image.src = this.imagePath;
    }
  }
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

.card {
  background: var(--card-bg);
  border-radius: 10px;
  padding: 16px;
  box-shadow: var(--shadow);
  text-align: left;
  margin-bottom: 16px;
}

.header-card { padding: 18px; display:flex; gap:12px; }
.title { margin: 0 0 6px 0; font-size: 22px; color: #222; }
.title .accent { color: var(--primary); font-weight: 700; }
.subtitle { margin: 6px 0; font-size: 13px; color: #4a4a4a; }

.controls-card { padding: 12px 18px; }
.controls-form { display: flex; align-items: center; gap: 12px; flex-wrap: wrap; }
.form-label { font-weight: 600; min-width: 60px; }
.cancer-select { width: 360px; min-width: 160px; }
.action-btn { min-width: 92px; }

.empty-wrap { padding: 60px 0; display:flex; justify-content:center; align-items:center; }

.content-card { padding: 12px; }
.content-grid { display: flex; gap: 18px; align-items: flex-start; flex-wrap: wrap; }
.content-left { flex: 1 1 100%; min-width: 320px; background: #fff; border-radius: 8px; padding: 12px; box-shadow: var(--shadow); }
.content-toolbar { display:flex; justify-content:space-between; align-items:center; margin-bottom:8px; }
.image-wrap {
  display: flex;
  justify-content: flex-start;
  align-items: flex-start;
  min-height: 420px;
  background: #fafbfd;
  border-radius: 8px;
  padding: 12px;
  border: 1px solid rgba(58,142,230,0.06);
  overflow-x: auto;
  overflow-y: hidden;
}
.landscape-image {
  width: 1800px;
  min-width: 1800px;
  max-width: none;
  height: auto;
  object-fit: contain;
  cursor: zoom-in;
}
.no-image { color:#888; }
.note { margin-top: 8px; color: #777; font-size: 13px; }

@media (max-width: 980px) {
  .content-grid { flex-direction: column; }
  .content-left { flex: 1 1 100%; min-width: unset; }
  .image-wrap { min-height: 280px; }
  .cancer-select { width: 100%; }
  .landscape-image { width: 1500px; min-width: 1500px; }
}
</style>
