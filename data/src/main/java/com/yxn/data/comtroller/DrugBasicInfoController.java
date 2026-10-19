package com.yxn.data.comtroller;

import com.yxn.data.entity.DrugBasicInfo;
import com.yxn.data.service.DrugBasicInfoService;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/drugBasic")
@CrossOrigin
public class DrugBasicInfoController {

  private final DrugBasicInfoService service;

  public DrugBasicInfoController(DrugBasicInfoService service) {
    this.service = service;
  }

  @GetMapping("/all")
  public List<DrugBasicInfo> getAllDrugs() {
    return service.findAll();
  }

  @GetMapping("/{drugbankId}")
  public DrugBasicInfo getDrugById(@PathVariable String drugbankId) {
    return service.findByDrugbankId(drugbankId);
  }

  @GetMapping("/search")
  public List<DrugBasicInfo> searchDrugByName(@RequestParam String name) {
    return service.searchByName(name);
  }
}

