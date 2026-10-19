package com.yxn.data.service;

import com.yxn.data.dao.DrugCancerInfoDao;
import com.yxn.data.entity.DrugCancerInfo;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

@Service
public class DrugCancerInfoService {

  @Autowired
  private DrugCancerInfoDao drugCancerInfoDao;

  /**
   * 根据 DrugBank_ID 查询药物信息
   * @param drugBankId DrugBank_ID（例如 DB16684）
   * @return DrugCancerInfo 或 null
   */
  public DrugCancerInfo searchByDrugBankId(String drugBankId) {
    if (drugBankId == null || drugBankId.trim().isEmpty()) {
      return null;
    }
    return drugCancerInfoDao.findByDrugBankId(drugBankId.trim());
  }
}
