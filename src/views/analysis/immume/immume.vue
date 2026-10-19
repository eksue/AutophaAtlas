<template>
<div class="immune">
  <div class="immune-body">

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
import checkpoint from "./checkpoint.vue";
import chemokine from "./chemokine.vue";
import receptor from "./receptor.vue";
import immustimulator from "./immustimulator.vue";
import immuinhibitor from "./immuinhibitor.vue";
import immunescore from "./immunescore.vue";
import immucell from "./immucell.vue"


export default {
  name: "immume",
  components:{
    checkpoint,
    chemokine,
    receptor,
    immustimulator,
    immuinhibitor,
    // immunescore,
    // immucell
  },
  data() {
    return{
      tabs:[
        { label:"Checkpoint",component:checkpoint},
        { label: "Chemokine",component: chemokine},
        { label: "Receptor",component: receptor},
        { label: "Immune Stimulator",component: immustimulator},
        { label: "Immune Inhibitor",component: immuinhibitor},
        // { label: "Immune Score",component: immunescore},
        // { label: "Immune Cell",component: immucell}
      ],
      //激活当前标签页索引
      activeTabIndex : 0
    }

  },
  created:function () {
  },
  computed:{
    //计算属性，返回当前标签页组件
    activeTabComponent() {
      return this.tabs[this.activeTabIndex].component;
    }
  },
  methods:{
    //切换标签页
    changeTab(index) {
      this.activeTabIndex = index;
    }
  }

}

</script>

<style scoped>
.immune{
  width: 1100px;
  margin: 0 auto;
  border-color: #ffffff;
}
.immune-body{
  position: relative;

  background: #ffffff;
}
.custom-tabs {
  display: flex;
  background-color: #ffffff; /* 背景颜色 */
  padding: 10px; /* 内边距 */
  border-radius: 8px;
}
.custom-tabs div {
  cursor: pointer;
  padding: 10px;
  /*border: none; !* 移除边框 *!*/
  border-radius: 2px;
  margin-right: 10px;
  background: #ffffff; /* 使用渐变背景 */
  color: rgba(25, 53, 80, 0.7);
  /*box-shadow: 0 4px 6px rgba(0, 0, 0, 0.1); !* 添加阴影效果 *!*/
  transition: background 0.3s; /* 添加过渡效果 */
  font-size: 18px;
}
.custom-tabs div.active-tab {
  background: #ffffff; /* 使用渐变背景 */
  color: rgba(25, 53, 80, 0.7);
  font-weight: bold;
}

/*设置竖线的样式*/
.tab-separator {
  border-left: 1.5px solid rgba(25, 53, 80, 1);
  height: 20px;
  font-weight: bold;
  margin-left: 15px;
}

</style>
