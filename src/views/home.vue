<template>
<div class="home">
  <div class="dashed-div">
    <div class="dashed-div-species">
<!--      direction:描述这个个数据是什么-->
      <!--    以下基因收集信息或以其他形式展示-->
      <!--横向收集到数据量-->
      <div class="dashed-div-species-direction">
        <p ><i class="el-icon-s-grid"></i> The autophagy genes from different species</p>
      </div>
      <div class="summary-table">
        <div class="summary-table-choice" style="display: flex">
          <div class="choice-box" @click="worldclooudchange('Mus musculus')">
            <div class="species-icon mus"></div>
            <p>Mus musculus</p>
          </div>

          <hr>

          <div class="choice-box" @click="worldclooudchange('Homo sapiens')">
            <div class="species-icon human"></div>
            <p>Homo sapiens</p>
          </div>

          <hr>

          <div class="choice-box" @click="worldclooudchange('Rattus norvegicus')">
            <div class="species-icon rat"></div>
            <p>Rattus norvegicus</p>
          </div>

          <hr>

          <div class="choice-box" @click="worldclooudchange('Bos taurus')">
            <div class="species-icon cow"></div>
            <p>Bos taurus</p>
          </div>

          <hr>

          <div class="choice-box" @click="worldclooudchange('Canis familiaris')">
            <div class="species-icon dog"></div>
            <p>Canis familiaris</p>
          </div>

          <hr>

          <div class="choice-box" @click="worldclooudchange('Equus caballus')">
            <div class="species-icon horse"></div>
            <p>Equus caballus</p>
          </div>

          <hr>

          <div class="choice-box" @click="worldclooudchange('Macaca mulatta')">
            <div class="species-icon monkey"></div>
            <p>Macaca mulatta</p>
          </div>

          <hr>

          <div class="choice-box" @click="worldclooudchange('Felis catus')">
            <div class="species-icon cat"></div>
            <p>Felis catus</p>
          </div>

          <hr>

          <div class="choice-box" @click="worldclooudchange('Pan troglodytes')">
            <div class="species-icon chimp"></div>
            <p>Pan troglodytes</p>
          </div>

          <hr>

          <div class="choice-box" @click="worldclooudchange('Sus scrofa')">
            <div class="species-icon boar"></div>
            <p>Sus scrofa</p>
          </div>

        </div>
<!--        <div class="summary-table-choice-num" style="display: flex">-->
<!--          <div class="choice-box1-down" ><p>213</p></div>-->
<!--          <hr>-->
<!--          <div class="choice-box1-down" ><p>305</p></div>-->
<!--          <hr>-->
<!--          <div class="choice-box1-down" ><p>89</p></div>-->
<!--          <hr>-->
<!--          <div class="choice-box1-down" ><p>59</p></div>-->
<!--          <hr>-->
<!--          <div class="choice-box1-down" ><p>61</p></div>-->
<!--          <hr>-->
<!--          <div class="choice-box1-down" ><p>59</p></div>-->
<!--          <hr>-->
<!--          <div class="choice-box1-down" ><p>58</p></div>-->
<!--          <hr>-->
<!--          <div class="choice-box1-down" ><p>50</p></div>-->
<!--          <hr>-->
<!--          <div class="choice-box1-down" ><p>59</p></div>-->
<!--          <hr>-->
<!--          <div class="choice-box1-down" ><p>54</p></div>-->
<!--        </div>-->
      </div>

    </div>
    <div class="dashed-div-welcome">
      <div class="home-dashed-welcome">
<!--        <DNABackground class="page-dna"/>-->
        <div style="margin-left: 18px; margin-top: 10px;">
          <div class="home-dashed-welcome-title">
            <img src="../assets/logos/AutophaAtlasLogo.png" style="width: 100px;height: 100px">
            <p style="line-height: 100px;margin-left: 20px">
              <span style="font-size: 33px; color: rgb(52,52,52);">Welcome to the</span>
              &nbsp;&nbsp;
              <span style="color: blue;font-size: 35px;font-weight: bold"> AutophaAtlas</span>
            </p>


          </div>

          <div class="home-dashed-welcome-question">
            <p>What is <span style="color: blue">AutophaAtlas</span>?</p>
          </div>

          <!--        <span style="font-weight: bold;color: #757575">Autophagy Pathways Across Species Evolutionary Landscape Database </span>-->
          <p style="margin-right: 10px">
            <strong>Autophagy</strong> is an evolutionarily conserved cellular process that maintains cellular homeostasis through the degradation and recycling of damaged organelles, protein aggregates, and intracellular pathogens.
          </p>

          <p style="margin-top: 10px;margin-right: 10px">
            <strong>AutophaAtlas</strong> is an integrated database for systematic investigation of autophagy biology, integrating <strong>gene annotation</strong>, <strong>molecular landscapes</strong>, <strong>regulatory networks</strong>, <strong>evolutionary conservation</strong>, and <strong>drug and immune associations</strong> to support mechanistic studies and therapeutic discovery.
          </p>


        </div>
        <div class="home-dashed-welcome-select">
          <div class="search-wrapper">
            <div class="floating-label-group">
              <label
                class="floating-label"
                :class="{ active: gene || isFocused }"
              >Gene Symbol</label>

              <el-select
                class="home-dashed-welcome-select-div1"
                v-model="gene"
                size="large"
                placeholder="Please select a gene symbol"
                :filterable="false"
                :clearable="false"
                :popper-append-to-body="false"
              >
                <el-option
                  v-for="item in options"
                  :key="item"
                  :label="item"
                  :value="item"
                />
              </el-select>

            </div>

            <el-button type="primary" @click="SearchGene" class="home-dashed-welcome-select-button">Search</el-button>
          </div>
        </div>
      </div>
      <div class="home-dashed-world-cloud">
        <LandingHub style="width: 400px;padding: 0 20px 0 20px"/>

      </div>

<!--      <div class="home-dashed-world-cloud">-->
<!--        <div class="home-dashed-world-cloud-border">-->
<!--          <p>Current species: <span style="font-style: italic">{{this.species}}</span></p>-->
<!--        </div>-->
<!--        -->
<!--        <WordCloud :genes="allGeneData" style="height: 0;padding: 0 20px 0 20px" @change="allGeneData" class="home-dashed-world-cloud-cloud1"></WordCloud>-->
<!--      </div>-->
    </div>
  </div>
  <div style="display: flex">
    <gradient-image-card
      src="/autophagy/static/home/机制图-首页.png"
      title="Schematic diagram of the regulatory mechanism"
      :width="650"
      style="margin-left: 80px"
    />
    <gradient-image-card
      src="/autophagy/static/home/chromosome_hsa_full1.png"
      title="Chromosomal Distribution of Autophagy-Related Genes"
      :width="550"
      style="margin-left: 50px"
    />
<!--    <p style="width: 500px; text-align: left; margin-left: 20px; font-size: 18px; line-height: 1.8; background: linear-gradient(to right, #ffffff 0%, #ffffff 20%, #f3f9ff); border-radius: 20px; padding: 20px; color: #333;">-->
<!--  <span style="display: block; font-size: 24px; font-weight: bold; margin-bottom: 15px; color: #000;">-->
<!--    Overview of Autophagy Regulation-->
<!--  </span>-->

<!--      <span>-->
<!--    The process begins with <b>Initiation</b>, where the <b>ULK1 complex</b> is activated upon <b>mTORC1 inhibition</b>.-->
<!--    Subsequently, <b>Nucleation</b> and <b>Elongation</b> are mediated by the <b>ATG9A trafficking system</b>-->
<!--    and <b>ubiquitin-like conjugation systems</b> (<b>ATG12-ATG5-ATG16</b> and <b>LC3/ATG8</b>),-->
<!--    leading to autophagosome formation. The final stages involve <b>Fusion</b> with lysosomes and <b>Degradation</b> of cargo.-->
<!--  </span>-->

<!--      <br><br>-->

<!--      <span>-->
<!--    Functionally, autophagy contributes to <b>cellular homeostasis</b> (removing p62, ROS mitigation).-->
<!--  </span>-->
<!--      <br>-->
<!--      <span>-->
<!--    In the context of cancer, it exhibits a <b>dual dichotomy</b>:-->
<!--    <b>preventing tumorigenic transformation</b> via genomic stability in early stages,-->
<!--    yet <b>facilitating anoikis resistance and metastasis</b> in advanced stages.-->
<!--  </span>-->
<!--    </p>-->
  </div>

  <div class="context-second">
    <div class="context-second-img1">
      <div class="context-second-img1-box1">
      <p><i class="el-icon-s-grid"></i>  Molecular Landscape</p>
      </div>

      <div class="context-second-img1-img1">
        <div class="context-second-img1-img1-text">
        </div>
        <div style="display: flex;width: 1280px;margin-left: 20px;gap: 20px">
<!--          <img src="../assets/home2.png" style="max-width: 700px;height:500px;margin-right: 10px;margin-top: 5px;margin-bottom: 25px;box-shadow: 0 4px 16px rgba(65, 105, 225, 0.15)">-->
<!--          <img src="http://tmliang.cn/pic/yxn/chromo/chromosome_hsa_full1.png" alt="Human chromosome image" style="max-width: 500px;margin-top: 5px;margin-bottom: 25px;box-shadow: 0 4px 16px rgba(65, 105, 225, 0.15)">-->
          <gradient-image-card
            src="/autophagy/static/home/GO-首页或景观.png"
            title="Global landscape of GO enrichment analysis"
            :width="900"

          />
          <gradient-image-card
            src="/autophagy/static/home/功能聚类图-首页.png"
            title="Hierarchical clustering of functional modules"
            :width="600"
          />


        </div>

      </div>
    </div>
  </div>
  <div style="margin-left: 60px; margin-top: 20px; display: flex; gap: 80px; width: 1280px;">

    <div style="display: flex; flex-direction: column; gap: 20px;">

      <gradient-image-card
        src="/autophagy/static/home/ppi-network.png"
        title="Protein-Protein Interaction (PPI) network"
        :width="600"
      />

      <gradient-image-card
        src="/autophagy/static/home/age-gsva-score.png"
        title="Age-associated Differential Autophagy Activity"
        :width="600"
      />
      <gradient-image-card
        src="/autophagy/static/home/density-core-tumor-1.png"
        title="Core Autophagy Scores in Tumors"
        :width="600"
      />
    </div>

    <gradient-image-card
      src="/autophagy/static/home/药物靶标图.png"
      title="Drug-Target interaction network prediction"
      :width="600"
    />

  </div>

  <div class="context-second">
    <div class="context-second-img1">
      <div class="context-second-img1-box1" style="width: 450px">
        <p><i class="el-icon-s-grid"></i>  Network & Evolution Dynamics</p>
      </div>

      <div class="context-second-img1-img1">
        <div class="context-second-img1-img1-text">
        </div>
        <div style="display: flex;width: 1280px;margin-left: 20px;gap: 20px">
          <!--          <img src="../assets/home2.png" style="max-width: 700px;height:500px;margin-right: 10px;margin-top: 5px;margin-bottom: 25px;box-shadow: 0 4px 16px rgba(65, 105, 225, 0.15)">-->
          <!--          <img src="http://tmliang.cn/pic/yxn/chromo/chromosome_hsa_full1.png" alt="Human chromosome image" style="max-width: 500px;margin-top: 5px;margin-bottom: 25px;box-shadow: 0 4px 16px rgba(65, 105, 225, 0.15)">-->
          <gradient-image-card
            src="/autophagy/static/home/不同时期分型结果例子-分型模块.png"
            title="Molecular subtyping across different temporal stages"
            :width="900"

          />

          <gradient-image-card
            src="/autophagy/static/home/进化图-circle-首页和进化页.png"
            title="Circular phylogenetic tree of autophagy genes"
            :width="600"
          />

        </div>

      </div>
    </div>
  </div>


<!--  <div class="context-second-img1" style="margin-top: 50px;background: white">-->
<!--    <div class="context-second-img1-box1" style="width: 320px">-->
<!--      <p ><i class="el-icon-s-grid"></i> AutophaAtlas Modules</p>-->
<!--    </div>-->
<!--    <LandingHub style="width: 98%;margin-top: 25px"/>-->
<!--  </div>-->
  <el-divider></el-divider>
</div>
</template>

<script>
import SpeciesCharts from '../views/rosecharts.vue';
import WordCloud from "./WordCloud.vue";
import DNABackground from "./DNABackground.vue";
import LandingHub from "./LandingHub.vue";
import GradientImageCard from "../components/GradientImageCard.vue";
export default {
  name: "home",
  components:{
    GradientImageCard,
    LandingHub,
    DNABackground,
    SpeciesCharts,
    WordCloud
  },
  data(){
    return{
      allGeneData:[],
      allgene:[],
      options:[],
      gene:"",
      species:'Homo sapiens',
      isFocused:false
    }
  },
  mounted() {
    // gene 下拉框数据（一次性）
    this.$http.get('http://121.37.88.191:8990/args/homogene')
      .then(res => {
        this.options = res.data || [];
        // 默认选中第一个（防止空框）
        if (this.options.length > 0) {
          this.gene = this.options[0];
        }
      });

    // 默认物种词云
    this.$http.get('http://121.37.88.191:8990/args/Species/Homo sapiens')
      .then(res => {
        this.allGeneData = res.data.slice(0, 150);
      });
  },
  methods: {
    // remoteMethod(query) {
    //   // 如果用户输入内容了，就发请求拿数据，远程搜索模糊查询
    //   if (query !== "") {
    //     this.options = this.allgene.filter((item) => {
    //       // 大于-1说明只要有就行，不论是不是开头也好，中间也好，或者结尾也好
    //       return item.toLowerCase().indexOf(query.toLowerCase()) > -1
    //     })
    //   } else {
    //     this.options = [];
    //   }
    // },
    logfcAndMut(gene) {
      // 根据输入的基因名称查找匹配的基因对象
      gene = this.gene;
      const foundGene = this.allGeneData.find(item => item.gene.toLowerCase() === gene.toLowerCase());

      if (foundGene) {
        // 如果找到了匹配的基因数据，则将其赋值给 selectedGene
        this.selectedGene = {
          name: foundGene.gene,
          Ensembl: foundGene.Ensembl,
          Function: foundGene.Function,
          PMID: foundGene.PMID,
        };
        this.centerDialogVisible = true;
      } else {
        // 如果没有找到匹配的基因数据，则将 selectedGene 置为 null
        this.selectedGene = null;
      }
    },
    SearchGene() {
      if (!this.gene) return;
      this.$router.push({
        path: "/geneDetail",
        query: {
          gene: this.gene,
          species: "Homo sapiens"
        }
      });
    },
    // worldclooudchange(specisees){
    //   this.species = specisees
    //   this.$http.get('http://121.37.88.191:8990/args/Species/'+this.species).then((res) => {
    //     this.allGeneData = res.data.slice(0,150);
    //   })
    // },
  },
}
</script>

<style scoped>
.home{
  position: relative;
  width: 1400px;
  margin: 0 auto;
  background: white;
}
.dashed-div{
  margin-left: 50px;
  /*margin-top: 50px;*/
  margin-right: 50px;
  line-height: 1.7;
}
.dashed-div-species{
  padding: 10px 0 0 10px;
}
.dashed-div-species-direction{
  background:linear-gradient(to right, #ffffff 0%, #ffffff 20%, #f3f9ff);
  width: 480px;
  height: 48px;
  border: 2px solid #f3f9ff;
  border-radius: 10px;
  z-index: 2;
  position: absolute;
  box-shadow: 0 4px 12px rgba(65, 105, 225, 0.15);
}
.summary-table{
  background: linear-gradient(to right, #ffffff 0%, #ffffff 20%, #f3f9ff);
  border: 1px solid #f3f9ff;
  position: relative;
  margin-top: 20px;
  padding: 20px 0 10px 0;
}
.dashed-div-species-direction p{
  color: #35499b;
  line-height: 48px;
  font-size: 20px;
  font-weight: bold;
}
.dashed-div-direction{
  text-align: left;
  font-size: 18px;
  color: #7f7f7f;
}
.dashed-div-welcome{
  position: relative;
  display: flex;
  margin-top: 10px;
  height: 450px;
  padding: 30px 10px 20px 10px;
}
.home-dashed-world-cloud{
  position: relative;
  border-radius: 20px;
  background: linear-gradient(to right, #ffffff 0%, #ffffff 20%, #f3f9ff);
}
.home-dashed-welcome{
  text-align: left;
  position: relative;
  font-size: 18px;
  border-radius: 20px;
  border: 1px solid  #f3f9ff;
  height: 450px;
  min-width: 65%;
  background: linear-gradient(to right, #ffffff 0%, #ffffff 20%, #f3f9ff);
}

.page-dna{
  margin-left: 300px;
  margin-top: 20px;
}

.home-dashed-welcome-select{
  margin-left: 10px;
  margin-top: 3%;
  margin-right: 10px;
  z-index: 2;
}
.search-wrapper {
  display: flex;
  align-items: center;
  gap: 10px;
  margin-top: 15px;
  margin-bottom: 15px;
}

/* 浮动标签整体包裹 */
.floating-label-group {
  position: relative;
  flex: 1;
}

/* el-select 调整高度 */
.home-dashed-welcome-select-div1 {
  width: 100%;
}

.home-dashed-welcome-select-button{
  background: #35499b;
  width: 150px;
  z-index: 999;
}
.home-dashed-welcome-select-button :hover{
  font-weight: bold;
}
/* 聚焦状态下边框和背景变化 */
.home-dashed-welcome-select-div1 ::v-deep(.el-input__inner) {
  height: 50px !important;
  line-height: 50px !important;
  border-radius: 10px;
  border: 2px solid #dcdfe6;
  transition: all 0.25s ease;
}

.home-dashed-welcome-select-div1 ::v-deep(.el-input.is-focus .el-input__inner),
.home-dashed-welcome-select-div1 ::v-deep(.el-input__inner:focus) {
  border-color: #4a90e2; /* 🔹聚焦时颜色变化 */
  box-shadow: 0 0 5px rgba(74, 144, 226, 0.4);
  background-color: #f8fbff;
}

/* 浮动标签样式 */
.floating-label {
  position: absolute;
  left: 12px;
  top: 14px;
  color: #aaa;
  font-size: 14px;
  pointer-events: none;
  transition: all 0.2s ease;
}

/* 当聚焦或有输入内容时，小字上移变小 */
.floating-label.active {
  top: -8px;
  left: 10px;
  font-size: 12px;
  color: #4a90e2;
  background: white;
  padding: 0 4px;
  z-index: 999;
}

.home-dashed-world-cloud-border{
  margin: 10px auto;
  background: linear-gradient(to right, #ffffff 0%, #ffffff 20%, #f3f9ff);
  width: 350px;
  font-size: 18px;
  height: 30px;
  border-radius: 30px;
  border: 1px solid  #f3f9ff;
}
.home-dashed-world-cloud-cloud1{
  margin-top: -10px;
}
.home-dashed-welcome-title{
  font-weight: bold;
  display: flex;
}
.home-dashed-welcome-question{
  font-size: 24px;
  font-weight: bold;
  margin-top: 5px;
}

.choice-box {
  color: #3f3f3f;
  margin-left: 5px;
  margin-right: 5px;
  min-width: 120px;
  height: 30px;
  margin-top: 10px;
  text-align: center;
  font-size: 16px;
  font-weight: bold;
  cursor: pointer;/*鼠标指针样式*/
  margin-bottom: 40px;
  font-style: italic;
}
.choice-box1-down{
  color: #3f3f3f;
  margin-left: 10px;
  margin-right: 10px;
  width: 120px;
  height: 30px;
  text-align: center;
  font-size: 22px;
  font-weight: bold;
  cursor: pointer;/*鼠标指针样式*/
}
.summary-table-choice hr{
  border: none; /* 移除边框 */
  height: 0; /* 设置高度为0 */
  margin: 0; /* 可以去除一些默认的间距 */
  background: transparent; /* 设置背景为透明 */
}

.summary-table-choice {
  display: flex;
  position: relative;
  margin-top: 10px;
  align-items: center; /* 确保所有选项在同一水平线上 */
}

.choice-box {
  display: flex;
  flex-direction: column; /* 让图片和文字垂直排列 */
  align-items: center; /* 水平居中对齐 */
  justify-content: space-between; /* 图片在上，文字在下，中间留白 */
  min-height: 150px; /* 固定最小高度，确保所有选项高度一致 */
  text-align: center; /* 文字居中 */
}

.choice-box :hover{
  color: blue;
}

.choice-box img {
  max-width: 100px;
  max-height: 100px; /* 限制图片最大高度，避免过高导致文字被挤到下方 */
  margin-bottom: auto; /* 图片上方不留空间，下方自动填充 */
}

.choice-box p {
  margin: 10px 0 0 0; /* 去除默认边距，确保文字在底部 */
  width: 100%; /* 文字宽度与容器一致，避免换行错位 */
  /*word-break: break-all; !* 长文字自动换行 *!*/
}
.summary-table-choice-num{
  align-items: center; /* 确保所有选项在同一水平线上 */
}
.context-second{
  margin-top: 40px;
  position: relative;
}
.context-second-img1{
  background: linear-gradient(to right, #ffffff 0%, #ffffff 20%, #f3f9ff);
  border: 1px solid #f3f9ff;
  width: 93.2%;
  margin-left: 3%;

}
.context-second-img1-box1{
  width:300px;
  height: 50px;
  z-index: 2;
  background: linear-gradient(to right, #ffffff 0%, #ffffff 20%, #f3f9ff);
  position: absolute;
  border: 2px solid #f3f9ff;
  border-radius: 10px;
  margin-top: -20px;
  box-shadow: 0 4px 12px rgba(65, 105, 225, 0.15);

}
.context-second-img1-box1 p{
  color: #35499b;
  line-height: 48px;
  font-size: 20px;
  font-weight: bold;
}

.context-second-img1-img1{
  position: relative;
}

.context-second-img1-img1-text{
  width: 90%;
  line-height: 25px;
  margin-left: 2.5%;
  padding: 50px 20px 20px 20px;
  /*border-left: 6px solid #f3f9ff;*/
  font-size: 18px;
  text-align: left;
}
.context-second-img1-img1-text:before{
  content: "";
  overflow: hidden;
  clear: both;

}

/*雪碧图*/
/* 通用雪碧图样式 */
.species-icon {
  width: 100px;
  height: 100px;
  background-image: url("../assets/sample/species1.png");
  background-repeat: no-repeat;
  background-size: 512px 360px; /* 根据你的雪碧图实际尺寸 */
  margin-bottom: 6px;
}

/* 第一行 */
.species-icon.mus     { background-position:   0  10%; }
.species-icon.human   { background-position: 23.85%  18%; }
.species-icon.rat     { background-position: 45%  18%; }
.species-icon.cow     { background-position: 70%  12%; }
.species-icon.dog     { background-position: 0  75%; }

/* 第二行 */
.species-icon.horse   { background-position:  100%  10%; }
.species-icon.monkey  { background-position: 47%  75%; }
.species-icon.cat     { background-position: 25%  75%; }
.species-icon.chimp   { background-position:70%  75%; }
.species-icon.boar    { background-position: 100%  75%; }

/* hover 提示感（可选） */
.choice-box:hover .species-icon {
  filter: brightness(1.15);
}

</style>
