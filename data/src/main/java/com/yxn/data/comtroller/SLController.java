package com.yxn.data.comtroller;

import java.util.HashMap;
import java.util.List;
import java.util.Map;
import javax.annotation.Resource;

import com.yxn.data.entity.SLInteraction;
import com.yxn.data.service.SLService;
import org.springframework.web.bind.annotation.CrossOrigin;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/sl")
@CrossOrigin
public class SLController {

  @Resource
  private SLService slService;

  /**
   * 不分页：按基因检索所有相关 SL 数据
   * GET /sl/search?gene=TP53
   */
  @GetMapping("/search")
  public Map<String, Object> search(@RequestParam("gene") String gene) {

    List<SLInteraction> rows = slService.searchByGeneAll(gene);

    Map<String, Object> resp = new HashMap<>();
    resp.put("rows", rows);
    resp.put("total", rows == null ? 0 : rows.size());
    resp.put("gene", gene);
    return resp;
  }

  // 新增记录接口
  @PostMapping("/add")
  public Map<String, Object> add(SLInteraction rec) {
    int r = slService.insertSL(rec);
    Map<String, Object> m = new HashMap<>();
    m.put("ok", r > 0);
    return m;
  }
}
