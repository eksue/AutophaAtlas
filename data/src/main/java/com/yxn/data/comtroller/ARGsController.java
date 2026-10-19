package com.yxn.data.comtroller;

import cn.hutool.log.StaticLog;
import com.yxn.data.dao.ARGsDao;
import com.yxn.data.entity.UpdateGeneRequest;
import com.yxn.data.entity.ARGs;
import com.yxn.data.service.ARGsService;
import org.springframework.web.bind.annotation.*;

import javax.annotation.Resource;
import java.util.List;

@CrossOrigin
@RequestMapping("/args")
@RestController
public class ARGsController {

  @Resource
  public ARGsService arGsService;

  @GetMapping("/all")
  public List<ARGs> ARGQueryAll() {
    return this.arGsService.ARGQueryAll();
  }

  @GetMapping("/gene")
  public String[] ARGGeneallGene() {
    List<ARGs> argdata = this.arGsService.ARGQueryAll();
    String[] gene = new String[argdata.size()];
    for (int i = 0; i < argdata.size(); i++) {
      gene[i] = argdata.get(i).getSymbol();
    }
    return gene;
  }

  @GetMapping("/homogene")
  public String[] ARGGeneAllHOMOGene() {
    List<ARGs> argdata = this.arGsService.ARGGeneAllHOMOGene();
    String[] gene = new String[argdata.size()];
    for (int i = 0; i < argdata.size(); i++) {
      gene[i] = argdata.get(i).getSymbol();
    }
    return gene;
  }

  @GetMapping("/Species/{Species}")
  public List<ARGs> ARGQuerySpecies(@PathVariable("Species") String Species){
    return this.arGsService.ARGQuerySpecies(Species);
  }

  @GetMapping("/browser/{gene}")
  public ARGs ARGQueryGene(@PathVariable("gene") String gene){
    return this.arGsService.ARGQueryGene(gene);
  }


  @PostMapping("/updateGene")
  public String updateGene(@RequestBody UpdateGeneRequest request) {
    // 从 request 对象中获取参数
    boolean result = arGsService.updateGene(
      request.getOldSymbol(),
      request.getSpeciesEvidence(),
      request.getNewSymbol(),
      request.getNewEnsemblId()
    );
    return result ? "更新成功" : "原始数据没有，无法更改";
  }


}
