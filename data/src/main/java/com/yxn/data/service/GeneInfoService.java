package com.yxn.data.service;

import com.yxn.data.entity.GeneInfo;
import com.yxn.data.dao.GeneInfoDao;
import org.springframework.stereotype.Service;
import javax.annotation.Resource;
import java.util.List;

@Service
public class GeneInfoService {

  @Resource
  private GeneInfoDao geneInfoDao;

  public List<GeneInfo> getGeneInfo(String geneSymbol, String species) {
    return geneInfoDao.findByGeneSymbolAndSpecies(geneSymbol, species);
  }
}
