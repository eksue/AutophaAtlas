package com.yxn.data.dao;

import com.yxn.data.entity.GeneSequence;

public interface GeneSequenceDao {
  /**
   * 按 gene_name 查询（精确匹配）
   * @param gene gene name
   * @return GeneSequence 对象或 null
   */
  GeneSequence GeneQueryGene(String gene);
}
