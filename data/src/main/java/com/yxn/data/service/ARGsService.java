package com.yxn.data.service;

import com.yxn.data.dao.ARGsDao;
import com.yxn.data.entity.ARGs;
import org.springframework.stereotype.Service;

import javax.annotation.Resource;
import java.util.List;

@Service("ARGsService")
public class ARGsService {
  @Resource
  public ARGsDao arGsDao;
  public List<ARGs> ARGQueryAll(){return this.arGsDao.ARGQueryAll();}

  public List<ARGs> ARGGeneallGene(){return this.arGsDao.ARGGeneallGene();}

  public List<ARGs> ARGGeneAllHOMOGene(){return  this.arGsDao.ARGGeneAllHOMOGene();}
  public List<ARGs> ARGQuerySpecies(String Species){return this.arGsDao.ARGQuerySpecies(Species);}

  public ARGs ARGQueryGene(String gene){return this.arGsDao.ARGQueryGene(gene);}

  /**
   * 根据旧的Symbol和Species_Evidence更新基因信息
   * @param oldSymbol 旧的基因名(Symbol)
   * @param speciesEvidence 物种证据(Species_Evidence)
   * @param newSymbol 新的基因名(Symbol)
   * @param newEnsemblId 新的Ensembl ID
   * @return true 如果更新成功；false 如果原始数据不存在或更新失败
   */
  public boolean updateGene(String oldSymbol, String speciesEvidence, String newSymbol, String newEnsemblId) {
    // 步骤1: 根据旧的Symbol和Species_Evidence查询记录是否存在
    // 注意：这里需要调用我们之前在ARGsDao中新增的findBySymbolAndSpecies方法
    ARGs existingGene = arGsDao.findBySymbolAndSpecies(oldSymbol, speciesEvidence);

    // 步骤2: 判断记录是否存在
    if (existingGene == null) {
      // 记录不存在，无法更新，直接返回false
      return false;
    }

    // 步骤3: 如果记录存在，则执行更新操作
    // 调用我们之前在ARGsDao中新增的updateGeneInfo方法
    int affectedRows = arGsDao.updateGeneInfo(newSymbol, newEnsemblId, oldSymbol, speciesEvidence);

    // 步骤4: 根据受影响的行数判断更新是否成功
    // MyBatis的update方法会返回受影响的行数
    return affectedRows > 0;
  }
}
