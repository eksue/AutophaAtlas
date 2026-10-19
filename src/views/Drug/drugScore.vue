<template>
  <div id="drugScore" >
    <div class="search-section">
      <input v-model="searchedDrug" placeholder="输入基因名 (如 ABL1)" class="input-box" />
      <button @click="getDrugScore" class="search-btn">点击获取结果</button>
    </div>

    <!-- 数据展示区域 -->
    <div v-if="searchedData.length" class="card-list">
      <div v-for="(item, index) in searchedData" :key="index" class="drug-card">
        <h3 class="gene-name">{{ item.gene_name }}</h3>
        <p><strong>药物名称：</strong>{{ item.drug_name }}</p>
        <p><strong>相互作用类型：</strong>{{ item.interaction_type }}</p>
        <p><strong>Interaction Score：</strong>{{ item.interactionScore }}</p>
        <p><strong>来源数据库：</strong>{{ item.interaction_source_db_name }}</p>
        <p><strong>版本：</strong>{{ item.interaction_source_db_version }}</p>
        <p><strong>是否获批：</strong>{{ item.approved }}</p>
      </div>
    </div>

    <div v-else class="empty-msg">
      暂无数据，请输入基因名后点击查询。
    </div>
  </div>
</template>

<script>
export default {
  name: "drugScore",
  data() {
    return {
      searchedDrug: "ABL1",
      searchedData: [],
    };
  },
  methods: {
    async getDrugScore() {
      try {
        const res = await this.$http.get(
          "http://121.37.88.191:8090/DrugInteractions/Gene/" + this.searchedDrug
        );
        this.searchedData = Array.isArray(res.data)
          ? res.data
          : [res.data]; // 确保是数组
      } catch (error) {
        console.error("请求出错：", error);
        this.searchedData = [];
      }
    },
  },
};
</script>

<style scoped>
/* 整体容器 */
#drugScore {
  text-align: center;
  padding: 20px;
  background-color: #fff; /* 浅紫背景 */
  min-height: 100vh;
}

/* 搜索区 */
.search-section {
  margin-bottom: 20px;
}

.input-box {
  padding: 8px 12px;
  border: 2px solid #b8a2f2;
  border-radius: 8px;
  outline: none;
  width: 200px;
  font-size: 14px;
  margin-right: 10px;
}

.input-box:focus {
  border-color: #8b6de8;
  box-shadow: 0 0 6px rgba(139, 109, 232, 0.5);
}

.search-btn {
  padding: 8px 16px;
  background-color: #a48af0;
  color: white;
  border: none;
  border-radius: 8px;
  cursor: pointer;
  font-weight: bold;
}

.search-btn:hover {
  background-color: #8b6de8;
}

/* 卡片列表 */
.card-list {
  display: flex;
  flex-wrap: wrap;
  justify-content: center;
  gap: 16px;
}

/* 单个卡片 */
.drug-card {
  background-color: #fff;
  border: 1px solid #e0d6ff;
  border-radius: 12px;
  padding: 16px;
  width: 260px;
  box-shadow: 0 4px 10px rgba(180, 160, 240, 0.2);
  transition: transform 0.2s ease, box-shadow 0.3s ease;
  text-align: left;
}

.drug-card:hover {
  transform: translateY(-4px);
  box-shadow: 0 8px 16px rgba(160, 130, 255, 0.3);
}

.gene-name {
  color: #6a4ed8;
  margin-bottom: 8px;
  font-size: 18px;
}

/* 无数据提示 */
.empty-msg {
  margin-top: 40px;
  color: #a89cd9;
}
</style>
