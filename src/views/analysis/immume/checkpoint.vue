<template>
  <div class="cp-root">
    <!-- Header -->
    <div class="card header-card">
      <div class="header-left">
        <h2 class="title"><span class="accent">Immune Checkpoint Analysis</span></h2>
        <p class="subtitle">
          Analyze checkpoint-related expression across cancers. Outputs: checkpoint plot.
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
          @click="getCheckpointPic"
        >
          <i class="el-icon-picture"></i>&nbsp;Run
        </el-button>

        <el-button
          type="success"
          icon="el-icon-download"
          :disabled="loading || !png64"
          @click="exportPng"
        >
          Export PNG
        </el-button>
      </el-form>
    </div>

    <el-divider />

    <!-- Content -->
    <div v-show="!show && !loading" class="empty-wrap card">
      <el-empty description="Wait For Your Click" />
    </div>

    <div v-loading="loading" v-show="show" class="card content-card">
      <div class="content-grid">
        <!-- Image only -->
        <div class="content-left">
          <div class="content-toolbar">
            <div class="img-info"><strong>{{ gene }}</strong></div>
            <div>
              <el-button
                type="primary"
                size="mini"
                icon="el-icon-download"
                :disabled="loading || !png64"
                @click="exportPng"
              >
                Export PNG
              </el-button>
            </div>
          </div>

          <div class="image-wrap">
            <el-image
              v-if="png64"
              :src="'data:image/png;base64,' + png64"
              fit="contain"
              class="checkpoint-image"
              preview
            />
            <div v-else class="no-image">No image available</div>
          </div>
        </div>
      </div>
    </div>
  </div>
</template>

<script>
import GeneSelect from "../../GeneSelect.vue";

export default {
  name: "ImmuneCheckpoint",
  components: {GeneSelect},
  data() {
    return {
      png64: "",
      show: false,
      allGenes: [],
      options: [],
      gene: "ABHD5",
      loading: false,
    };
  },
  methods: {
    // remote fuzzy search for genes (client-side filter of loaded list)
    remoteMethod(query) {
      if (!query) {
        this.options = [];
        return;
      }
      this.options = (this.allGenes || []).filter((item) =>
        item.toLowerCase().includes(query.toLowerCase())
      );
    },

    // fetch image from the fixed test IP (only image)
    getCheckpointPic() {
      if (!this.gene) {
        this.$message.warning("Please enter or select a gene.");
        return;
      }
      this.loading = true;
      this.png64 = "";
      this.show = false;

      const imgUrl = `http://121.37.88.191:8989/r/immu/checkpoint/${encodeURIComponent(this.gene)}`;

      this.$http
        .get(imgUrl)
        .then((res) => {
          // axios returns res.data
          this.png64 = res && res.data ? res.data : "";
        })
        .catch((err) => {
          console.error("checkpoint image fetch error:", err);
          this.$message.error("Failed to load checkpoint image.");
          this.png64 = "";
        })
        .finally(() => {
          this.loading = false;
          this.show = !!this.png64;
        });
    },

    // Export image from base64 (frontend), fallback to backend download if needed
    exportPng() {
      if (!this.png64) {
        this.$message.warning("No image to export.");
        return;
      }
      try {
        const base64 = this.png64;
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
        const safeGene = (this.gene || "gene").replace(/[/\\?%*:|"<> ]/g, "_");
        a.download = `${safeGene}_checkpoint.png`;
        document.body.appendChild(a);
        a.click();
        a.remove();
        window.URL.revokeObjectURL(url);
      } catch (e) {
        console.warn("export png failed, falling back to backend download", e);
        const href = `http://121.37.88.191:8989/down/immu/checkpoint/${encodeURIComponent(this.gene)}`;
        const a = document.createElement("a");
        a.href = href;
        a.click();
      }
    },
  },
  mounted() {
    // load gene list from local dev server (same as other components)
    this.$http.get("http://121.37.88.191:8990/args/homogene").then((res) => {
      this.allGenes = res.data || [];
    }).catch(() => {
      this.allGenes = [];
    });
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
  text-align: left;
  padding: 16px;
  box-shadow: var(--shadow);
  margin-bottom: 16px;
}

/* header */
.header-card { padding: 18px; display:flex; gap:12px; }
.title { margin: 0 0 6px 0; font-size: 22px; color: #222; }
.title .accent { color: var(--primary); font-weight: 700; }
.subtitle { margin: 6px 0; font-size: 13px; color: #4a4a4a; }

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
.content-grid {
  display: flex;
  gap: 18px;
  align-items: flex-start;
  flex-wrap: wrap;
}
.content-left {
  flex: 1 1 100%;
  min-width: 320px;
  background: #fff;
  border-radius: 8px;
  padding: 12px;
  box-shadow: var(--shadow);
}
.content-toolbar { display:flex; justify-content:space-between; align-items:center; margin-bottom:8px; }
.image-wrap { display:flex; justify-content:center; align-items:center; min-height:420px; background:#fafbfd; border-radius:8px; padding:12px; border:1px solid rgba(58,142,230,0.06); }
.checkpoint-image { max-width:100%; max-height:100%; object-fit:contain; }
.no-image { color:#888; }

/* responsive */
@media (max-width: 980px) {
  .content-grid { flex-direction: column; }
  .content-left { flex: 1 1 100%; min-width: unset; }
  .image-wrap { min-height: 280px; }
}
</style>
