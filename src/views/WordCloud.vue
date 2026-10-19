<!-- WordCloud.vue -->

<template>
  <div class="wordcloud-wrapper">
    <div class="wordcloud-card">
      <!-- WordCloud SVG -->
      <svg
        :width="width"
        :height="height"
        class="wordcloud-svg"
      >
        <a
          class="fontA"
          v-for="(tag, index) in tags"
          :key="`tag-${index}`"
        >
          <text
            :id="tag.id"
            :x="tag.x"
            :y="tag.y"
            :data-ensemble-id="tag.ID"
            :data-gene="tag.text"
            :font-size="10 * (450 / (450 - tag.z))"
            :fill-opacity="(200 + tag.z) / 400"
            @mousemove="listenerMove"
            @mouseout="listenerOut"
            @click="clickToPage"
          >
            {{ tag.text }}
          </text>
        </a>
      </svg>
    </div>

    <!-- 详情弹窗 -->
    <el-dialog
      :visible.sync="dialogVisible"
      :modal="false"
      width="60%"
      style="height: 80%"
      custom-class="gene-dialog"
    >
      <Listcard
        ref="result"
        :gene="gene"
        :basicShow="dialogVisible"
      />

      <div class="dialog-footer">
        <el-button type="primary" @click="dialogVisible = false">
          Close
        </el-button>
      </div>
    </el-dialog>
  </div>
</template>

<script>
import Listcard from "./browser/Listcardl.vue";

export default {
  name: "WordCloud",
  components: { Listcard },
  props: {
    genes: Array,
  },
  data() {
    return {
      dialogVisible: false,
      id: "",
      gene: "",
      width: 400,
      height: 400,
      tagsNum: 0,
      RADIUS: 190,
      speedX: Math.PI / 720 / 1.5 / 2,
      speedY: Math.PI / 720 / 1.5 / 2,
      tags: [],
      timer: null,
    };
  },
  computed: {
    CX() {
      return this.width / 2;
    },
    CY() {
      return this.height / 2;
    },
  },
  created() {
    if (Array.isArray(this.genes) && this.genes.length > 0) {
      this.initData();
      this.runTags();
    }
  },
  watch: {
    genes: {
      immediate: true,
      handler(newVal) {
        if (Array.isArray(newVal) && newVal.length > 0) {
          this.initData();
          this.runTags();
        }
      },
    },
  },
  methods: {
    initData() {
      const tags = [];
      this.tagsNum = this.genes.length;

      for (let i = 0; i < this.genes.length; i++) {
        const tag = {};
        const k = -1 + (2 * (i + 1) - 1) / this.tagsNum;
        const a = Math.acos(k);
        const b = a * Math.sqrt(this.tagsNum * Math.PI);

        tag.text = this.genes[i].symbol;
        tag.ID = this.genes[i].ensembl_ID;
        tag.x = this.CX + this.RADIUS * Math.sin(a) * Math.cos(b);
        tag.y = this.CY + this.RADIUS * Math.sin(a) * Math.sin(b);
        tag.z = this.RADIUS * Math.cos(a);
        tag.id = i;

        tags.push(tag);
      }
      this.tags = tags;
    },
    rotateX(angleX) {
      const cos = Math.cos(angleX);
      const sin = Math.sin(angleX);
      for (const tag of this.tags) {
        const y1 = (tag.y - this.CY) * cos - tag.z * sin + this.CY;
        const z1 = tag.z * cos + (tag.y - this.CY) * sin;
        tag.y = y1;
        tag.z = z1;
      }
    },
    rotateY(angleY) {
      const cos = Math.cos(angleY);
      const sin = Math.sin(angleY);
      for (const tag of this.tags) {
        const x1 = (tag.x - this.CX) * cos - tag.z * sin + this.CX;
        const z1 = tag.z * cos + (tag.x - this.CX) * sin;
        tag.x = x1;
        tag.z = z1;
      }
    },
    runTags() {
      if (this.timer) {
        clearInterval(this.timer);
      }
      this.timer = setInterval(() => {
        this.rotateX(this.speedX);
        this.rotateY(this.speedY);
      }, 17);
    },
    listenerMove(e) {
      if (e.target.id) {
        clearInterval(this.timer);
      }
    },
    listenerOut(e) {
      if (e.target.id) {
        this.runTags();
      }
    },
    clickToPage(e) {
      this.id = e.target.getAttribute("data-ensemble-id");
      this.gene = e.target.getAttribute("data-gene");
      this.dialogVisible = true;

      this.$nextTick(() => {
        this.$refs.result.getrnadata(this.gene);
      });

      this.$http.get(
        "http://121.37.88.191:8990/args/browser/" + this.gene
      );
    },
  },
  mounted() {
    this.runTags();
  },
};
</script>

<style scoped>
/* ===== 外层布局 ===== */
.wordcloud-wrapper {
  display: flex;
  justify-content: center;
}


.wordcloud-title .subtitle {
  font-size: 12px;
  color: #64748b;
  margin-left: 8px;
}

/* ===== SVG 背景 ===== */
/*.wordcloud-svg {*/
/*  display: block;*/
/*  margin: 0 auto;*/
/*  background: radial-gradient(circle at center, #ffffff 0%, #f1f5ff 70%);*/
/*  border-radius: 50%;*/
/*}*/

/* ===== Gene 文本 ===== */
.fontA {
  fill: #334155;
  font-family: "Inter", "Helvetica Neue", Arial, sans-serif;
  transition: all 0.2s ease;
}

.fontA:hover {
  fill: #2563eb;
  cursor: pointer;
  filter: drop-shadow(0 0 6px rgba(37, 99, 235, 0.45));
}

/* ===== Dialog ===== */
.gene-dialog {
  border-radius: 18px;
  overflow: hidden;
}

.gene-dialog .el-dialog__body {
  padding: 28px 36px 20px;
  background: #f9fbff;
}

.dialog-footer {
  text-align: center;
  padding: 20px 0 10px;
}
</style>
