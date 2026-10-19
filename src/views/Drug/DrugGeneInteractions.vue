<template>
  <div class="drug-gene-interaction">
    <!-- 🟣 加载中骨架屏 -->
    <el-skeleton v-if="loading" rows="5" animated />

    <!-- 🟣 表格展示 -->
    <el-table
      v-else
      :data="pagedData"
      stripe
      border
      style="width: 100%;font-size: 16px"
      size="small"
    >
      <el-table-column prop="gene_name" label="Gene Name" min-width="120" />
      <el-table-column prop="drug_name" label="Drug Name" min-width="160" />
      <el-table-column
        prop="interaction_type"
        label="Interaction Type"
        width="160"
      />
      <el-table-column
        prop="interactionScore"
        label="Score"
        width="100"
        sortable
      />
      <el-table-column
        prop="interaction_source_db_name"
        label="Source DB"
        min-width="180"
      />
      <el-table-column prop="approved" label="Approved" width="100" />
      <el-table-column
        prop="anti_neoplastic"
        label="Anti-Neoplastic"
        width="140"
      />
    </el-table>

    <!-- 🟣 没有结果 -->
    <div v-if="!loading && interactions.length === 0" class="no-data">
      No interaction data found.
    </div>

    <!-- 🟣 分页 -->
    <div
      v-if="!loading && interactions.length > 0"
      class="pagination-container"
    >
      <el-pagination
        background
        layout="prev, pager, next, sizes, total"
        :total="interactions.length"
        :page-sizes="[5, 10, 20, 50]"
        :page-size="pageSize"
        :current-page.sync="currentPage"
        @current-change="handlePageChange"
        @size-change="handleSizeChange"
      />
    </div>
    <!-- 🟣 药物-基因网络图 -->
    <div v-if="!loading && interactions.length > 0" class="network-section">
      <h3 style="margin: 20px 0 10px;">Drug(Approved)-Gene Interaction Network</h3>
      <DrugGeneNetwork :interactions="processedInteractions" />
    </div>
  </div>
</template>

<script>
import axios from "axios";
import DrugGeneNetwork from "./DrugGeneNetwork.vue";

export default {
  name: "DrugGeneInteractions",
  components: { DrugGeneNetwork },
  props: {
    targetQuery: {
      type: String,
      required: true,
    },
    searchType: {
      type: String,
      default: "gene",
    },
  },
  data() {
    return {
      interactions: [],
      loading: false,
      currentPage: 1,
      pageSize: 10,
    };
  },
  computed: {
    pagedData() {
      const start = (this.currentPage - 1) * this.pageSize;
      return this.interactions.slice(start, start + this.pageSize);
    },

    /** ✅ 传递给网络图的数据（去重 + approved） */
    processedInteractions() {
      const approvedData = this.interactions.filter(
        (d) => d.approved === "TRUE" || d.approved === true
      );

      const seen = new Set();
      return approvedData
        .filter((d) => {
          if (seen.has(d.drug_name)) return false;
          seen.add(d.drug_name);
          return true;
        })
        .map((d) => ({
          ...d,
          nodeSize: Math.max(6, (parseFloat(d.interactionScore) || 0) * 10),
        }));
    },

  },
  watch: {
    targetQuery: {
      immediate: true,
      handler(newQuery) {
        if (newQuery && newQuery.trim()) {
          this.currentPage = 1;
          this.fetchInteractions(newQuery.trim(), this.searchType);
        }
      },
    },
    searchType(newType) {
      if (this.targetQuery) this.fetchInteractions(this.targetQuery, newType);
    },
  },
  methods: {
    handlePageChange(page) {
      this.currentPage = page;
    },
    handleSizeChange(size) {
      this.pageSize = size;
      this.currentPage = 1;
    },

    /** ✅ 核心请求逻辑，带缓存与排序 */
    async fetchInteractions(query, type) {
      this.loading = true;
      const cacheKey = `interactions_${type}_${query}`;
      const cached = sessionStorage.getItem(cacheKey);
      const now = Date.now();
      const CACHE_DURATION = 10 * 60 * 1000;

      // ✅ 命中缓存
      if (cached) {
        const { data, timestamp } = JSON.parse(cached);
        if (now - timestamp < CACHE_DURATION) {
          console.log(`✅ Using cached interactions for "${query}" [${type}]`);
          this.interactions = data;
          this.loading = false;
          return;
        } else {
          console.log(`⚠️ Cache expired for "${query}"`);
          sessionStorage.removeItem(cacheKey);
        }
      }

      const baseUrl = "http://121.37.88.191:8090/DrugInteractions";
      let url =
        type === "gene"
          ? `${baseUrl}/Gene/${query}`
          : `${baseUrl}/Drug/${query}`;

      try {
        let res = await axios.get(url);
        let data = res.data || [];

        // 🧩 若主接口无数据，反查
        if (!data.length) {
          console.warn(`⚠️ No data for [${type}] "${query}", trying fallback...`);
          const altUrl =
            type === "gene"
              ? `${baseUrl}/Drug/${query}`
              : `${baseUrl}/Gene/${query}`;
          const altRes = await axios.get(altUrl);
          data = altRes.data || [];
        }

        // ✅ 格式化 + 默认按分数降序排列
        const result = data
          .map((d) => ({
            gene_name: d.gene_name || "-",
            drug_name: d.drug_name || "-",
            interaction_type: d.interaction_type || "-",
            interactionScore:
              d.interactionScore !== undefined
                ? parseFloat(d.interactionScore)
                : null,
            interaction_source_db_name: d.interaction_source_db_name || "-",
            approved: d.approved,
            anti_neoplastic: d.anti_neoplastic,
          }))
          .sort((a, b) => (b.interactionScore || 0) - (a.interactionScore || 0));

        // ✅ 转换显示精度
        result.forEach((r) => {
          if (r.interactionScore !== null) {
            r.interactionScore = r.interactionScore.toFixed(3);
          }
        });

        this.interactions = result;

        sessionStorage.setItem(
          cacheKey,
          JSON.stringify({ data: result, timestamp: now })
        );

        this.$emit("network-data", this.processedInteractions);

      } catch (err) {
        console.error("❌ Failed to load interactions:", err);
        this.interactions = [];
      } finally {
        this.loading = false;
      }
    },
  },
};
</script>

<style scoped>
.drug-gene-interaction {
  margin-top: 12px;
  background:linear-gradient(to right, #ffffff 0%, #ffffff 20%, #f3f9ff);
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

.network-section {
  margin-top: 30px;
  border-top: 1px solid #eee;
  padding-top: 20px;
}
</style>
