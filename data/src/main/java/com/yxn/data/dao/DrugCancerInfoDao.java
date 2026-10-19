package com.yxn.data.dao;

import com.yxn.data.entity.DrugCancerInfo;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

/**
 * DAO 层接口：对应表 cancerdrugdb
 * 用于根据 DrugBank_ID 查询药物相关信息
 */
@Mapper
public interface DrugCancerInfoDao {

  /**
   * 根据 DrugBank_ID 查询药物信息
   * @param drugBankId 药物的 DrugBank_ID
   * @return DrugCancerInfo 实体对象
   */
  DrugCancerInfo findByDrugBankId(@Param("drugBankId") String drugBankId);
}
