package com.yxn.data.comtroller;

import com.yxn.data.entity.GeneInfo;
import com.yxn.data.service.GeneInfoService;
import org.springframework.web.bind.annotation.*;

import javax.annotation.Resource;
import java.util.List;

@RestController
@RequestMapping("/api/gene")
@CrossOrigin
public class GeneInfoController {

  @Resource
  private GeneInfoService geneInfoService;

  @GetMapping("/{geneSymbol}/{species}")
  public List<GeneInfo> getGeneInfo(@PathVariable String geneSymbol, @PathVariable String species) {
    return geneInfoService.getGeneInfo(geneSymbol, species);
  }
}
