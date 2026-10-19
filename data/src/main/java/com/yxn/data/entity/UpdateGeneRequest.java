package com.yxn.data.entity;

public class UpdateGeneRequest {
  private String oldSymbol;
  private String speciesEvidence;
  private String newSymbol;
  private String newEnsemblId;

  // 必须有一个无参构造函数
  public UpdateGeneRequest() {}

  // Getters and Setters
  public String getOldSymbol() { return oldSymbol; }
  public void setOldSymbol(String oldSymbol) { this.oldSymbol = oldSymbol; }

  public String getSpeciesEvidence() { return speciesEvidence; }
  public void setSpeciesEvidence(String speciesEvidence) { this.speciesEvidence = speciesEvidence; }

  public String getNewSymbol() { return newSymbol; }
  public void setNewSymbol(String newSymbol) { this.newSymbol = newSymbol; }

  public String getNewEnsemblId() { return newEnsemblId; }
  public void setNewEnsemblId(String newEnsemblId) { this.newEnsemblId = newEnsemblId; }
}
