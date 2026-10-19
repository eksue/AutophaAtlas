package com.yxn.data.entity;

import lombok.Data;

/**
 * 实体类：对应表 cancerdrugdb
 * 包含字段：Product, EMA, FDA, EN, Other, WHO, Year, Generic,
 * DrugBank_ID, ATC, ChEMBL, Indications, Targets, Last_Update, f15
 */
@Data
public class DrugCancerInfo {
  private String product;
  private String ema;
  private String fda;
  private String en;
  private String other;
  private String who;
  private String year;
  private String generic;
  private String drugBankId;
  private String atc;
  private String chembl;
  private String indications;
  private String targets;
  private String lastUpdate;
  private String f15;
}
