package com.yxn.data.comtroller;

import com.yxn.data.entity.GeneSequence;
import com.yxn.data.service.GeneSequenceService;
import org.springframework.web.bind.annotation.*;

import javax.annotation.Resource;

@CrossOrigin
@RequestMapping("/geneSeq")
@RestController
public class GeneSequenceController {

  @Resource
  public GeneSequenceService geneSequenceService;

  /**
   * GET /gene/browser/{gene}
   * 返回：若存在则返回 GeneSequence JSON，否则返回 404（由框架层处理，方法返回 null 时可处理为 404）
   */
  @GetMapping("/browser/{gene}")
  public GeneSequence GeneQueryGene(@PathVariable("gene") String gene) {
    return geneSequenceService.GeneQueryGene(gene);
  }
}
