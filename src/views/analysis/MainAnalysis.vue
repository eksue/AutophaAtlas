<template>
  <div class="analysis-wrap">
    <aside class="sidebar" role="navigation" aria-label="分析模块侧栏">
      <div class="sidebar-header">
        <div class="brand">
          <div class="title">Molecular Studio</div>
        </div>
      </div>

      <nav class="accordion" role="list">
        <div v-for="(sec, sidx) in sections" :key="sec.key" class="section">
          <button
            class="section-head"
            @click="toggleSection(sec.key)"
            :aria-expanded="isOpen(sec.key)"
            :aria-controls="'sec-' + sec.key"
          >
            <div class="head-left">
              <span class="sec-icon">{{ sec.icon }}</span>
              <span class="sec-title">{{ sec.title }}</span>
            </div>
            <div class="head-right">
              <span class="sec-count" v-if="sec.children && sec.children.length">{{ sec.children.length }}</span>
              <span class="caret" :class="{ open: isOpen(sec.key) }">▾</span>
            </div>
          </button>

          <div :id="'sec-' + sec.key" class="child-list" v-show="isOpen(sec.key)" role="list">
            <router-link
              v-for="child in sec.children"
              :key="child.key"
              :to="child.to"
              class="child-item"
              :class="{ active: isActiveChild(child) }"
              exact
            >
              <span class="child-dot" aria-hidden="true">•</span>
              <span class="child-label">{{ child.label }}</span>
            </router-link>
          </div>
        </div>
      </nav>

      <div class="sidebar-foot">
        <small>Click on the sub-item to access the corresponding analysis page.
        </small>
      </div>
    </aside>

    <main class="main-content">
      <div class="content-inner">
        <!-- basic 路由：渲染 dzx 子组件（按 ?focus） -->
        <component v-if="isBasicRoute" :is="basicComponent" />

        <!-- immune 路由：渲染 immune 子组件（按 ?focus） -->
        <component v-else-if="isImmuneRoute" :is="immuneComponent" />

        <component v-else-if="isDrugRoute" :is="drugComponent" />


        <!-- 其它：保持 router-view（例如 drug） -->
        <router-view v-else />
      </div>
    </main>
  </div>
</template>

<script>
// dzx (basic) 子组件
import Cnv from '@/views/analysis/dzx/Cnv.vue'
import DiffR from '@/views/analysis/dzx/DiffR.vue'
import GSEA from '@/views/analysis/dzx/GSEA.vue'
import Methy from '@/views/analysis/dzx/Methy.vue'
import Mut from '@/views/analysis/dzx/Mut.vue'
import Surv from '@/views/analysis/dzx/Surv.vue'

// immume (immune) 子组件 — 路径按你项目目录（截图显示 immume 文件夹）
import Checkpoint from '@/views/analysis/immume/checkpoint.vue'
import Chemokine from '@/views/analysis/immume/chemokine.vue'
// import Immucell from '@/views/analysis/immume/immucell.vue'
import Immuinhibitor from '@/views/analysis/immume/immuinhibitor.vue'
// import Immunescore from '@/views/analysis/immume/immunescore.vue'
import Immustimulator from '@/views/analysis/immume/immustimulator.vue'
import Receptor from '@/views/analysis/immume/receptor.vue'
import ImmuneLandscape from '@/views/analysis/immume/ImmuneLandscape.vue'
import ImmumeHome from '@/views/analysis/immume/immume.vue' // 若有总览页

import DrugIndex  from '@/views/analysis/drug/drug.vue'
import CrossCellCO from "@/views/analysis/drug/CrossCelllineDrugSensitivity.vue";


export default {
  name: "MainAnalysis",

  components: {
    // basic
    Cnv, DiffR, GSEA, Methy, Mut, Surv,
    // immune
    Checkpoint, Chemokine, Immuinhibitor, Immustimulator, Receptor, ImmuneLandscape, ImmumeHome,
    //drug
    DrugIndex, CrossCellCO
  },

  data() {
    return {
      sections: [
        {
          key: "pan-cancer",
          title: "basic analysis",
          icon: "🧫",
          children: [
            { key: "cnv",    label: "Cnv",    to: { name: "basic", query: { focus: "cnv" } } },
            { key: "diffr",  label: "DiffR",  to: { name: "basic", query: { focus: "diffr" } } },
            { key: "gsea",   label: "GSEA",   to: { name: "basic", query: { focus: "gsea" } } },
            { key: "methy",  label: "Methy",  to: { name: "basic", query: { focus: "methy" } } },
            { key: "mut",    label: "Mut",    to: { name: "basic", query: { focus: "mut" } } },
            { key: "surv",   label: "Surv",   to: { name: "basic", query: { focus: "surv" } } }
          ]
        },
        {
          key: "immune",
          title: "immune analysis",
          icon: "🛡️",
          children: [
            { key: "checkpoint",   label: "Checkpoint",    to: { name: "immune", query: { focus: "checkpoint" } } },
            { key: "chemokine",    label: "Chemokine",     to: { name: "immune", query: { focus: "chemokine" } } },
            // { key: "immucell",     label: "Immucell",      to: { name: "immune", query: { focus: "immucell" } } },
            { key: "immuinhibitor",label: "Immu Inhibitor",to: { name: "immune", query: { focus: "immuinhibitor" } } },
            // { key: "immunescore",  label: "Immune Score",  to: { name: "immune", query: { focus: "immunescore" } } },
            { key: "immustimulator",label: "Immune Stim",  to: { name: "immune", query: { focus: "immustimulator" } } },
            { key: "receptor",     label: "Receptor",      to: { name: "immune", query: { focus: "receptor" } } },
            { key: "immune-landscape", label: "Pan-cancer Immnue Landscape", to: { name: "immune", query: { focus: "immune-landscape" } } }
          ]
        },
        {
          key: "drug",
          title: "drug analysis",
          icon: "💊",
          children: [
            { key: "drug", label: "Drug Analysis", to: { name: "drug" ,  query: { focus: "drug" }  } },
            { key: "CrossCell",     label: "CrossCell Analysis",      to: { name: "drug", query: { focus: "CrossCell" } } }
          ]
        }
      ],
      openMap: {}
    };
  },

  computed: {
    // 当前是否为 basic 路由（请确认路由 name 为 'basic'）
    isBasicRoute() {
      return this.$route && this.$route.name === 'basic';
    },

    // 当前 basic focus（来自 ?focus=...）
    basicFocus() {
      return (this.$route && this.$route.query && this.$route.query.focus) || 'gsea';
    },

    // 返回 basic 对应的组件名字（用于 <component :is="...">）
    basicComponent() {
      switch ((this.basicFocus || '').toLowerCase()) {
        case 'cnv': return 'Cnv';
        case 'diffr': return 'DiffR';
        case 'gsea': return 'GSEA';
        case 'methy': return 'Methy';
        case 'mut': return 'Mut';
        case 'surv': return 'Surv';
        default: return 'GSEA';
      }
    },

    // 当前是否为 immune 路由（请确认路由 name 为 'immune'）
    isImmuneRoute() {
      return this.$route && this.$route.name === 'immune';
    },

    // 当前 immune focus（来自 ?focus=...）
    immuneFocus() {
      return (this.$route && this.$route.query && this.$route.query.focus) || 'checkpoint';
    },

    // 返回 immune 对应的组件名字
    immuneComponent() {
      switch ((this.immuneFocus || '').toLowerCase()) {
        case 'checkpoint': return 'Checkpoint';
        case 'chemokine': return 'Chemokine';
        // case 'immucell': return 'Immucell';
        case 'immuinhibitor': return 'Immuinhibitor';
        // case 'immunescore': return 'Immunescore';
        case 'immustimulator': return 'Immustimulator';
        case 'receptor': return 'Receptor';
        case 'immune-landscape': return 'ImmuneLandscape';
        default: return 'ImmumeHome'; // 如果没有匹配则显示 immune 总览（若无可改为 Checkpoint）
      }
    },

    // 当前是否为 drug 路由（请确认路由 name 为 'drug' 或按你项目改名）
    isDrugRoute() {
      return this.$route && this.$route.name === 'drug';
    },

// 当前 drug focus（来自 ?focus=...），默认 'index'
    drugFocus() {
      return (this.$route && this.$route.query && this.$route.query.focus) || 'index';
    },

// 返回 drug 对应的组件名字（与 components 注册的名字一致）
    drugComponent() {
      switch ((this.drugFocus || '').toLowerCase()) {
        case 'drug': return 'DrugIndex';   // 你的 drug/overview 组件
        // 未来扩展示例：
        case 'CrossCell': return 'CrossCellCO';
        // case 'target': return 'Target';
        default: return 'CrossCellCO';
      }
    },


  },

  created() {
    const saved = this._readStorage('analysis_sections_open');
    if (saved) {
      try { this.openMap = JSON.parse(saved); } catch (e) { this._initOpenAll(); }
    } else {
      this._initOpenAll();
    }

    const found = this._findSectionForRoute(this.$route);
    if (found) this.$set(this.openMap, found.key, true);
  },

  watch: {
    $route(to) {
      const found = this._findSectionForRoute(to);
      if (found) {
        this.$set(this.openMap, found.key, true);
        this._saveStorage();
      }
    }
  },

  methods: {
    _initOpenAll() {
      this.sections.forEach(s => { this.$set(this.openMap, s.key, true); });
      this._saveStorage();
    },
    _saveStorage() {
      try { localStorage.setItem('analysis_sections_open', JSON.stringify(this.openMap)); } catch (e) {}
    },
    _readStorage(k) {
      try { return localStorage.getItem(k); } catch (e) { return null; }
    },

    toggleSection(key) {
      const cur = !!this.openMap[key];
      this.$set(this.openMap, key, !cur);
      this._saveStorage();
    },
    isOpen(key) {
      return !!this.openMap[key];
    },

    isActiveChild(child) {
      const rn = this.$route.name;
      const rq = this.$route.query || {};
      if (child.to && child.to.name) {
        if (child.to.name !== rn) return false;
        if (child.to.query && child.to.query.focus) {
          return child.to.query.focus === rq.focus;
        }
        return true;
      }
      return this.$route.path === (child.to && child.to.path);
    },

    _findSectionForRoute(route) {
      const name = route.name;
      const focus = route.query && route.query.focus;
      for (const s of this.sections) {
        for (const c of s.children) {
          if (c.to && c.to.name === name) {
            if (c.to.query && c.to.query.focus) {
              if (c.to.query.focus === focus) return s;
            } else {
              return s;
            }
          }
          if (name === 'basic' && c.to && c.to.name === 'basic' && c.to.query && c.to.query.focus === focus) {
            return s;
          }
          if (name === 'immune' && c.to && c.to.name === 'immune' && c.to.query && c.to.query.focus === focus) {
            return s;
          }
        }
      }
      return null;
    }
  }
};
</script>

<style scoped>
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
}

/* 侧栏：固定宽度，不会被压缩 */
.sidebar {
  width: 300px;
  flex: 0 0 300px;
  min-width: 300px;
  background: linear-gradient(180deg,#f7f9fc,#f3f6fb);
  border-radius: 12px;
  padding: 14px;
  box-sizing: border-box;
  box-shadow: 0 12px 30px rgba(17,68,120,0.05);
  border: 1px solid rgba(20,70,120,0.04);
}

/* header */
.sidebar-header { display:flex; align-items:center; gap:12px; padding-bottom:8px; border-bottom:1px solid rgba(20,70,120,0.03); margin-bottom:12px; }
.logo { font-size:20px; display:inline-flex; align-items:center; justify-content:center; width:40px; height:40px; border-radius:8px; background: linear-gradient(180deg,#e9f3ff,#e3f0ff); box-shadow: 0 6px 16px rgba(47,120,193,0.07); }
.title { font-weight:800; color:#114a78; font-size:16px; }

/* accordion section */
.section { margin-bottom: 10px; }
.section-head {
  width:100%;
  display:flex;
  justify-content:space-between;
  align-items:center;
  background: transparent;
  border: none;
  padding: 10px 8px;
  border-radius: 8px;
  cursor: pointer;
  transition: background .18s, transform .12s;
  outline: none;
}
.section-head:hover { background: rgba(47,120,193,0.03); transform: translateX(4px); }
.head-left { display:flex; align-items:center; gap:10px; }
.sec-icon { font-size:18px; width:28px; text-align:center; color:#2f78c1; }
.sec-title { font-weight:700; color:#153047; font-size:18px; }
.head-right { display:flex; align-items:center; gap:8px; color:#4b6f8f; font-size:13px; }
.caret { transform: rotate(0deg); transition: transform .22s; }
.caret.open { transform: rotate(180deg); }

/* children list (collapse content) */
.child-list {
  padding: 8px 6px 10px 8px;
  margin-top:6px;
  background: linear-gradient(180deg,#ffffff,#fbfdff);
  border-radius: 8px;
  box-shadow: inset 0 1px 0 rgba(12,42,78,0.02);
  transition: max-height .28s ease;
}
.child-item {
  display:flex;
  align-items:center;
  gap:10px;
  padding: 8px 10px;
  border-radius: 6px;
  color: #274a6b;
  text-decoration: none;
  transition: background .12s ease, transform .12s;
  margin-bottom:6px;
}
.child-item:hover { background: rgba(79,141,210,0.04); transform: translateX(6px); }
.child-dot { color:#2f78c1; font-weight:700; margin-right:6px; flex:0 0 14px; text-align:center; }
.child-label {
  flex: 1;
  min-width: 0;
  font-weight: 600;
  text-align: left;
}

/* active child */
.child-item.active {
  background: linear-gradient(90deg, rgba(47,120,193,0.08), rgba(79,141,210,0.03));
  box-shadow: inset 0 0 0 1px rgba(47,120,193,0.03);
  color: #153047;
}

/* footer */
.sidebar-foot { margin-top: auto; padding-top: 10px; color:#4b6f8f; font-size:12px; }

/* main content area */
.main-content {
  flex: 1;
  min-height: 600px;
  min-width: 0;
  position: relative;
}
.content-inner {
  background: transparent;
  top:0
}
</style>
