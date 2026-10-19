package com.yxn.data.comtroller;


import com.yxn.data.entity.DrugTarget;
import com.yxn.data.service.DrugTargetService;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/drug")
@CrossOrigin
public class DrugTargetController {

  private final DrugTargetService drugTargetService;

  public DrugTargetController(DrugTargetService drugTargetService) {
    this.drugTargetService = drugTargetService;
  }

  @GetMapping("/search")
  public List<DrugTarget> searchDrugTargets(@RequestParam String gene) {
    return drugTargetService.searchByGene(gene);
  }

  @GetMapping("/searchByDrugName")
  public List<DrugTarget> searchByDrugName(@RequestParam String drugName) {
    return drugTargetService.searchByDrugName(drugName);
  }
}

