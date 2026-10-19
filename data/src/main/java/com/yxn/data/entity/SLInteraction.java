package com.yxn.data.entity;

import lombok.Data;

import java.io.Serializable;
import java.util.Date;
@Data
public class SLInteraction implements Serializable {
  private String GeneA;
  private String GeneB;
  private String GEMINIsensitive;
  private String Cellline;

  // getters / setters

}
