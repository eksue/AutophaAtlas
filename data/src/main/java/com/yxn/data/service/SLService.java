package com.yxn.data.service;

import java.util.List;
import java.util.Map;
import javax.annotation.Resource;

import com.yxn.data.dao.SLDao;
import com.yxn.data.entity.SLInteraction;
import org.springframework.stereotype.Service;

@Service
public class SLService {
  @Resource
  private SLDao slDao;
  public List<SLInteraction> searchByGeneAll(String gene){
    return slDao.searchByGeneAll(gene);
  }


  public List<SLInteraction> searchByGene(String gene, int offset, int limit) {
    Map<String, Object> params = new java.util.HashMap<>();
    params.put("gene", gene);
    params.put("offset", offset);
    params.put("limit", limit);
    return slDao.searchByGene(params);
  }

  public int countByGene(String gene) {
    Map<String, Object> params = new java.util.HashMap<>();
    params.put("gene", gene);
    return slDao.countByGene(params);
  }

  public int insertSL(SLInteraction rec) {
    return slDao.insertSL(rec);
  }
}
