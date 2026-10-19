package com.yxn.data.service;

import com.yxn.data.dao.Nc305GeneMatchDao;
import com.yxn.data.entity.Nc305GeneMatch;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;

import java.util.ArrayList;
import java.util.List;

/**
 * 简化后的 Service：直接作为 concrete class 使用（不再有接口 + impl 两层）
 */
@Service
public class Nc305GeneMatchService {

  private final Nc305GeneMatchDao mapper;

  public Nc305GeneMatchService(Nc305GeneMatchDao mapper) {
    this.mapper = mapper;
  }

  /**
   * 根据物种名查找（精确匹配）
   */
  public List<Nc305GeneMatch> findBySpecies(String species) {
    if (!StringUtils.hasText(species)) return new ArrayList<>();
    return mapper.selectBySpecies(species.trim());
  }

  public List<Nc305GeneMatch> findByTargetGene(String targetGene) {
    if (!StringUtils.hasText(targetGene)) return new ArrayList<>();
    String norm = targetGene.trim().toUpperCase();
    return mapper.selectByTargetGene(norm);
  }

  public List<Nc305GeneMatch> findByMiRNA(String mir) {
    if (!StringUtils.hasText(mir)) return new ArrayList<>();
    String pattern = "%" + mir.trim() + "%";
    return mapper.selectByMiRNA(pattern);
  }
}
