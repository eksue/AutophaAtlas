<template>
  <div id="networkIndex">
    <!-- 顶部横向书签选项 -->
    <div class="tabs">
      <div
        v-for="tab in tabs"
        :key="tab.name"
        :class="{ 'active': activeTab === tab.name }"
        @click="activeTab = tab.name"
      >
        {{ tab.label }}
      </div>
    </div>

    <!-- 子组件内容区域 -->
    <!-- 使用 keep-alive 缓存动态组件，避免重复创建和销毁 -->
      <component :is="currentComponent" class="tab-content"></component>
  </div>
</template>

<script>
import TFGene from "./TF-gene.vue";
import NcRNAGene from "./ncRNA-gene.vue";
import SL from "./SL.vue";
import AutoTFMounted from "./autoTFMounted.vue";
import NcGeneMounted from "./ncGeneMounted.vue";
import SynthLethalModule from "./SynthLethalModule.vue";
import PPINetwork from "./PPINetwork.vue";

export default {
  name: "networkIndex",
  components: {
    NcGeneMounted,
    AutoTFMounted,
    SynthLethalModule,
    TFGene,
    NcRNAGene,
    SL,
    PPINetwork

  },
  data() {
    return {
      // 当前选中的书签名称
      activeTab: "AutoTFMounted",
      // 书签配置数组：包含名称（用于匹配组件）和标签（显示在页面上）
      tabs: [
        { name: "AutoTFMounted", label: "TF-Autophagy Gene Network", component: "AutoTFMounted" },
        { name: "NcGeneMounted", label: "ncRNA-Autophagy Gene Network", component: "NcGeneMounted" },
        { name: "SynthLethalModule", label: "SL-Autophagy Gene Network", component: "SynthLethalModule" },
        { name: "PPINetwork", label: "Protein-Protein Interaction (PPI) Network", component: "PPINetwork"}

        // { name: "sl", label: "SL", component: "SL" }
      ]
    };
  },
  computed: {
    // 计算属性，根据当前激活的标签返回对应的组件名称
    currentComponent() {
      const activeTabConfig = this.tabs.find(tab => tab.name === this.activeTab);
      return activeTabConfig ? activeTabConfig.component : null;
    }
  }
};
</script>

<style scoped>
#networkIndex {
  width: 1400px;
  margin: 0 auto;
  padding-top: 10px;
  background: white;
}

/* ===== 顶部 Tabs 容器 ===== */
.tabs {
  display: flex;
  flex-direction: row;
  align-items: center;
  gap: 10px;
  padding: 12px 16px;
  background: #f6f9ff;
  border-radius: 14px;
  box-shadow: 0 2px 10px rgba(0,0,0,0.05);
  border: 1px solid #e0e7ff;
}

/* ===== 默认 Tab 样式 ===== */
.tabs > div {
  cursor: pointer;
  padding: 10px 18px;
  font-size: 15px;
  color: #374151;
  background: #ffffff;
  border: 1px solid #dbeafe;
  border-radius: 10px;
  transition: all 0.22s ease;
  box-shadow: 0 1px 2px rgba(0,0,0,0.06);
}

/* ===== 悬停效果 ===== */
.tabs > div:hover {
  background: #eff6ff;
  border-color: #2563eb;
  color: #1e3a8a;
  box-shadow: 0 2px 6px rgba(37,99,235,0.25);
}

/* ===== 激活状态 ===== */
.tabs > div.active {
  color: #fff;
  font-weight: 600;
  background: linear-gradient(135deg, #233875, #1e3a8a, #243d7e);
  border-color: #1e3a8a;
  box-shadow: 0 2px 10px rgba(30,58,138,0.35);
  transform: translateY(-2px);
}

/* ===== 内容区卡片 ===== */
.tab-content {
  margin-top: 20px;
  background: #ffffff;
  border-radius: 16px;
  padding: 20px;
  box-shadow: 0 4px 16px rgba(0,0,0,0.07);
  border: 1px solid #e5e7eb;
}
</style>
