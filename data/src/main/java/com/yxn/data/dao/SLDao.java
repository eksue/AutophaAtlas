package com.yxn.data.dao;

import java.util.List;
import com.yxn.data.entity.SLInteraction;
import io.lettuce.core.dynamic.annotation.Param;

import java.util.Map;

public interface SLDao {
  // 返回列表，支持分页

  List<SLInteraction> searchByGeneAll(@Param("gene") String gene);

  List<SLInteraction> searchByGene(Map<String, Object> params);

  // 返回总数（用于分页）
  int countByGene(Map<String, Object> params);

  // 可选：插入（新增）
  int insertSL(SLInteraction record);
}
