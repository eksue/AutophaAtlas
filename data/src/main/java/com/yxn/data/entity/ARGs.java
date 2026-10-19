package com.yxn.data.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

@Data
@TableName("ARGs")
public class ARGs {
  private String Symbol;
  private String Ensembl_ID;
  private String Molecule_Activity;
  private String Effect_on;
  private String Disease_or_Function;
  private String Mutation_evidence;
  private String Biomarker_Application;
  private String Species_Evidence;
  private String Drug_target_evidence;
  private String Expression_evidence;
  private String Causal_or_Correlated;
  private String PMID;
  private String Reference;
  private String PAHSE;
  private String ANNOTATION;
  private String CORE_GENE;


  public String getSymbol() {
    return Symbol;
  }

  public void setSymbol(String symbol){
    symbol = symbol;
  }

  public String getEnsembl_ID(){
    return Ensembl_ID;
  }

  public void setEnsembl_ID(String Ensembl_ID){
    Ensembl_ID = Ensembl_ID;
  }
}
