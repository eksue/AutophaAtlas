package com.yxn.data.entity;
public class DrugTarget {
  private String drugbankId;
  private String drugName;
  private String drugType;
  private String approved;
  private String targetName;
  private String organism;
  private String action;
  private String geneName;
  private String uniprotId;
  private String polypeptideName;
  private String polypeptideId;

  // Getter & Setter
  public String getDrugbankId() { return drugbankId; }
  public void setDrugbankId(String drugbankId) { this.drugbankId = drugbankId; }

  public String getDrugName() { return drugName; }
  public void setDrugName(String drugName) { this.drugName = drugName; }

  public String getDrugType() { return drugType; }
  public void setDrugType(String drugType) { this.drugType = drugType; }

  public String getApproved() { return approved; }
  public void setApproved(String approved) { this.approved = approved; }

  public String getTargetName() { return targetName; }
  public void setTargetName(String targetName) { this.targetName = targetName; }

  public String getOrganism() { return organism; }
  public void setOrganism(String organism) { this.organism = organism; }

  public String getAction() { return action; }
  public void setAction(String action) { this.action = action; }

  public String getGeneName() { return geneName; }
  public void setGeneName(String geneName) { this.geneName = geneName; }

  public String getUniprotId() { return uniprotId; }
  public void setUniprotId(String uniprotId) { this.uniprotId = uniprotId; }

  public String getPolypeptideName() { return polypeptideName; }
  public void setPolypeptideName(String polypeptideName) { this.polypeptideName = polypeptideName; }

  public String getPolypeptideId() { return polypeptideId; }
  public void setPolypeptideId(String polypeptideId) { this.polypeptideId = polypeptideId; }
}
