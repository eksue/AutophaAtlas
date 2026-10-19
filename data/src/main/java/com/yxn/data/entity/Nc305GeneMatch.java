package com.yxn.data.entity;

import lombok.Data;

@Data
public class Nc305GeneMatch {
  private Long id;
  private String miRTarBaseID; // maps "miRTarBase ID"
  private String miRNA;
  private String speciesMiRNA; // "Species (miRNA)"
  private String targetGene;   // "Target Gene"
  private String targetEntrez; // "Target Gene (Entrez ID)"
  private String speciesTarget; // "Species (Target Gene)"
  private String experiments;
  private String supportType;
  private String referencesPMID;
  private String targetNorm; // "__TargetNorm"
  private String speciesNorm; // "__Species"
}
