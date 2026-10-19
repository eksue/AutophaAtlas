package com.yxn.data.dao;


import com.yxn.data.entity.DrugTarget;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import java.util.List;
@Mapper

public interface DrugTargetDao {

  /**
   * 模糊查询基因名对应的药物靶点信息
   * @param gene 基因名（支持模糊匹配）
   * @return 药物靶点列表
   */
  List<DrugTarget> findByGeneLike(@Param("gene") String gene);
  List<DrugTarget> findByDrugNameLike(@Param("drugName") String drugName);
}
