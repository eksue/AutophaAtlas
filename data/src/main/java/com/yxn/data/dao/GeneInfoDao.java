package com.yxn.data.dao;

import com.yxn.data.entity.GeneInfo;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import java.util.List;

@Mapper
public interface GeneInfoDao {
  List<GeneInfo> findByGeneSymbolAndSpecies(@Param("geneSymbol") String geneSymbol,
                                           @Param("species") String species);
}
