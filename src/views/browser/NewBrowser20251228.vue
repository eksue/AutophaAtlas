<template>
  <!--表格展示页面-->
  <div class="browser">
    <div class="summary"
         v-loading="loadingShow"
         element-loading-text="data loading..."
    >

      <!--      &lt;!&ndash; 新增：编辑开关 &ndash;&gt;-->
      <!--      <div class="edit-switch" style="margin-bottom: 20px; text-align: left;">-->
      <!--        <el-switch-->
      <!--          v-model="isEditMode"-->
      <!--          active-text="编辑模式（可修改并提交）"-->
      <!--          inactive-text="只读模式"-->
      <!--          @change="handleEditModeChange"-->
      <!--          active-color="#673ab7"-->
      <!--        ></el-switch>-->
      <!--      </div>-->
      <!--      在表格上方显示，点击跳转，有All Species / Rat / Mouse / Human-->
      <div class="summary-table-choice" style="display: flex">
        <div class="choice-box" @click="choiceAll" id="choice-p1" ><p></p></div>
        <div class="choice-box-img" @click="choiceMus" id="choice-p2"><p><img src="../../assets/sample/Mus_musculus.jpg"></p></div>
        <div class="choice-box-img" @click="choiceHomo" id="choice-p3"><p><img src="../../assets/sample/Homo_sapiens.jpg"></p></div>
        <div class="choice-box-img" @click="choiceRattus" id="choice-p4"><p><img src="../../assets/sample/Rattus_norvegicus.jpg"></p></div>
        <div class="choice-box-img" @click="choiceBos" id="choice-p5"><p><img src="../../assets/sample/Bos_taurus.jpg"></p></div>
        <div class="choice-box-img" @click="choiceCanis" id="choice-p6"><p><img src="../../assets/sample/Canis_familiaris.jpg"></p></div>
        <div class="choice-box-img" @click="choiceEquus" id="choice-p7"><p><img src="../../assets/sample/Equus_caballus.jpg"></p></div>
        <div class="choice-box-img" @click="choiceMacaca" id="choice-p8"><p><img src="../../assets/sample/Macaca_mulatta.png"></p></div>
        <div class="choice-box-img" @click="choiceFelis" id="choice-p9"><p><img src="../../assets/sample/Felis_catus.jpg"></p></div>
        <div class="choice-box-img" @click="choicePan" id="choice-p10"><p><img src="../../assets/sample/Pan_troglodytes.jpg"></p></div>
        <div class="choice-box-img" @click="choiceSus" id="choice-p11"><p><img src="../../assets/sample/Sus_scrofa.jpg"></p></div>
      </div>
      <div class="summary-table-choice" style="display: flex">
        <div class="choice-box" @click="choiceAll" id="choice-1" ><p>All Species</p></div>
        <div class="choice-box" @click="choiceMus" id="choice-2"><p>Mus musculus</p></div>
        <div class="choice-box" @click="choiceHomo" id="choice-3"><p>Homo sapiens</p></div>
        <div class="choice-box" @click="choiceRattus" id="choice-4"><p>Rattus norvegicus</p></div>
        <div class="choice-box" @click="choiceBos" id="choice-5"><p>Bos taurus</p></div>
        <div class="choice-box" @click="choiceCanis" id="choice-6"><p>Canis familiaris</p></div>
        <div class="choice-box" @click="choiceEquus" id="choice-7"><p>Equus caballus</p></div>
        <div class="choice-box" @click="choiceMacaca" id="choice-8"><p>Macaca mulatta</p></div>
        <div class="choice-box" @click="choiceFelis" id="choice-9"><p>Felis catus</p></div>
        <div class="choice-box" @click="choicePan" id="choice-10"><p>Pan troglodytes</p></div>
        <div class="choice-box" @click="choiceSus" id="choice-11"><p>Sus scrofa</p></div>
      </div>
      <div style="text-align: left;margin-bottom: 60px;"><!--位置--></div>
      <div class="summary-table" >
        <el-table :data="datashow"
                  border
                  stripe
                  style="width: 100%;min-height: 638px"
        >
          <el-table-column
            prop="symbol"
            label="Gene Symbol"
            width="320" v-slot:default="scope">
            <router-link :to="{path:'/listinformation',query: { gene: scope.row.symbol}}" >
              {{scope.row.symbol}}
            </router-link>
          </el-table-column>
          <el-table-column
            prop="ensembl_ID"
            label="Gene ID"
            width="320" v-slot:default="scope">
            <a :href="'https://www.ncbi.nlm.nih.gov/gene/' + scope.row.ensembl_ID" target="_blank" >
              {{ scope.row.ensembl_ID }}
            </a>
          </el-table-column>
          <el-table-column
            prop="species_Evidence"
            label="species Evidence"
            width="320">
          </el-table-column>
          <el-table-column
            prop="mutation_evidence"
            label="Mutation Evidence"
            width="320">
          </el-table-column>
          <el-table-column
            prop="action"
            label="Action"
            v-slot:default="scope"
          >
            <el-button
              type="primary"
              size="small"
              :disabled="!isHuman(scope.row.species_Evidence)"
              @click="moremsg(scope.row.symbol, scope.row.species_Evidence)"
            >
              more
            </el-button>
          </el-table-column>
        </el-table>
        <!--分页组件-->
        <el-pagination
          style="position: relative;margin-top: 30px;margin-bottom: 100px; text-align: center; font-size: 18px"
          background
          layout="prev, pager, next, jumper,total"
          @current-change="page"
          @next-click="nextPage"
          @prev-click="prePage"
          :page-size="pagesize"
          :current-page="currentPage"
          :total="tableDate.length">
        </el-pagination>
        <el-dialog
          :visible.sync="dialogVisible"
          modal="false"
          width="80%"
        >
          <div style="border-style: solid; padding: 30px; border-radius: 20px; margin: 100px">
            <Listcard ref="result" :gene="gene" :basicShow="dialogVisible"></Listcard>
            <div style="text-align: center; margin-top: 20px">
          <span slot="footer" class="dialog-footer" style="position:relative;margin-top: 20px">
            <el-button @click="dialogVisible = false">close</el-button>
          </span>
            </div>
          </div>
        </el-dialog>
      </div>
    </div>
  </div>
</template>

<script>
import Listcard from '../browser/Listcardl.vue'
export default {
  name: "Browser",
  components:{
    Listcard
  },
  data() {
    return {
      modificationType: 'm6A',
      type: 'Writer',
      tableDate:[],//所有表格数据
      pagesize: 10,//每页显示数量
      pageNum: null,//总页数
      currentPage:0,//初始显示
      totalPage: [],
      datashow:[],//当前显示数据，
      // dialogVisible: false,
      id:[],
      allgene:[],//全部脂肪细胞因子
      options:[],
      gene:[],
      allGeneData:[],
      examplesstyle1 : false, //示例1鼠标移入效果
      examplesstyle2 : false, //示例2鼠标移入效果
      loadingShow : false,
      dialogVisible: false,

    }
  },
  created:function (){

    this.loadingShow = true;
    //获取所有基因数据
    setTimeout(() => {
      this.$http.get('http://121.37.88.191:8990/args/all').then((response) => {
        this.tableDate = response.data;
        this.pageNum = Math.ceil(this.tableDate.length / this.pagesize) || 1;
        for (let i = 0; i <= this.pageNum; i++) {
          this.totalPage[i] = this.tableDate.slice(this.pagesize * i, this.pagesize * (i + 1));
        }
        this.datashow = this.totalPage[this.currentPage];
        this.$http.get('http://121.37.88.191:8990/args/homogene').then(res => {
          this.allgene = res.data;
          this.loadingShow = false;
        });
        const selectedDiv = document.querySelector(`#choice-1`);
        selectedDiv.classList.add('selected');
      });
    }, 500); // 1000毫秒 = 1秒钟

    //循环页面

  },
  methods:{

    remoteMethod(query) {
      // 如果用户输入内容了，就发请求拿数据，远程搜索模糊查询
      if (query !== "") {
        this.options = this.allgene.filter((item) => {
          // 大于-1说明只要有就行，不论是不是开头也好，中间也好，或者结尾也好
          return item.toLowerCase().indexOf(query.toLowerCase()) > -1
        })
      } else {
        this.options = [];
      }
    },

    nextPage(){
      if (this.currentPage === this.pageNum -1) return;
      this.datashow = this.totalPage[++this.currentPage];
    },

    prePage(){
      if (this.currentPage === 0) return;
      this.datashow = this .totalPage[--this.currentPage];
    },
    page(i){
      this.currentPage = i;
      this.datashow = this.totalPage[i -1];
    },

    isHuman(species) {
      if (!species) return false;
      // species 可能是字符串或者数组，先处理一下
      let s = species;
      if (Array.isArray(species)) {
        s = species.join(' ');
      } else if (typeof species === 'object') {
        // 如果是对象，尝试取可能的字段（保险处理）
        s = JSON.stringify(species);
      }
      s = String(s).toLowerCase();
      return s.includes('homo sapiens') || s.includes('human');
    },

    // 点击 more 的统一入口，增加非人类的保护
    moremsg(gene, species) {
      if (!this.isHuman(species)) {
        // 使用 Element UI 的 message 提示（如果你没有引入，可改成 alert）
        if (this.$message) {
          this.$message({
            message: 'This action is only allowed for Homo sapiens (human).',
            type: 'warning'
          });
        } else {
          alert('This action is only allowed for Homo sapiens (human).');
        }
        return;
      }

      // 人类则正常跳转
      this.$router.push({
        path: "/geneDetail",
        query: {
          gene: gene,
          species: species
        }
      });
    },


    choiceAll(){
      const speciesDivs = document.querySelectorAll('.choice-box');
      speciesDivs.forEach(div => {
        div.classList.remove('selected');
      });

      const selectedDiv = document.querySelector(`#choice-1`);
      selectedDiv.classList.add('selected');
      console.log('click all species')
      this.loadingShow = true;
      //获取所有基因数据
      setTimeout(() => {
        this.$http.get('http://121.37.88.191:8990/args/all').then((response) => {
          this.tableDate = response.data;
          this.pageNum = Math.ceil(this.tableDate.length / this.pagesize) || 1;
          for (let i = 0; i <= this.pageNum; i++) {
            this.totalPage[i] = this.tableDate.slice(this.pagesize * i, this.pagesize * (i + 1));
          }
          this.datashow = this.totalPage[this.currentPage];
          this.$http.get('http://121.37.88.191:8990/args/homogene').then(res => {
            this.allgene = res.data;
            this.loadingShow = false;
          });
        });
      }, 500); // 1000毫秒 = 1秒钟
    },
    choiceMus(){
      const speciesDivs = document.querySelectorAll('.choice-box');
      speciesDivs.forEach(div => {
        div.classList.remove('selected');
      });

      const selectedDiv = document.querySelector(`#choice-2`);
      selectedDiv.classList.add('selected');
      console.log('click all Rat')
      this.loadingShow = true;
      //获取所有基因数据
      setTimeout(() => {
        this.$http.get('http://121.37.88.191:8990/args/Species/Mus musculus').then((response) => {
          this.tableDate = response.data;
          this.pageNum = Math.ceil(this.tableDate.length / this.pagesize) || 1;
          for (let i = 0; i <= this.pageNum; i++) {
            this.totalPage[i] = this.tableDate.slice(this.pagesize * i, this.pagesize * (i + 1));
          }
          this.datashow = this.totalPage[this.currentPage];
          this.$http.get('http://121.37.88.191:8990/args/Species/Mus musculus').then(res => {
            this.allgene = res.data;
            this.loadingShow = false;
          });
        });
      }, 500); // 1000毫秒 = 1秒钟
    },
    choiceHomo(){
      const speciesDivs = document.querySelectorAll('.choice-box');
      speciesDivs.forEach(div => {
        div.classList.remove('selected');
      });

      const selectedDiv = document.querySelector(`#choice-3`);
      selectedDiv.classList.add('selected');
      console.log('click all Rat')
      this.loadingShow = true;
      //获取所有基因数据
      setTimeout(() => {
        this.$http.get('http://121.37.88.191:8990/args/Species/Homo sapiens').then((response) => {
          this.tableDate = response.data;
          this.pageNum = Math.ceil(this.tableDate.length / this.pagesize) || 1;
          for (let i = 0; i <= this.pageNum; i++) {
            this.totalPage[i] = this.tableDate.slice(this.pagesize * i, this.pagesize * (i + 1));
          }
          this.datashow = this.totalPage[this.currentPage];
          this.$http.get('http://121.37.88.191:8990/args/Species/Homo sapiens').then(res => {
            this.allgene = res.data;
            this.loadingShow = false;
          });
        });
      }, 500); // 1000毫秒 = 1秒钟
    },
    choiceRattus(){
      const speciesDivs = document.querySelectorAll('.choice-box');
      speciesDivs.forEach(div => {
        div.classList.remove('selected');
      });

      const selectedDiv = document.querySelector(`#choice-4`);
      selectedDiv.classList.add('selected');
      console.log('click all Rat')
      this.loadingShow = true;
      //获取所有基因数据
      setTimeout(() => {
        this.$http.get('http://121.37.88.191:8990/args/Species/Rattus norvegicus').then((response) => {
          this.tableDate = response.data;
          this.pageNum = Math.ceil(this.tableDate.length / this.pagesize) || 1;
          for (let i = 0; i <= this.pageNum; i++) {
            this.totalPage[i] = this.tableDate.slice(this.pagesize * i, this.pagesize * (i + 1));
          }
          this.datashow = this.totalPage[this.currentPage];
          this.$http.get('http://121.37.88.191:8990/args/Species/Rattus norvegicus').then(res => {
            this.allgene = res.data;
            this.loadingShow = false;
          });
        });
      }, 500); // 1000毫秒 = 1秒钟
    },
    choiceBos(){
      const speciesDivs = document.querySelectorAll('.choice-box');
      speciesDivs.forEach(div => {
        div.classList.remove('selected');
      });

      const selectedDiv = document.querySelector(`#choice-5`);
      selectedDiv.classList.add('selected');
      console.log('click all Rat')
      this.loadingShow = true;
      //获取所有基因数据
      setTimeout(() => {
        this.$http.get('http://121.37.88.191:8990/args/Species/Bos taurus').then((response) => {
          this.tableDate = response.data;
          this.pageNum = Math.ceil(this.tableDate.length / this.pagesize) || 1;
          for (let i = 0; i <= this.pageNum; i++) {
            this.totalPage[i] = this.tableDate.slice(this.pagesize * i, this.pagesize * (i + 1));
          }
          this.datashow = this.totalPage[this.currentPage];
          this.$http.get('http://121.37.88.191:8990/args/Species/Bos taurus').then(res => {
            this.allgene = res.data;
            this.loadingShow = false;
          });
        });
      }, 500); // 1000毫秒 = 1秒钟
    },
    choiceCanis(){
      const speciesDivs = document.querySelectorAll('.choice-box');
      speciesDivs.forEach(div => {
        div.classList.remove('selected');
      });

      const selectedDiv = document.querySelector(`#choice-6`);
      selectedDiv.classList.add('selected');
      console.log('click all Rat')
      this.loadingShow = true;
      //获取所有基因数据
      setTimeout(() => {
        this.$http.get('http://121.37.88.191:8990/args/Species/Canis familiaris').then((response) => {
          this.tableDate = response.data;
          this.pageNum = Math.ceil(this.tableDate.length / this.pagesize) || 1;
          for (let i = 0; i <= this.pageNum; i++) {
            this.totalPage[i] = this.tableDate.slice(this.pagesize * i, this.pagesize * (i + 1));
          }
          this.datashow = this.totalPage[this.currentPage];
          this.$http.get('http://121.37.88.191:8990/args/Species/Canis familiaris').then(res => {
            this.allgene = res.data;
            this.loadingShow = false;
          });
        });
      }, 500); // 1000毫秒 = 1秒钟
    },
    choiceEquus(){
      const speciesDivs = document.querySelectorAll('.choice-box');
      speciesDivs.forEach(div => {
        div.classList.remove('selected');
      });

      const selectedDiv = document.querySelector(`#choice-7`);
      selectedDiv.classList.add('selected');
      console.log('click all Rat')
      this.loadingShow = true;
      //获取所有基因数据
      setTimeout(() => {
        this.$http.get('http://121.37.88.191:8990/args/Species/Equus caballus').then((response) => {
          this.tableDate = response.data;
          this.pageNum = Math.ceil(this.tableDate.length / this.pagesize) || 1;
          for (let i = 0; i <= this.pageNum; i++) {
            this.totalPage[i] = this.tableDate.slice(this.pagesize * i, this.pagesize * (i + 1));
          }
          this.datashow = this.totalPage[this.currentPage];
          this.$http.get('http://121.37.88.191:8990/args/Species/Equus caballus').then(res => {
            this.allgene = res.data;
            this.loadingShow = false;
          });
        });
      }, 500); // 1000毫秒 = 1秒钟
    },
    choiceMacaca(){
      const speciesDivs = document.querySelectorAll('.choice-box');
      speciesDivs.forEach(div => {
        div.classList.remove('selected');
      });

      const selectedDiv = document.querySelector(`#choice-8`);
      selectedDiv.classList.add('selected');
      console.log('click all Rat')
      this.loadingShow = true;
      //获取所有基因数据
      setTimeout(() => {
        this.$http.get('http://121.37.88.191:8990/args/Species/Macaca mulatta').then((response) => {
          this.tableDate = response.data;
          this.pageNum = Math.ceil(this.tableDate.length / this.pagesize) || 1;
          for (let i = 0; i <= this.pageNum; i++) {
            this.totalPage[i] = this.tableDate.slice(this.pagesize * i, this.pagesize * (i + 1));
          }
          this.datashow = this.totalPage[this.currentPage];
          this.$http.get('http://121.37.88.191:8990/args/Species/Macaca mulatta').then(res => {
            this.allgene = res.data;
            this.loadingShow = false;
          });
        });
      }, 500); // 1000毫秒 = 1秒钟
    },
    choiceFelis(){
      const speciesDivs = document.querySelectorAll('.choice-box');
      speciesDivs.forEach(div => {
        div.classList.remove('selected');
      });

      const selectedDiv = document.querySelector(`#choice-9`);
      selectedDiv.classList.add('selected');
      console.log('click all Rat')
      this.loadingShow = true;
      //获取所有基因数据
      setTimeout(() => {
        this.$http.get('http://121.37.88.191:8990/args/Species/Felis catus').then((response) => {
          this.tableDate = response.data;
          this.pageNum = Math.ceil(this.tableDate.length / this.pagesize) || 1;
          for (let i = 0; i <= this.pageNum; i++) {
            this.totalPage[i] = this.tableDate.slice(this.pagesize * i, this.pagesize * (i + 1));
          }
          this.datashow = this.totalPage[this.currentPage];
          this.$http.get('http://121.37.88.191:8990/args/Species/Felis catus').then(res => {
            this.allgene = res.data;
            this.loadingShow = false;
          });
        });
      }, 500); // 1000毫秒 = 1秒钟
    },
    choicePan(){
      const speciesDivs = document.querySelectorAll('.choice-box');
      speciesDivs.forEach(div => {
        div.classList.remove('selected');
      });

      const selectedDiv = document.querySelector(`#choice-10`);
      selectedDiv.classList.add('selected');
      console.log('click all Rat')
      this.loadingShow = true;
      //获取所有基因数据
      setTimeout(() => {
        this.$http.get('http://121.37.88.191:8990/args/Species/Pan troglodytes').then((response) => {
          this.tableDate = response.data;
          this.pageNum = Math.ceil(this.tableDate.length / this.pagesize) || 1;
          for (let i = 0; i <= this.pageNum; i++) {
            this.totalPage[i] = this.tableDate.slice(this.pagesize * i, this.pagesize * (i + 1));
          }
          this.datashow = this.totalPage[this.currentPage];
          this.$http.get('http://121.37.88.191:8990/args/Species/Pan troglodytes').then(res => {
            this.allgene = res.data;
            this.loadingShow = false;
          });
        });
      }, 500); // 1000毫秒 = 1秒钟
    },
    choiceSus(){
      const speciesDivs = document.querySelectorAll('.choice-box');
      speciesDivs.forEach(div => {
        div.classList.remove('selected');
      });

      const selectedDiv = document.querySelector(`#choice-11`);
      selectedDiv.classList.add('selected');
      console.log('click all Rat')
      this.loadingShow = true;
      //获取所有基因数据
      setTimeout(() => {
        this.$http.get('http://121.37.88.191:8990/args/Species/Sus scrofa').then((response) => {
          this.tableDate = response.data;
          this.pageNum = Math.ceil(this.tableDate.length / this.pagesize) || 1;
          for (let i = 0; i <= this.pageNum; i++) {
            this.totalPage[i] = this.tableDate.slice(this.pagesize * i, this.pagesize * (i + 1));
          }
          this.datashow = this.totalPage[this.currentPage];
          this.$http.get('http://121.37.88.191:8990/args/Species/Sus scrofa').then(res => {
            this.allgene = res.data;
            this.loadingShow = false;
          });
        });
      }, 500); // 1000毫秒 = 1秒钟
    },

  },
}
</script>

<style scoped>
.browser{
  position: relative;
  width: 1400px;
  margin: 0 auto;
  background-color: #ffffff;
}

.choice-box {
  width: 110px;
  margin-left: 5px;
  margin-right: 5px;
  height: 30px;
  text-align: center;
  font-size: 16px;
  font-weight: bold;
  cursor: pointer;
}

.choice-box :hover{
  color: blue;
}
.choice-box-img img{
  max-width: 110px;
  margin-left: 5px;
  margin-right: 5px;
}

.choice-box p{
  color: #7f7f7f;
}

.selected p{
  color: blue;
}

.summary-table a{
  text-decoration: none;
  color: #2f2f2f;
}

a:hover{
  text-decoration: underline;
  color: blue;
}
.summary{
  padding: 10px 0 0 20px;
}

.summary-table{
  margin-top: 20px;
}
</style>
