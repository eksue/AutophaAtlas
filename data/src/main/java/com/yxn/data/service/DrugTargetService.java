package com.yxn.data.service;

import com.yxn.data.dao.DrugTargetDao;
import com.yxn.data.entity.DrugTarget;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class DrugTargetService {

  @Autowired
  private DrugTargetDao drugTargetDao;

  public List<DrugTarget> searchByGene(String gene) {
    return drugTargetDao.findByGeneLike(gene);
  }
  public List<DrugTarget> searchByDrugName(String drugName) {
    return drugTargetDao.findByDrugNameLike(drugName);
  }
}

