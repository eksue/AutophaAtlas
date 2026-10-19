package com.yxn.data.dao;


import com.yxn.data.entity.DrugBasicInfo;
import org.apache.ibatis.annotations.Mapper;

import java.util.List;

@Mapper
public interface DrugBasicInfoDao {
  List<DrugBasicInfo> findAll();

  DrugBasicInfo findByDrugbankId(String drugbankId);

  List<DrugBasicInfo> searchByName(String name);
}
