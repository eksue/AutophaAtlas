<template>
  <div class="drug-target-table">
    <!-- 🟣 加载中提示 -->
    <el-skeleton v-if="loading" rows="5" animated />
    <!-- 筛选区域 -->
    <!-- 🟣 表格 -->
    <!-- 筛选区域 -->
    <div style="margin-bottom: 10px; display: flex; gap: 10px; align-items: center;">
      <el-select v-model="selectedStatus" placeholder="Select Status"  style="width: 200px;">
        <el-option
          v-for="item in statusOptions"
          :key="item"
          :label="item"
          :value="item"
          style="font-size: 16px"
        />
      </el-select>

      <el-select v-model="selectedAction" placeholder="Select Action"  style="width: 200px;">
        <el-option
          v-for="item in actionOptions"
          :key="item"
          :label="item"
          :value="item"
          style="font-size: 16px"
        />
      </el-select>

    </div>
    <el-table
      v-if="!loading"
      :data="pagedData"
      stripe
      border
      style="width: 100%;font-size: 16px"
      size="large"
      @row-click="handleRowClick"
    >
      <el-table-column prop="geneName" label="Gene" width="100" />
      <el-table-column prop="drugName" label="Drug Name" min-width="160" />
      <el-table-column prop="drugbankId" label="DrugBank ID" width="140" />
      <el-table-column prop="drugType" label="Type" width="140" />
      <el-table-column prop="approved" label="Status" width="140" />
      <el-table-column prop="action" label="Action" width="100" />
    </el-table>

    <!-- 🟣 没有结果提示 -->
    <div v-if="!loading && drugTargets.length === 0" class="no-data">
      No targets found.
    </div>

    <!-- 🟣 分页 -->
    <div v-if="!loading && drugTargets.length > 0" class="pagination-container">
      <el-pagination
        background
        layout="prev, pager, next, sizes, total"
        :total="filteredData.length"
        :page-sizes="[5, 10, 20, 50]"
        :page-size="pageSize"
        :current-page.sync="currentPage"
        @current-change="handlePageChange"
        @size-change="handleSizeChange"
      />
    </div>
  </div>
</template>

<script>
import axios from "axios";

export default {
  name: "DrugTargetTable",
  props: {
    /** 搜索关键词，可以是基因名或药物名 */
    targetGene: {
      type: String,
      required: true
    },
    /** 搜索类型：gene 或 drug，由父组件控制 */
    searchType: {
      type: String,
      default: "gene"
    }
  },
  data() {
    return {
      drugTargets: [],
      loading: false,
      // ✅ 分页参数
      currentPage: 1,
      pageSize: 10,
      selectedStatus: '',
      selectedAction: '',
    };
  },
  computed: {
    /** 全量数据过滤：根据当前选择的 status 和 action */
    filteredData() {
      return this.drugTargets.filter(item => {
        const matchStatus = this.selectedStatus ? item.approved === this.selectedStatus : true;
        const matchAction = this.selectedAction ? item.action === this.selectedAction : true;
        return matchStatus && matchAction;
      });
    },

    /** 分页后的数据（基于筛选结果） */
    pagedData() {
      const start = (this.currentPage - 1) * this.pageSize;
      return this.filteredData.slice(start, start + this.pageSize);
    },

    /** 动态计算 status 选项：受 Action 筛选影响 */
    statusOptions() {
      // 如果当前选中了 Action，只显示该 Action 对应的 Status
      const source = this.selectedAction
        ? this.drugTargets.filter(d => d.action === this.selectedAction)
        : this.drugTargets;

      const all = source.map(d => d.approved).filter(v => v && v !== "-");
      return [...new Set(all)];
    },

    /** 动态计算 action 选项：受 Status 筛选影响 */
    actionOptions() {
      // 如果当前选中了 Status，只显示该 Status 对应的 Action
      const source = this.selectedStatus
        ? this.drugTargets.filter(d => d.approved === this.selectedStatus)
        : this.drugTargets;

      const all = source.map(d => d.action).filter(v => v && v !== "-");
      return [...new Set(all)];
    },
  },
  watch: {
    targetGene: {
      immediate: true,
      handler(newQuery) {
        if (newQuery && newQuery.trim()) {
          this.currentPage = 1; // 切换搜索重置页码
          this.fetchData(newQuery.trim(), this.searchType);
        }
      }
    },
    searchType(newType) {
      if (this.targetGene) this.fetchData(this.targetGene, newType);
    },
    selectedStatus() {
      this.currentPage = 1;
    },
    selectedAction() {
      this.currentPage = 1;
    }
  },
  methods: {
    handleRowClick(row) {
      if (row.drugbankId && row.drugbankId !== "-") {
        this.$emit("select-drug", row.drugbankId);
      }
    },

    handlePageChange(page) {
      this.currentPage = page;
    },
    handleSizeChange(size) {
      this.pageSize = size;
      this.currentPage = 1;
    },

    async fetchData(query, type) {
      this.loading = true;
      const cacheKey = `drug_targets_${type}_${query}`;
      const cached = sessionStorage.getItem(cacheKey);
      const now = Date.now();
      const CACHE_DURATION = 10 * 60 * 1000; // 缓存10分钟

      // ✅ 缓存命中逻辑
      if (cached) {
        const { data, timestamp } = JSON.parse(cached);
        if (now - timestamp < CACHE_DURATION) {
          console.log(`✅ Using cached data for "${query}" [${type}]`);
          this.drugTargets = data;
          this.loading = false;
          this.$emit("data-loaded", data.length > 0);

          if(data.length>0){
            this.$emit("first-row-load",data[0].drugbankId);
          }
          return;
        } else {
          console.log(`⚠️ Cache expired for "${query}"`);
          sessionStorage.removeItem(cacheKey);
        }
      }

      // 🚀 选择主接口
      let url = "";
      let params = {};
      if (type === "drug") {
        url = `http://121.37.88.191:8990/api/drug/searchByDrugName`;
        params = { drugName: query };
      } else {
        url = `http://121.37.88.191:8990/api/drug/search`;
        params = { gene: query };
      }

      try {
        let res = await axios.get(url, { params });
        let data = res.data || [];

        // 🧩 若主接口无结果，则触发兜底机制（反向再查一次）
        if (!data.length) {
          console.warn(`⚠️ No data found for [${type}] "${query}", trying fallback...`);
          if (type === "gene") {
            const altRes = await axios.get(
              `http://121.37.88.191:8990/api/drug/searchByDrugName`,
              { params: { drugName: query } }
            );
            data = altRes.data || [];
          } else {
            const altRes = await axios.get(
              `http://121.37.88.191:8990/api/drug/search`,
              { params: { gene: query } }
            );
            data = altRes.data || [];
          }
        }

        const result = data.map(d => ({
          drugbankId: d.drugbankId || "-",
          drugName: d.drugName || "-",
          drugType: d.drugType || "-",
          approved: d.approved || "-",
          geneName: d.geneName || "-",
          action: d.action || "-",
          uniprotId: d.uniprotId || "-"
        }));

        this.drugTargets = result;

        // ✅ 写入缓存
        sessionStorage.setItem(
          cacheKey,
          JSON.stringify({ data: result, timestamp: now })
        );

        this.$emit("data-loaded", result.length > 0);
        if(result.length>0){
          this.$emit("first-row-load",data[0].drugbankId);
        }
      } catch (err) {
        console.error("❌ Failed to load drug targets:", err);
        this.drugTargets = [];
        this.$emit("data-loaded", false);
      } finally {
        this.loading = false;
      }
    }
  }
};
</script>

<style scoped>
.drug-target-table {
  margin-top: 10px;
  background: #fff;
  border-radius: 12px;
  padding: 16px;
  box-shadow: 0 2px 6px rgba(0, 0, 0, 0.08);
}

.no-data {
  text-align: center;
  color: #999;
  padding: 12px;
}

.pagination-container {
  text-align: right;
  margin-top: 16px;
}

::v-deep(.el-select .el-input.is-focus .el-input__inner) {
  border-color: #7c3aed !important;
  box-shadow: 0 0 0 20px rgba(124, 58, 237, 0.3);
  transition: all 0.2s ease;
}

/* 悬浮时浅紫边框 */
::v-deep(.el-select:hover .el-input__inner) {
  border-color: #a855f7 !important;
}
</style>
