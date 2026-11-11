<template>
  <div class="analysis-wrap">
    <!-- 侧边栏（含锚点导航） -->
    <aside class="sidebar" role="navigation" aria-label="分子景观模块侧栏">
      <div class="sidebar-header">
        <div class="brand">
          <div class="title">Molecular Landscape</div>
        </div>
      </div>

      <nav class="accordion" role="list">
        <!-- 01 核心基因概述（MolecularOverview） -->
        <div class="section">
          <button
            class="section-head"
            @click="toggleSection('overview')"
            :aria-expanded="openSections.includes('overview')"
            :aria-controls="'sec-overview'"
          >
            <div class="head-left">
              <span class="sec-icon">📊</span>
              <span class="sec-title">Core Gene Overview</span>
            </div>
            <div class="head-right">
              <span class="sec-count">7</span>
              <span class="caret" :class="{ open: openSections.includes('overview') }">▾</span>
            </div>
          </button>

          <div id="sec-overview" class="child-list" v-show="openSections.includes('overview')" role="list">
            <button
              class="child-item"
              @click="scrollToAnchor('methylation-fc')"
              :class="{ active: activeAnchor === 'methylation-fc' }"
            >
              <span class="child-dot" aria-hidden="true">•</span>
              <span class="child-label">Methylation FC</span>
            </button>
            <button
              class="child-item"
              @click="scrollToAnchor('snv-mutation')"
              :class="{ active: activeAnchor === 'snv-mutation' }"
            >
              <span class="child-dot" aria-hidden="true">•</span>
              <span class="child-label">SNV Mutation</span>
            </button>
            <button
              class="child-item"
              @click="scrollToAnchor('pancancer-heatmap')"
              :class="{ active: activeAnchor === 'pancancer-heatmap' }"
            >
              <span class="child-dot" aria-hidden="true">•</span>
              <span class="child-label">Pan-Cancer Heatmap</span>
            </button>
            <button
              class="child-item"
              @click="scrollToAnchor('cnv-frequency')"
              :class="{ active: activeAnchor === 'cnv-frequency' }"
            >
              <span class="child-dot" aria-hidden="true">•</span>
              <span class="child-label">CNV Amp/Del Frequency</span>
            </button>
            <button
              class="child-item"
              @click="scrollToAnchor('special-gene-mutation')"
              :class="{ active: activeAnchor === 'special-gene-mutation' }"
            >
              <span class="child-dot" aria-hidden="true">•</span>
              <span class="child-label">Special Gene Mutation</span>
            </button>
            <button
              class="child-item"
              @click="scrollToAnchor('hcc-paired-expression-pathways')"
              :class="{ active: activeAnchor === 'hcc-paired-expression-pathways' }"
            >
              <span class="child-dot" aria-hidden="true">•</span>
              <span class="child-label">HCC Expression &amp; Pathways</span>
            </button>
          </div>
        </div>

        <!-- 02 核心基因聚类（CoreGeneClustering） -->
        <div class="section">
          <button
            class="section-head"
            @click="toggleSection('clustering')"
            :aria-expanded="openSections.includes('clustering')"
            :aria-controls="'sec-clustering'"
          >
            <div class="head-left">
              <span class="sec-icon">🧬</span>
              <span class="sec-title">Gene Clustering</span>
            </div>
            <div class="head-right">
              <span class="sec-count">3</span>
              <span class="caret" :class="{ open: openSections.includes('clustering') }">▾</span>
            </div>
          </button>

          <div id="sec-clustering" class="child-list" v-show="openSections.includes('clustering')" role="list">
            <button
              class="child-item"
              @click="scrollToAnchor('clustering-analysis')"
              :class="{ active: activeAnchor === 'clustering-analysis' }"
            >
              <span class="child-dot" aria-hidden="true">•</span>
              <span class="child-label">Clustering Analysis</span>
            </button>
            <button
              class="child-item"
              @click="scrollToAnchor('icl-analysis')"
              :class="{ active: activeAnchor === 'icl-analysis' }"
            >
              <span class="child-dot" aria-hidden="true">•</span>
              <span class="child-label">ICL Analysis</span>
            </button>
            <button
              class="child-item"
              @click="scrollToAnchor('survival-analysis')"
              :class="{ active: activeAnchor === 'survival-analysis' }"
            >
              <span class="child-dot" aria-hidden="true">•</span>
              <span class="child-label">Survival Analysis</span>
            </button>
          </div>
        </div>

        <!-- 03 核心基因表达（GeneExpression） -->
        <div class="section">
          <button
            class="section-head"
            @click="toggleSection('expression')"
            :aria-expanded="openSections.includes('expression')"
            :aria-controls="'sec-expression'"
          >
            <div class="head-left">
              <span class="sec-icon">📈</span>
              <span class="sec-title">Gene Expression</span>
            </div>
            <div class="head-right">
              <span class="sec-count">1</span>
              <span class="caret" :class="{ open: openSections.includes('expression') }">▾</span>
            </div>
          </button>

          <div id="sec-expression" class="child-list" v-show="openSections.includes('expression')" role="list">
            <button
              class="child-item"
              @click="scrollToAnchor('gene-expression-container')"
              :class="{ active: activeAnchor === 'gene-expression-container' }"
            >
              <span class="child-dot" aria-hidden="true">•</span>
              <span class="child-label">Gene Expression Analysis</span>
            </button>
          </div>
        </div>
      </nav>

      <div class="sidebar-foot">
        <small>Click on the sub-item to access the corresponding analysis page.
        </small>
      </div>
    </aside>

    <!-- 主内容区（子组件容器） -->
    <main class="main-content">
      <div class="content-inner">
        <!-- 子组件切换容器 -->
        <div class="component-container">
          <!-- 01 核心基因概述 -->
          <MolecularOverview ref="overviewRef" v-show="activeComponent === 'overview'" />
          <!-- 02 核心基因聚类 -->
          <CoreGeneClustering ref="clusteringRef" v-show="activeComponent === 'clustering'" />
          <!-- 03 核心基因表达（新增锚点ID） -->
          <div id="gene-expression-container">
            <GeneExpression ref="expressionRef" v-show="activeComponent === 'expression'" />
          </div>
        </div>
      </div>
    </main>
  </div>
</template>

<script>
import MolecularOverview from "./MolecularOverview.vue";
import CoreGeneClustering from "./CoreGeneClustering.vue";
import GeneExpression from "./GeneExpression.vue";

export default {
  name: "Mainmolercular",
  components: { MolecularOverview, CoreGeneClustering, GeneExpression },
  data() {
    return {
      // 展开的侧边栏章节
      openSections: ["overview","clustering","expression"],
      // 当前激活的锚点
      activeAnchor: "",
      // 当前激活的子组件
      activeComponent: "overview"
    };
  },
  watch: {
    // 监听路由参数变化
    '$route.query': {
      immediate: true, // 组件初始化时立即执行
      handler(newQuery) {
        this.handleRouteChange(newQuery);
      }
    },
    // 监听激活组件变化，同步更新路由
    activeComponent(newComponent) {
      this.updateRoute(newComponent);
    }
  },
  mounted() {
    // 初始化时从路由获取参数
    this.handleRouteChange(this.route.query);
  },
  methods: {
    // 处理路由参数变化
    handleRouteChange(query) {
      // 验证module参数，确保是MolecularOverview
      if (query.module !== 'MolecularOverview') return;

      // 获取focus参数
      const focus = query.focus || 'overview';

      // 验证focus参数的合法性
      const validFocusValues = ['overview', 'clustering', 'expression'];
      if (!validFocusValues.includes(focus)) return;

      // 更新激活组件
      this.activeComponent = focus;

      // 展开对应的侧边栏章节
      if (!this.openSections.includes(focus)) {
        this.openSections.push(focus);
      }

      // 设置默认锚点（可选）
      if (!this.activeAnchor) {
        const defaultAnchors = {
          overview: 'methylation-fc',
          clustering: 'clustering-analysis',
          expression: 'gene-expression-container'
        };
        this.activeAnchor = defaultAnchors[focus];
      }
    },

    // 更新路由参数
    updateRoute(focus) {
      // 避免重复更新
      if (this.route.query.focus === focus && this.route.query.module === 'MolecularOverview') return;

      // 替换路由参数，不触发页面刷新
      this.router.replace({
        query: {
          ...this.route.query,
          module: 'MolecularOverview',
          focus: focus
        }
      }, () => {}, (e) => {
        // 捕获相同路由的错误，避免控制台报错
        if (e.name !== 'NavigationDuplicated') {
          console.error('路由更新错误:', e);
        }
      });
    },

    // 切换侧边栏章节展开/收起
    toggleSection(sectionKey) {
      if (this.openSections.includes(sectionKey)) {
        this.openSections = this.openSections.filter(key => key !== sectionKey);
      } else {
        this.openSections.push(sectionKey);
      }

      // 切换章节时也更新激活组件和路由
      this.activeComponent = sectionKey;
    },

    // 锚点跳转核心方法
    scrollToAnchor(anchorId) {
      // 1. 标记当前激活锚点
      this.activeAnchor = anchorId;

      // 2. 根据锚点ID匹配对应子组件并激活
      const anchorToComponentMap = {
        // Overview锚点
        "methylation-fc": "overview",
        "snv-mutation": "overview",
        "pancancer-heatmap": "overview",
        "cnv-frequency": "overview",
        "special-gene-mutation": "overview",
        "hcc-paired-expression-pathways": "overview",
        // Clustering锚点
        "clustering-analysis": "clustering",
        "icl-analysis": "clustering",
        "survival-analysis": "clustering",
        // Expression锚点
        "gene-expression-container": "expression"
      };

      const component = anchorToComponentMap[anchorId];
      if (component) {
        this.activeComponent = component;
      }

      // 3. 延迟执行跳转（确保子组件已渲染）
      setTimeout(() => {
        // 优先调用子组件内置的锚点方法
        if (this.activeComponent === "overview" && this.$refs.overviewRef) {
          this.$refs.overviewRef.scrollToSection(anchorId);
        } else if (this.activeComponent === "clustering" && this.$refs.clusteringRef) {
          this.$refs.clusteringRef.scrollToSection(anchorId);
        } else if (this.activeComponent === "expression" && this.$refs.expressionRef) {
          this.$refs.expressionRef.scrollToSection(anchorId)
        }
      }, 100);
    },

    // 兼容原方法（避免报错）
    isOpen(sectionKey) {
      return this.openSections.includes(sectionKey);
    },
    isActiveChild(childKey) {
      return this.activeAnchor === childKey;
    }
  }
};
</script>

<style scoped>
html, body {
  overflow: hidden;
  height: 100%;
}
/* 基本布局 - 限制宽度 1400px 并居中 */
.analysis-wrap {
  display: flex;
  gap: 20px;
  padding: 18px;
  box-sizing: border-box;
  min-height: 80vh;
  background: linear-gradient(90deg, #ffffff 0%, #fbfdff 20%, #f3f9ff 100%);
  max-width: 1400px;
  margin: 0 auto;
  height: 100vh; /* 撑满视口，替代min-height:80vh */
  overflow: hidden; /* 禁止父容器滚动，仅让main-content滚动 */
}

/* 侧栏：固定宽度，不会被压缩 */
.sidebar {
  width: 300px;
  flex: 0 0 300px;
  min-width: 300px;
  background: linear-gradient(180deg, #f7f9fc, #f3f6fb);
  border-radius: 12px;
  padding: 14px;
  box-sizing: border-box;
  box-shadow: 0 12px 30px rgba(17, 68, 120, 0.05);
  border: 1px solid rgba(20, 70, 120, 0.04);
}

/* header */
.sidebar-header {
  display: flex;
  align-items: center;
  gap: 12px;
  padding-bottom: 8px;
  border-bottom: 1px solid rgba(20, 70, 120, 0.03);
  margin-bottom: 12px;
}

.logo {
  font-size: 20px;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 40px;
  height: 40px;
  border-radius: 8px;
  background: linear-gradient(180deg, #e9f3ff, #e3f0ff);
  box-shadow: 0 6px 16px rgba(47, 120, 193, 0.07);
}

.title {
  font-weight: 800;
  color: #114a78;
  font-size: 16px;
}

/* accordion section */
.section {
  margin-bottom: 10px;
}

.section-head {
  width: 100%;
  display: flex;
  justify-content: space-between;
  align-items: center;
  background: transparent;
  border: none;
  padding: 10px 8px;
  border-radius: 8px;
  cursor: pointer;
  transition: background .18s, transform .12s;
  outline: none;
}

.section-head:hover {
  background: rgba(47, 120, 193, 0.03);
  transform: translateX(4px);
}

.head-left {
  display: flex;
  align-items: center;
  gap: 10px;
}

.sec-icon {
  font-size: 18px;
  width: 28px;
  text-align: center;
  color: #2f78c1;
}

.sec-title {
  font-weight: 700;
  color: #153047;
  font-size: 18px;
}

.head-right {
  display: flex;
  align-items: center;
  gap: 8px;
  color: #4b6f8f;
  font-size: 13px;
}

.caret {
  transform: rotate(0deg);
  transition: transform .22s;
}

.caret.open {
  transform: rotate(180deg);
}

/* children list (collapse content) */
.child-list {
  padding: 8px 6px 10px 8px;
  margin-top: 6px;
  background: linear-gradient(180deg, #ffffff, #fbfdff);
  border-radius: 8px;
  box-shadow: inset 0 1px 0 rgba(12, 42, 78, 0.02);
  transition: max-height .28s ease;
}

/* 替换router-link为button，保持样式一致 */
.child-item {
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 8px 10px;
  border-radius: 6px;
  color: #274a6b;
  text-decoration: none;
  transition: background .12s ease, transform .12s;
  margin-bottom: 6px;
  background: transparent;
  border: none;
  width: 100%;
  text-align: left;
  font-size: inherit;
  cursor: pointer;
}

.child-item:hover {
  background: rgba(79, 141, 210, 0.04);
  transform: translateX(6px);
}

.child-dot {
  color: #2f78c1;
  font-weight: 700;
  margin-right: 6px;
  flex: 0 0 14px;
  text-align: center;
}

.child-label {
  font-weight: 600;
}

/* active child */
.child-item.active {
  background: linear-gradient(90deg, rgba(47, 120, 193, 0.08), rgba(79, 141, 210, 0.03));
  box-shadow: inset 0 0 0 1px rgba(47, 120, 193, 0.03);
  color: #153047;
}

/* footer */
.sidebar-foot {
  margin-top: auto;
  padding-top: 10px;
  color: #4b6f8f;
  font-size: 12px;
}

/* main content area */
.main-content {
  flex: 1;
  min-height: 600px;
  min-width: 0;
  position: relative;
  overflow: auto;
  padding: 0;
  height: 100%; /* 撑满父容器，替代calc(100vh - 36px) */
}

.content-inner {
  background: transparent;
  position: relative;
  width: 100%;
  height: 100%;
}

/* 子组件容器 */
.component-container {
  width: 100%;
  height: 100%;
}
</style>
