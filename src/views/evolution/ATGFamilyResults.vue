<template>
  <StaticResultGallery
    title="ATG family architecture and comparative genomics"
    description="Static summaries of structural organization, promoter regulation and cross-species genomic conservation for the 33 HGNC Autophagy related (ATG) genes."
    :figures="figures"
  />
</template>

<script>
import StaticResultGallery from "../../components/StaticResultGallery.vue";

export default {
  name: "ATGFamilyResults",
  components: { StaticResultGallery },
  data() {
    return {
      figures: [
        {
          id: "atg-domain-architecture",
          src: "static/results/evolution/atg-domain-motif-gene-structure.png",
          title: "Conserved domains, motifs and gene structures of the ATG family",
          legend: "The integrated diagram compares a neighbor-joining tree with conserved protein domains, motifs and exon–intron structures across the 33-gene ATG set. The tree visualizes profile similarity and is not intended as a global homologous-gene phylogeny.",
          source: "HGNC Autophagy related (ATG) gene group; GRCh38 gene and protein annotations."
        },
        {
          id: "atg-promoter-tfbs",
          src: "static/results/evolution/atg-promoter-tfbs.png",
          title: "Transcription-factor binding sites in ATG promoter regions",
          legend: "Predicted transcription-factor binding sites are mapped across the 1-kb upstream promoter region of each ATG gene. Colored markers denote transcription-factor families and their relative positions from 5′ to 3′.",
          source: "GRCh38 promoter sequences and transcription-factor binding-site predictions."
        },
        {
          id: "atg-human-gorilla-synteny",
          src: "static/results/evolution/human-gorilla-synteny.png",
          title: "Comparative synteny of ATG loci between human and gorilla",
          legend: "Chromosome-level collinearity between human GRCh38 and gorilla Pan_tro 3.0 is shown. Red links highlight ATG-associated syntenic relationships, while grey links provide the genome-wide collinearity background.",
          source: "Human GRCh38 and gorilla Pan_tro 3.0 genome assemblies."
        }
      ]
    };
  }
};
</script>
