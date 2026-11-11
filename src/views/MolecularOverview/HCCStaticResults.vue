<template>
  <StaticResultGallery
    title="HCC-specific molecular landscape"
    description="Tumor–normal molecular and immune comparisons in TCGA-LIHC, displayed as publication-ready static results."
    :figures="figures"
  />
</template>

<script>
import StaticResultGallery from "../../components/StaticResultGallery.vue";

export default {
  name: "HCCStaticResults",
  components: { StaticResultGallery },
  data() {
    return {
      figures: [
        {
          id: "hcc-paired-expression-pathways",
          src: "static/results/hcc/paired-de-go-kegg.png",
          title: "Paired HCC expression and pathway landscape",
          legend: "Stage-separated robust differentially expressed genes and GO/KEGG activity patterns are displayed for 50 matched TCGA-LIHC tumor–normal pairs. Heatmap colors represent Z-scores for visualization, and the adjacent bars summarize multiple-testing-adjusted significance.",
          source: "TCGA-LIHC matched primary tumor and adjacent normal tissues."
        }
      ]
    };
  }
};
</script>
