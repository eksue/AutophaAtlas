<template>
  <div id="gene-detail">
    <section class="summary-section">
<!--      Gene Summary-->
      <GeneSummary :species=this.species :gene=this.geneName ></GeneSummary>
    </section>
<!--    <section class="autophagy-role-section">Autophagy Function & Role</section>-->
<!--    <section class="expression-section">Expression & Genomics</section>-->
<!--    <section class="network-section">Regulatory Network</section>-->
<!--    <section class="drug-section">Drug Associations</section>-->
<!--    <section class="reference-section">References & Data Sources</section>-->
  </div>
</template>

<script>
import GeneSummary from "./GeneSummary.vue";

export default {
  name: "GeneDetail",
  components: {GeneSummary},
  props: {
    gene:{
      type:String,
      required:true
    },
    species:{
      type:String,
      required: true
    }
  },
  data(){
    return {
      geneName:this.$route.query.gene,
      species:this.$route.query.species
    }
  },
  watch:{
    '$route.query':{
      immediate:true,
      handler(newQuery){
        this.geneName = newQuery.gene;
        this.species = newQuery.species;
      }
    }
  }
}
</script>

<style scoped>
#gene-detail {
  margin: 0 auto;
  width: 1400px;
  background: #fff;
}

section {
  margin-bottom: 20px;
}

h2 {
  font-weight: 600;
  color: #1e40af;
  margin-bottom: 12px;
}

.summary-section{
  width: 90%;
  margin-left: 5%;
  background: white;
}
</style>
