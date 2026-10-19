package com.yxn.data.comtroller;

import com.yxn.data.entity.Nc305GeneMatch;
import com.yxn.data.service.Nc305GeneMatchService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/auto/nc")
@CrossOrigin
public class Nc305GeneMatchController {

  private final Nc305GeneMatchService service;

  public Nc305GeneMatchController(Nc305GeneMatchService service) {
    this.service = service;
  }

  // 支持 path variable: /auto/nc/species/Homo%20sapiens
  @GetMapping("/species/{species}")
  public List<Nc305GeneMatch> getBySpeciesPath(@PathVariable("species") String species) {
    return service.findBySpecies(species);
  }

  // 也支持 query param: /auto/nc/species?name=Homo sapiens
  @GetMapping("/species")
  public List<Nc305GeneMatch> getBySpeciesParam(@RequestParam("name") String species) {
    return service.findBySpecies(species);
  }

  // target gene by path and query
  @GetMapping("/target/{gene}")
  public List<Nc305GeneMatch> getByTargetPath(@PathVariable("gene") String gene) {
    return service.findByTargetGene(gene);
  }
  @GetMapping("/target")
  public List<Nc305GeneMatch> getByTargetParam(@RequestParam("gene") String gene) {
    return service.findByTargetGene(gene);
  }

  // mir by path and query
  @GetMapping("/mir/{mir}")
  public List<Nc305GeneMatch> getByMirPath(@PathVariable("mir") String mir) {
    return service.findByMiRNA(mir);
  }
  @GetMapping("/mir")
  public List<Nc305GeneMatch> getByMirParam(@RequestParam("mir") String mir) {
    return service.findByMiRNA(mir);
  }
}
