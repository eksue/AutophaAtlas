<template>
  <StaticResultGallery
    title="Autophagy-related drug response"
    description="Integrated gene–drug sensitivity associations and functional annotations connecting autophagy-related genes with candidate therapeutic compounds."
    :figures="figures"
  />
</template>

<script>
import StaticResultGallery from "../../components/StaticResultGallery.vue";

export default {
  name: "AutophagyDrugResults",
  components: { StaticResultGallery },
  data() {
    return {
      figures: [
        {
          id: "autophagy-drug-network-sankey",
          src: "static/results/drug/autophagy-drug-network-sankey.png",
          title: "Gene–drug sensitivity network and drug–target–KEGG annotations",
          legend: "The upper network summarizes significant associations between autophagy-related gene expression and compound sensitivity or resistance. The lower Sankey diagram links the selected genes to drugs, annotated drug targets and KEGG pathways. These layers integrate response associations with target/pathway knowledge and do not, by themselves, imply direct physical binding between every displayed drug and ATG protein.",
          source: "Drug-response and matched cell-line expression data, curated drug-target annotations and KEGG pathway mapping."
        }
      ]
    };
  }
};
</script>
