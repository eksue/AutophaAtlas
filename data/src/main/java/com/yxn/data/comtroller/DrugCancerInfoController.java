package com.yxn.data.comtroller;

import com.yxn.data.entity.DrugCancerInfo;
import com.yxn.data.service.DrugCancerInfoService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

/**
 * 控制层：根据 DrugBank_ID 查询癌症药物信息
 */
@RestController
@RequestMapping("/cancerdrug")
@CrossOrigin(origins = "*")
public class DrugCancerInfoController {

  @Autowired
  private DrugCancerInfoService drugCancerInfoService;

  /**
   * 根据 DrugBank_ID 查询药物信息
   * 示例：GET /api/cancerdrug/DB16684
   */
  @GetMapping("/{drugBankId}")
  public DrugCancerInfo getDrugByDrugBankId(@PathVariable String drugBankId) {
    return drugCancerInfoService.searchByDrugBankId(drugBankId);
  }
}
