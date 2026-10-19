<template>
  <div class="analysis">
    <div class="analysis-body">
      <!-- 自定义标签页 -->
      <div class="custom-tabs">
        <div v-for="(tab, index) in tabs" :key="index" @click="changeTab(index)" :class="{ 'active-tab': activeTabIndex === index }">
          <span>{{ tab.label }}</span>
          <span class="tab-separator" v-if="index !== tabs.length - 1"></span> <!-- 添加竖线 -->
        </div>
      </div>

      <!-- 标签页内容区域 -->
      <div class="tab-content">
        <component :is="activeTabComponent"></component>
      </div>
    </div>
  </div>

</template>

<script>
import DiffR from "../analysis/dzx/DiffR.vue";
import Surv from "../analysis/dzx/Surv.vue";
import Mut from "../analysis/dzx/Mut.vue";
import Methy from "../analysis/dzx/Methy.vue";
import GSEA from "../analysis/dzx/GSEA.vue";
import Cnv from "../analysis/dzx/Cnv.vue";
import Footer from "../footer.vue";
export default {
  name: "Analysis",
  components: {Footer},
  comments:{
    DiffR,
    Surv,
    Mut,
    Methy,
    GSEA,
    Cnv
  },
  data(){
    return {
      // 定义标签页数组
      tabs: [
        { label: "mRNA Expression", component: DiffR },
        { label: "Survival", component: Surv  },
        { label: "ssGSEA",component: GSEA},
        { label: "Copy Number Variation", component: Cnv },
        { label: "Mutation", component: Mut},
        { label: "DNA Methylation", component: Methy }
      ],
      // 当前激活的标签页索引
      activeTabIndex: 0
    };
  },
  computed: {
    // 计算属性，返回当前激活标签页对应的组件
    activeTabComponent() {
      return this.tabs[this.activeTabIndex].component;
    }
  },
  methods: {
    // 切换标签页
    changeTab(index) {
      this.activeTabIndex = index;
    }
  }
}
</script>

<style scoped>
.analysis{
  border-style: solid;
  border-color: rgba(168,168,168,0);
  margin: 0 auto;
  width: 1100px;
}
.analysis-body{

  width: 100%;
  background: #ffffff;
}
.custom-tabs {
  display: flex;
  padding: 10px; /* 内边距 */
  border-radius: 8px;
}
.custom-tabs div {
  cursor: pointer;
  padding: 10px;
  /*border: none; !* 移除边框 *!*/
  border-radius: 2px;
  margin-right: 10px;
  color: rgba(25, 53, 80, 0.7);
  /*box-shadow: 0 4px 6px rgba(0, 0, 0, 0.1); !* 添加阴影效果 *!*/
  transition: background 0.3s; /* 添加过渡效果 */
  font-size: 18px;
}
.custom-tabs div.active-tab {
  color: rgba(25, 53, 80, 0.7);
  font-weight: bold;
}
/*.tab-content{*/
/*  overflow-y: auto;*/
/*  max-height: calc(100vh - 180px); !* 设置最大高度为视口高度减去标题栏高度 *!*/
/*}*/

/*设置竖线的样式*/
.tab-separator {
  border-left: 1.5px solid rgba(25, 53, 80, 1);
  height: 20px;
  font-weight: bold;
  margin-left: 25px;
}
</style>
