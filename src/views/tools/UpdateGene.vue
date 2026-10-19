<template>
  <div class="update-gene">
    <h3>基因信息更新</h3>
    <form @submit.prevent="handleSubmit">
      <div class="form-item">
        <label>旧Symbol：</label>
        <input type="text" v-model="oldSymbol" placeholder="请输入旧Symbol" required>
      </div>
      <div class="form-item">
        <label>Species：</label>
        <input type="text" v-model="speciesEvidence" placeholder="请输入物种证据" required>
      </div>
      <div class="form-item">
        <label>新Symbol：</label>
        <input type="text" v-model="newSymbol" placeholder="请输入新Symbol" required>
      </div>
      <div class="form-item">
        <label>Ensembl：</label>
        <input type="text" v-model="newEnsemblId" placeholder="请输入新Ensembl_ID" required>
      </div>
      <button type="submit">提交更新</button>
    </form>
    <!-- 结果提示 -->
    <div v-if="message" class="message">{{ message }}</div>
  </div>
</template>

<script>
export default {
  name: "UpdateGene",
  data() {
    return {
      oldSymbol: "",
      speciesEvidence: "",
      newSymbol: "",
      newEnsemblId: "",
      message: ""
    };
  },
  methods: {
    handleSubmit() {
      // 简单校验：非空
      if (!this.oldSymbol || !this.speciesEvidence || !this.newSymbol || !this.newEnsemblId) {
        this.message = "请填写所有字段";
        return;
      }
      // 发送POST请求到后端接口
      this.$http
        .post("http://121.37.88.191:8990/args/updateGene", {
          oldSymbol: this.oldSymbol,
          speciesEvidence: this.speciesEvidence,
          newSymbol: this.newSymbol,
          newEnsemblId: this.newEnsemblId
        })
        .then((res) => {
          this.message = res.data; // 展示后端返回的提示
        })
        .catch((err) => {
          console.error("请求失败：", err);
          this.message = "网络错误，请重试";
        });
    }
  }
};
</script>

<style scoped>
.update-gene {
  width: 400px;
  margin: 20px auto;
  padding: 20px;
  border: 1px solid #eee;
  border-radius: 4px;
}
.form-item {
  margin-bottom: 15px;
  display: flex;
  align-items: center;
}
.form-item label {
  width: 120px;
}
.form-item input {
  flex: 1;
  padding: 6px;
  border: 1px solid #ddd;
  border-radius: 3px;
}
button {
  margin-left: 120px;
  padding: 6px 16px;
  background-color: #409eff;
  color: #fff;
  border: none;
  border-radius: 3px;
  cursor: pointer;
}
.message {
  margin-top: 15px;
  padding: 10px;
  border-radius: 3px;
  color: #333;
}
</style>
