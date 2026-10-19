<template>
  <div class="evolution-container">
    <h2>ATG family proteins and their Pfam annotations</h2>
    <el-table  :data="paginatedData"style="width: 100%;min-height: 700px" stripe border>
      <el-table-column prop="Stage" label="Stage" width="200" />
      <el-table-column prop="ATG_Common_Name" label="ATG Name" width="150" />
      <el-table-column prop="Mammalian_Standardized_Gene_Names" label="Mammalian Names" />
      <el-table-column prop="Pfam_Notes" label="Pfam Notes" width="150" />
      <el-table-column prop="Core_Function" label="Function" />
    </el-table>

    <div class="pagination">
      <el-pagination
        background
        layout="total, prev, pager, next, jumper"
        :total="tableData.length"
        :page-size="pageSize"
        :current-page="currentPage"
        @current-change="handlePageChange"
      />
    </div>
    <div class="evolution-pic">
      <img src="http://tmliang.cn/pic/ryj/yxn/ATG.png" STYLE="max-width: 1350px">
    </div>
  </div>

</template>

<script>
import atgData from '@/assets/xlsx/ATG.json'

export default {
  name: "evolution",
  data() {
    return {
      tableData: atgData,
      currentPage: 1,
      pageSize: 10
    }
  },
  computed: {
    paginatedData() {
      const start = (this.currentPage - 1) * this.pageSize
      const end = start + this.pageSize
      return this.tableData.slice(start, end)
    }
  },
  methods: {
    handlePageChange(page) {
      this.currentPage = page
    }
  },
}
</script>

<style scoped>
.evolution-container {
  margin: 0 auto;
  width: 1400px;
  padding: 20px 0 10px 0;
  background: white;
}
h2 {
  margin-bottom: 16px;
  text-align: left;
  margin-left: 10px;
}
.pagination {
  margin-top: 20px;
  text-align: right;
}
</style>
