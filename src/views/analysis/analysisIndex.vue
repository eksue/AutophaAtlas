<template>
  <div class="analysisIndex">
    <div class="landing-root">
      <header class="header">
        <h2 style="color: #2c3e50;text-shadow: 0 2px 2px rgba(73,73,73,0.2) ">Molecular Landscape</h2>
        <p style="margin:0; color:#6b7280;">
          The molecular landscape section focuses on human autophagy-related genes and provides three major analytical modules:
          basic pan-cancer analysis, immune analysis, and drug-related analysis. These analyses are highly valuable, as they
          not only deepen our understanding of the complex mechanisms underlying cancer development—such as how
          autophagy-related genes interact with cancer cells and the immune system—but also offer critical theoretical support
          for developing more targeted cancer therapies. Ultimately, they help advance precision medicine and bring new hope to
          cancer patients.
        </p>
      </header>

      <section class="main-stage">
        <button class="stage-nav left" @click="prevModule">‹</button>

        <div class="stage-track">
          <!-- 始终只渲染三个卡片： [left, active, right] -->
          <div
            v-for="(m, i) in displayModules"
            :key="m.key"
            :class="[
            'main-card',
            { left: i === 0, active: i === 1, right: i === 2 }
          ]"
            @click="handleModuleClick(m)"
          >
            <div class="card-inner">
              <div class="card-header">
                <div class="card-thumb">
                  <img :src="m.thumb || placeholderSvg" :alt="m.title" />
                </div>
                <div class="card-title">{{ m.title }}</div>
                <div class="card-desc">{{ m.desc }}</div>
              </div>

              <div class="card-body">
                <!-- 活动卡：显示完整轮播 -->
                <div v-if="isActiveModule(m)" class="func-carousel" @mouseenter="pauseAuto" @mouseleave="startAuto">
                  <button class="fc-btn left" @click.stop="prevSlide">‹</button>

                  <div class="fc-window">
                    <div
                      v-for="(it, idx) in m.features"
                      :key="it.key"
                      class="fc-card"
                      :class="{ show: idx === getActiveSlide() }"
                    >
                      <div class="fc-img" @click.stop="onFunctionClick(it)">
                        <img :src="it.thumb || fcPlaceholder" :alt="it.title" />
                      </div>
                      <button class="fc-btn right" @click.stop="nextSlide" style="margin-top: 78px">›</button>

                      <div class="fc-meta">
                        <div class="fc-title">{{ it.title }}</div>
                        <div class="fc-desc">{{ it.desc }}</div>
                        <div class="start-analysis-inline">
                          <button @click.stop="startAnalysis(m.key, it.key)">Start Analysis</button>
                        </div>
                        <div class="fc-dots">
                  <span
                    v-for="(it, d) in m.features"
                    :key="it.key + '-dot'"
                    :class="{ dot: true, active: d === getActiveSlide() }"
                    @click.stop="setSlide(d)"
                  ></span>
                        </div>

                      </div>
                    </div>
                  </div>


                </div>

                <!-- 非活动卡：显示前三个功能的缩略预览 -->
                <div v-else class="preview-features">
                  <div
                    v-for="(f, idx) in m.features.slice(0, 3)"
                    :key="f.key + '-pre'"
                    class="preview-item"
                  >
                    <img :src="f.thumb || placeholderSmall" :alt="f.title" />
                    <div class="p-title">{{ f.title }}</div>
                  </div>
                </div>


              </div>
            </div>
          </div>
        </div>

        <button class="stage-nav right" @click="nextModule">›</button>
      </section>

      <section class="indicator">
      <span
        v-for="(m, i) in modules"
        :key="m.key + '-ind'"
        :class="{ dot: true, active: i === activeModule }"
        @click="goTo(i)"
      ></span>
      </section>

      <footer class="footer-note">
        You can click "Start Analysis" to initiate the analysis you are interested in.
      </footer>
    </div>

  </div>
</template>

<script>
export default {
  name: "AnalysisIndex",

  data() {
    const placeholderSvg =
      "data:image/svg+xml;utf8," +
      encodeURIComponent(
        `<svg xmlns="http://www.w3.org/2000/svg" width="640" height="240">
           <rect width="100%" height="100%" fill="#eaf4ff"/>
           <text x="50%" y="50%" dominant-baseline="middle" text-anchor="middle" fill="#486ca8" font-size="20">模块占位图</text>
         </svg>`
      );

    const placeholderSmall =
      "data:image/svg+xml;utf8," +
      encodeURIComponent(
        `<svg xmlns="http://www.w3.org/2000/svg" width="120" height="80">
           <rect width="100%" height="100%" fill="#f3f8ff"/>
           <text x="50%" y="50%" dominant-baseline="middle" text-anchor="middle" fill="#4b77a6" font-size="12">缩略</text>
         </svg>`
      );

    const fcPlaceholder =
      "data:image/svg+xml;utf8," +
      encodeURIComponent(
        `<svg xmlns="http://www.w3.org/2000/svg" width="420" height="180">
           <rect width="100%" height="100%" fill="#f0f7ff"/>
           <text x="50%" y="50%" dominant-baseline="middle" text-anchor="middle" fill="#3765a2" font-size="16">示意图</text>
         </svg>`
      );

    return {
      placeholderSvg,
      placeholderSmall,
      fcPlaceholder,

      // 三大模块定义
      modules: [
        {
          key: "pan-cancer",
          title: "basic analysis",
          desc: "mRNA Expression / Survival / ssGSEA / CNV / Mutation / DNA Methylation",
          thumb: require("../../assets/sample_basic1.png"),
          features: [
            {
              key: "diffr",
              title: "mRNA Expression",
              desc: "Pan-cancer expression comparison",
              thumb: require("../../assets/analysissample/ABHD5_mRNA-1_mini.png")
            },
            {
              key: "surv",
              title: "Survival",
              desc: "KM survival analysis",
              thumb: require("../../assets/analysissample/ABHD5_BLCA_Surv_mini.png")
            },
            {
              key: "gsea",
              title: "ssGSEA",
              desc: "Pathway enrichment heatmap",
              thumb: require("../../assets/analysissample/ABHD5_BLCA_mini.png")
            },
            {
              key: "cnv",
              title: "CNV",
              desc: "Copy number variation",
              thumb: require("../../assets/analysissample/ABHD5_CNV_mini.png")
            },
            {
              key: "mut",
              title: "Mutation",
              desc: "Mutation frequency & type",
              thumb: require("../../assets/analysissample/ABHD5_mutation_mini.png")
            },
            {
              key: "methy",
              title: "DNA Methylation",
              desc: "Methylation correlation",
              thumb: require("../../assets/analysissample/ABHD5_methylation_mini.png")
            }
          ],
        },
        {
          key: "immune",
          title: "immune analysis",
          desc: "Checkpoint / Chemokine / Receptor / Stimulator / Inhibitor",
          thumb: require("../../assets/sample_immune2.png"),
          features: [
            { key: "checkpoint", title: "Checkpoint", desc: "Immune checkpoint correlation", thumb: require("../../assets/analysissample/ABHD5_checkpoint_mini.png") },
            { key: "chemokine", title: "Chemokine", desc: "Chemokine bubble plot", thumb: require("../../assets/analysissample/ABHD5_chemokine_mini.png") },
            { key: "receptor", title: "Receptor", desc: "Receptor expression analysis", thumb: require("../../assets/analysissample/ABHD5_receptor_mini.png") },
            { key: "immustimulator", title: "Immune Stimulator", desc: "Immune stimulatory factors", thumb: require("../../assets/analysissample/ABHD5_immuinhibitor_mini.png") },
            { key: "immuinhibitor", title: "Immune Inhibitor", desc: "Immune inhibitory factors", thumb: require("../../assets/analysissample/ABHD5_immustimulator_mini.png") }
          ]
        },
        {
          key: "drug",
          title: "drug analysis",
          desc: "Drug Sensitivity / Top drugs",
          thumb: require("../../assets/sample_drug2.png"),
          features: [
            { key: "drug", title: "Drug Analysis", desc: "Drug sensitivity correlation", thumb: require("../../assets/analysissample/ABHD5_drug_mini.png") },
            { key: "CrossCell", title: "Cross-Cellline Drug Analysis", desc: "Cross-Cellline Drug sensitivity correlation", thumb: require("../../assets/analysissample/crosscell.png") }

          ]
        },
        {
          key: "MolecularOverview", // 模块唯一标识
          title: "molecular landscape", // 卡片标题（可修改）
          desc: "Molecular Landscape / Core Gene Analysis / Expression Analysis", // 卡片描述（可修改）
          thumb: require("../../assets/sample_immune2.png"), // 替换为你的图片路径
          features: [
            // 功能项（可自行增删/修改）
            { key: "overview", title: "Molecular Landscape", desc: "Integrated molecular landscape analysis", thumb: require("../../assets/analysissample/overview/thumb_gene_SNV-mutation_maf-1130.jpg") },
            { key: "clustering", title: "Core Gene Analysis", desc: "Core gene expression & regulation", thumb: require("../../assets/analysissample/overview/thumb_consensus_page002.jpg") },
            { key: "expression", title: "Expression Detail", desc: "Single gene expression profiling", thumb: require("../../assets/analysissample/overview/thumb_ABL1.jpg") }
          ]
        }
      ],

      activeModule: 3,
      // 存储每个模块当前的 slide index，便于切换模块时保留进度
      slideIndexByModule: {}
    };
  },

  computed: {
    total() {
      return this.modules.length;
    },
    leftIndex() {
      return (this.activeModule - 1 + this.total) % this.total;
    },
    rightIndex() {
      return (this.activeModule + 1) % this.total;
    },
    displayModules() {
      // 按 [left, active, right] 返回模块对象数组
      return [this.modules[this.leftIndex], this.modules[this.activeModule], this.modules[this.rightIndex]];
    }
  },

  created() {
    // 初始化每个模块的 slide 索引为 0
    this.modules.forEach(m => {
      this.$set(this.slideIndexByModule, m.key, 0);
    });
    this.startAuto();
  },

  beforeDestroy() {
    this.stopAuto();
  },

  methods: {
    // 获取当前模块的 active slide index
    getActiveSlide() {
      const key = this.modules[this.activeModule].key;
      return this.slideIndexByModule[key] || 0;
    },
    setSlide(i) {
      const key = this.modules[this.activeModule].key;
      this.$set(this.slideIndexByModule, key, i);
    },
    prevSlide() {
      const key = this.modules[this.activeModule].key;
      const items = this.modules[this.activeModule].features;
      const cur = this.slideIndexByModule[key] || 0;
      const next = (cur - 1 + items.length) % items.length;
      this.$set(this.slideIndexByModule, key, next);
      this.restartAuto();
    },
    nextSlide() {
      const key = this.modules[this.activeModule].key;
      const items = this.modules[this.activeModule].features;
      const cur = this.slideIndexByModule[key] || 0;
      const next = (cur + 1) % items.length;
      this.$set(this.slideIndexByModule, key, next);
      this.restartAuto();
    },

    // 模块切换（prev / next / goTo）
    prevModule() {
      this.activeModule = this.leftIndex;
    },
    nextModule() {
      this.activeModule = this.rightIndex;
    },
    goTo(i) {
      if (i >= 0 && i < this.total) this.activeModule = i;
    },

    isActiveModule(m) {
      return m.key === this.modules[this.activeModule].key;
    },

    handleModuleClick(m) {
      const idx = this.modules.findIndex(x => x.key === m.key);
      if (idx >= 0) this.activeModule = idx;
      // TODO: 后续可改为路由跳转： this.$router.push(...)
      console.log("模块点击（后续接入）:", m.key);
    },

    onFunctionClick(item) {
      // TODO: 后续加入跳转逻辑
      console.log("功能点击（后续接入）:", item.key);
    },

    /***** 自动播放控制 *****/
    startAuto() {
      this.stopAuto();
      // 每 4 秒轮换当前活动模块的 slide
      this._autoTimer = setInterval(() => {
        // 仅当当前活动模块有两个及以上功能才轮播
        const items = this.modules[this.activeModule].features || [];
        if (items.length > 1) this.nextSlide();
      }, 4000);
    },
    stopAuto() {
      if (this._autoTimer) {
        clearInterval(this._autoTimer);
        this._autoTimer = null;
      }
    },
    restartAuto() {
      this.stopAuto();
      this.startAuto();
    },
    pauseAuto() {
      this.stopAuto();
    },
    // Landing / AnalysisIndex 中的 method
    startAnalysis(moduleOrKey, focus = null) {
      // moduleOrKey 既可以是模块对象（m），也可以是模块 key 字符串（m.key）
      let moduleObj = null;

      if (!moduleOrKey) return;

      if (typeof moduleOrKey === 'string') {
        // 找到对应 modules 中的模块对象
        moduleObj = this.modules.find(x => x.key === moduleOrKey);
      } else if (typeof moduleOrKey === 'object' && moduleOrKey.key) {
        moduleObj = moduleOrKey;
      }

      // 容错处理：若未找到模块对象，兜底为第一个模块
      if (!moduleObj) {
        moduleObj = this.modules && this.modules.length ? this.modules[0] : null;
        if (!moduleObj) return;
      }

      // 路由 name 映射（按你项目需要调整）
      const map = {
        'pan-cancer': 'basic',
        'immune': 'immune',
        'drug': 'drug'
      };
      const targetName = map[moduleObj.key] || moduleObj.key || 'basic';

      // focus 优先使用传参，其次使用模块默认（若模块定义 defaultFocus），最后取第一个 feature
      const defaultFocus = (moduleObj.defaultFocus || (moduleObj.features && moduleObj.features[0] && moduleObj.features[0].key)) || null;
      const focusVal = focus || defaultFocus;

      // 跳转（带上 module key + focus + 来源标记）
      this.$router.push({
        name: targetName,
        query: {
          module: moduleObj.key,
          focus: focusVal,
          from: 'landing'
        }
      }).catch(() => {});
    }

  }
};
</script>

<style scoped>
/* ---------- 布局 ---------- */
.analysisIndex {
  width: 1400px;
  margin: 0 auto;
  background: white;
  overflow: auto;
  /* 防止子元素 margin 折叠 */
  height: 800px;
}

.landing-root {
  max-width: 1200px;
  margin: 20px auto;
  padding: 18px;
  box-sizing: border-box;
  color: #12324a;
}

.header {
  text-align: center;
  margin-bottom: 18px;
}

.header h1 {
  margin: 0;
  color: #0e4b78;
  font-size: 26px;
}

.header .sub {
  margin-top: 6px;
  color: #476c88;
}

/* ---------- 主舞台 ---------- */
.main-stage {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 14px;
  position: relative;
}

.stage-nav {
  background: transparent;
  border: none;
  font-size: 36px;
  color: #7aa3d6;
  cursor: pointer;
  padding: 8px;
}

.stage-nav:hover {
  color: #3b6bb0;
  transform: scale(1.05);
}

/* three-card track */
.stage-track {
  width: 860px;
  height: 460px;
  position: relative;
  display: flex;
  align-items: center;
  justify-content: center;
}

/* ---------- 主卡片 ---------- */
.main-card {
  position: absolute;
  width: 480px;
  height: 420px;
  border-radius: 14px;
  background: linear-gradient(180deg, #ffffff, #f6fbff);
  transition: all 0.45s cubic-bezier(.2, .9, .2, 1);
  display: flex;
  align-items: flex-start;
  justify-content: center;
  padding: 16px;
  box-sizing: border-box;
  cursor: pointer;
  overflow: visible;
}

/* active card */
.main-card.active {
  z-index: 40;
  transform: translateX(0) scale(1);
  box-shadow: 0 22px 48px rgba(14, 75, 120, 0.18);
  border: 1px solid rgba(47, 120, 193, 0.08);
}

.main-card.active::before {
  content: "";
  position: absolute;
  inset: -12px;
  border-radius: 18px;
  z-index: 10;
  pointer-events: none;
  background: radial-gradient(ellipse at center, rgba(47, 120, 193, 0.08), rgba(47, 120, 193, 0.01) 40%, rgba(255, 255, 255, 0));
  filter: blur(10px);
}

/* left / right cards */
.main-card.left {
  transform: translateX(-340px) scale(0.84);
  z-index: 20;
  opacity: 0.95;
}

.main-card.right {
  transform: translateX(340px) scale(0.84);
  z-index: 20;
  opacity: 0.95;
}

/* card inner */
.card-inner {
  width: 100%;
  height: 100%;
  display: flex;
  flex-direction: column;
}

.card-header {
  display: flex;
  flex-direction: column;
  align-items: flex-start;
  gap: 10px;
}

.card-thumb {
  width: 100%;
  height: 160px;
  border-radius: 10px;
  overflow: hidden;
  background: #eaf4ff;
  display: flex;
  align-items: center;
  justify-content: center;
}

.card-thumb img {
  width: 100%;
  height: 100%;
  object-fit: cover;
  display: block;
}

.card-title {
  font-size: 20px;
  font-weight: 700;
  color: #114a78;
  margin-top: 8px;
}

.card-desc {
  color: #496f8f;
  font-size: 13px;
}

/* card body */
.card-body {
  margin-top: 12px;
  flex: 1;
  display: flex;
  align-items: flex-start;
}

/* preview items for side cards */
.preview-features {
  display: flex;
  gap: 12px;
  align-items: center;
}

.preview-item {
  width: 120px;
  height: 80px;
  border-radius: 8px;
  background: #f6fbff;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  padding: 6px;
  box-shadow: 0 6px 16px rgba(60, 108, 170, 0.06);
  overflow: hidden;
  text-align: center;
}

.preview-item img {
  width: 100%;
  height: 54px;
  object-fit: cover;
  border-radius: 6px;
  margin-bottom: 6px;
}

.p-title {
  font-size: 12px;
  color: #2e5b8a;
}

/* ---------- carousel styles ---------- */
.func-carousel {
  display: flex;
  align-items: center;
  width: 100%;
}

.fc-btn {
  background: transparent;
  border: none;
  font-size: 22px;
  color: #6b9fd1;
  cursor: pointer;
  padding: 4px;
}

.fc-window {
  flex: 1;
  overflow: hidden;
  display: flex;
  align-items: center;
  justify-content: center;
}

.fc-card {
  display: none;
  align-items: flex-start;
  gap: 12px;
  width: 100%;
}

.fc-card.show {
  display: flex;
}

.fc-img {
  min-width: 200px;
  height: 180px;
  border-radius: 8px;
  overflow: hidden;
  cursor: pointer;
  background: #ffffff;
  display: flex;
  align-items: center;
  justify-content: center;
}

.fc-img img {
  max-width: 100%;
  max-height: 100%;
  object-fit: cover;
  display: block;
}

.fc-meta {
  padding-left: 1px;
  min-width: 180px;
}

.fc-title {
  font-weight: 700;
  color: #174a78;
  margin-bottom: 6px;
}

.fc-desc {
  color: #5c7f98;
  font-size: 13px;
}

.fc-dots {
  display: flex;
  gap: 6px;
  margin-left: 42px;
  padding: 20px;
  align-items: center;
}

.fc-dots .dot {
  width: 8px;
  height: 8px;
  border-radius: 50%;
  background: #e1eefc;
}

.fc-dots .active {
  background: #2f78c1;
}

/* indicators */
.indicator {
  display: flex;
  justify-content: center;
  margin-top: 12px;
  gap: 10px;
}

.dot {
  width: 10px;
  height: 10px;
  border-radius: 50%;
  background: #d3e6fb;
  cursor: pointer;
  display: inline-block;
}

.dot.active {
  background: #2f78c1;
}

.footer-note {
  text-align: center;
  color: #6b8aa8;
  margin-top: 18px;
  font-size: 13px;
}

.start-analysis-inline {
  margin-top: 10px;
}

.start-analysis-inline button,
.preview-start button {
  background: linear-gradient(90deg, #3b82f6, #2563eb);
  color: white;
  border: none;
  padding: 6px 12px;
  border-radius: 6px;
  font-weight: 600;
  cursor: pointer;
  transition: transform .12s ease, box-shadow .12s;
}

.start-analysis-inline button:hover,
.preview-start button:hover {
  transform: translateY(-2px);
  box-shadow: 0 8px 18px rgba(37, 99, 235, 0.18);
}

/* preview 的小按钮定位 */
.preview-item {
  position: relative;
}

.preview-start {
  position: absolute;
  right: 8px;
  bottom: 8px;
}


/* responsive */
@media (max-width: 1000px) {
  .stage-track {
    width: 92vw;
    height: auto;
  }

  .main-card {
    width: 86vw;
    height: auto;
    position: relative;
    transform: none !important;
    margin: 8px 0;
  }

  .main-card.left,
  .main-card.right {
    transform: none !important;
    z-index: 10;
  }

  .card-thumb {
    height: 140px;
  }

  .fc-img {
    width: 100%;
    height: 160px;
  }
}
</style>
