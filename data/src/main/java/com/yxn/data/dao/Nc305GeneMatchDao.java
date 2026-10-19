package com.yxn.data.dao;

import com.yxn.data.entity.Nc305GeneMatch;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import java.util.List;

@Mapper
public interface Nc305GeneMatchDao {
  // 按 species 精确查
  List<Nc305GeneMatch> selectBySpecies(@Param("species") String species);

  // 按 target gene (case-insensitive) 查询 — 使用 __TargetNorm 列或 upper()
  List<Nc305GeneMatch> selectByTargetGene(@Param("targetNorm") String targetNorm);

  // 按 miRNA 模糊匹配（包含）
  List<Nc305GeneMatch> selectByMiRNA(@Param("mirLike") String mirLike);
}
