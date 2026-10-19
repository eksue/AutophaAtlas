package com.yxn.data.service;

import com.yxn.data.dao.GeneSequenceDao;
import com.yxn.data.entity.GeneSequence;
import org.springframework.stereotype.Service;

import javax.annotation.Resource;

@Service("GeneSequenceService")
public class GeneSequenceService {

  @Resource
  public GeneSequenceDao geneSequenceDao;

  public GeneSequence GeneQueryGene(String gene) {
    if (gene == null || gene.trim().isEmpty()) {
      return null;
    }
    return geneSequenceDao.GeneQueryGene(gene.trim());
  }
}
