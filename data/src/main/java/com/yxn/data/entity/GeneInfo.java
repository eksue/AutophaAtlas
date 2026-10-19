package com.yxn.data.entity;

import lombok.Data;

@Data

public class GeneInfo {
  private String ensemblGeneId;
  private String entrezGeneId;
  private String geneBiotype;
  private String chromosomeName;
  private Long startPosition;
  private Long endPosition;
  private String geneDescription;
  private String geneSymbol;
  private String goId;
  private String name1006;
  private String namespace1003;
  private String mmusculusHomologEnsemblGene;
  private String mmulattaHomologEnsemblGene;
  private String drerioHomologEnsemblGene;
  private String species;
  private String geneSummary;


}
