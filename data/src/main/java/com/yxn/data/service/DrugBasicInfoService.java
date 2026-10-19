package com.yxn.data.service;

import com.yxn.data.dao.DrugBasicInfoDao;
import com.yxn.data.entity.DrugBasicInfo;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class DrugBasicInfoService {

  private final DrugBasicInfoDao dao;

  public DrugBasicInfoService(DrugBasicInfoDao dao) {
    this.dao = dao;
  }

  public List<DrugBasicInfo> findAll() {
    return dao.findAll();
  }

  public DrugBasicInfo findByDrugbankId(String drugbankId) {
    return dao.findByDrugbankId(drugbankId);
  }

  public List<DrugBasicInfo> searchByName(String name) {
    return dao.searchByName(name);
  }
}
