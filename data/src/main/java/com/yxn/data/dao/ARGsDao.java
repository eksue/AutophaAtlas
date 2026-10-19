package com.yxn.data.dao;

import com.yxn.data.entity.ARGs;
import org.apache.ibatis.annotations.Param;

import java.util.List;

public interface ARGsDao {

  List<ARGs>ARGQueryAll();
  List<ARGs>ARGQuerySpecies(String Species);

  List<ARGs>ARGGeneallGene();

  List<ARGs>ARGGeneAllHOMOGene();
  ARGs ARGQueryGene(String gene);

  ARGs findBySymbolAndSpecies(@Param("oldSymbol") String oldSymbol, @Param("speciesEvidence") String speciesEvidence);


  int updateGeneInfo(@Param("newSymbol") String newSymbol, @Param("newEnsemblId") String newEnsemblId,
                     @Param("oldSymbol") String oldSymbol, @Param("speciesEvidence") String speciesEvidence);
}
