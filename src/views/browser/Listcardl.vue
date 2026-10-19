<template>
  <div class="list-detail-body" v-if="basicShow && rnadata">
    <el-card class="gene-card" shadow="hover">
      <!-- 标题 -->
      <div class="gene-title">
        {{ rnadata.symbol }} Gene Information
      </div>

      <!-- 信息表 -->
      <el-descriptions
        :column="1"
        border
        size="medium"
        label-class-name="desc-label"
        content-class-name="desc-content"
      >
        <el-descriptions-item label="Gene">
          <span class="highlight">{{ rnadata.symbol }}</span>
        </el-descriptions-item>

        <el-descriptions-item label="NCBI ID">
          <el-link type="primary" @click="openGeneCard">
            {{ rnadata.ensembl_ID }}
          </el-link>
        </el-descriptions-item>

        <el-descriptions-item label="Species">
          {{ rnadata.species_Evidence || '-' }}
        </el-descriptions-item>

        <el-descriptions-item label="Disease / Function">
          {{ rnadata.disease_or_Function || '-' }}
        </el-descriptions-item>

        <el-descriptions-item label="Molecule Activity">
          {{ rnadata.molecule_Activity || '-' }}
        </el-descriptions-item>

<!--        <el-descriptions-item label="Causal or Correlated">-->
<!--          {{ rnadata.causal_or_Correlated || '-' }}-->
<!--        </el-descriptions-item>-->

        <el-descriptions-item label="PMID">
          <el-link type="primary" @click="openPubMed">
            {{ rnadata.pmid }}
          </el-link>
        </el-descriptions-item>
      </el-descriptions>
    </el-card>
  </div>
</template>

<script>
export default {
  name: "ListDetail",
  props: {
    gene: {
      type: String,
      required: true
    },
    basicShow: Boolean
  },
  data() {
    return {
      rnadata: null
    };
  },
  watch: {
    gene: {
      immediate: true,
      handler(newGene) {
        if (newGene) {
          this.getrnadata(newGene);
        }
      }
    }
  },
  methods: {
    getrnadata(gene) {
      this.$http
        .get(`http://121.37.88.191:8990/args/browser/${gene}`)
        .then(res => {
          this.rnadata = res.data;
        });
    },
    openPubMed() {
      window.open(`https://pubmed.ncbi.nlm.nih.gov/${this.rnadata.pmid}/`);
    },
    openGeneCard() {
      window.open(
        `https://www.genecards.org/cgi-bin/carddisp.pl?gene=${this.rnadata.ensembl_ID}`
      );
    }
  }
};
</script>

<style scoped>
.list-detail-body {
  width: 100%;
  padding: 12px;
}

/* 卡片 */
.gene-card {
  border-radius: 14px;
  background: linear-gradient(180deg, #f8fbff, #ffffff);
}

/* 标题 */
.gene-title {
  text-align: center;
  font-size: 20px;
  font-weight: 600;
  color: #1f3c88;
  margin-bottom: 16px;
}

/* 描述项 */
.desc-label {
  width: 200px;
  color: #6b7280;
  font-weight: 500;
}

.desc-content {
  color: #2f2f2f;
}

/* 高亮 */
.highlight {
  color: #3a8ee6;
  font-weight: 600;
}
</style>
