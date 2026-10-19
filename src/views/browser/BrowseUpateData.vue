<template>
  <!--表格展示页面-->
  <div class="browser">
    <div class="summary"
         v-loading="loadingShow"
         element-loading-text="data loading..."
    >
      <!-- 新增：编辑开关 -->
      <div class="edit-switch" style="margin-bottom: 20px; text-align: left;">
        <el-switch
          v-model="isEditMode"
          active-text="编辑模式（可修改并提交）"
          inactive-text="只读模式"
          @change="handleEditModeChange"
          active-color="#673ab7"
        ></el-switch>
      </div>

      <!-- 物种筛选区域（保持不变） -->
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

      <!-- 表格区域（核心修改） -->
      <div class="summary-table" >
        <el-table :data="datashow"
                  border
                  stripe
                  style="width: 100%;min-height: 638px"
        >
          <!-- 1. 旧Gene Symbol (编辑模式下为禁用输入框) -->
          <el-table-column
            prop="symbol"
            label="旧Gene Symbol"
            width="220"
          >
            <template v-slot:default="scope">
              <div v-if="isEditMode">
                <el-input
                  v-model="scope.row.symbol"
                  disabled
                  placeholder="旧Symbol不可修改"
                  style="width: 100%"
                ></el-input>
              </div>
              <div v-else>
                <router-link :to="{path:'/listinformation',query: { gene: scope.row.symbol}}" >
                  {{scope.row.symbol}}
                </router-link>
              </div>
            </template>
          </el-table-column>

          <!-- 2. 新Gene Symbol (仅在编辑模式下显示) -->
          <el-table-column
            label="新Gene Symbol"
            width="220"
            v-if="isEditMode"
          >
            <template v-slot:default="scope">
              <el-input
                v-model="getEditData(scope.row).newSymbol"
                placeholder="输入新Symbol"
                style="width: 100%"
              ></el-input>
            </template>
          </el-table-column>

          <!-- 3. 旧Ensembl ID (编辑模式下为只读文本) -->
          <el-table-column
            prop="ensembl_ID"
            label="旧Ensembl ID"
            width="220"
          >
            <template v-slot:default="scope">
              <div v-if="!isEditMode">
                <a :href="'https://www.genecards.org/cgi-bin/carddisp.pl?gene=' + scope.row.ensembl_ID" target="_blank" >
                  {{ scope.row.ensembl_ID }}
                </a>
              </div>
              <div v-else>
                <span>{{ scope.row.ensembl_ID }}</span>
              </div>
            </template>
          </el-table-column>

          <!-- 4. 新Ensembl ID (仅在编辑模式下显示) -->
          <el-table-column
            label="新Ensembl ID"
            width="220"
            v-if="isEditMode"
          >
            <template v-slot:default="scope">
              <el-input
                v-model="getEditData(scope.row).newEnsemblId"
                placeholder="输入新Ensembl ID"
                style="width: 100%"
              ></el-input>
            </template>
          </el-table-column>

          <!-- 5. Species Evidence (可修改) -->
          <el-table-column
            prop="species_Evidence"
            label="Species Evidence"
            width="220"
          >
            <template v-slot:default="scope">
              <el-input
                v-model="scope.row.species_Evidence"
                :disabled="!isEditMode"
                placeholder="输入物种证据"
                style="width: 100%"
              ></el-input>
            </template>
          </el-table-column>

          <!-- 6. Mutation Evidence (保持不变) -->
          <el-table-column
            prop="mutation_evidence"
            label="Mutation Evidence"
            width="220"
          ></el-table-column>

          <!-- 7. 操作列 (新增提交按钮) -->
          <el-table-column
            label="Action"
            width="220"
          >
            <template v-slot:default="scope">
<!--              <el-button-->
<!--                type="primary"-->
<!--                size="small"-->
<!--                class="detail-button"-->
<!--                @click="moremsg(scope.row.symbol)"-->
<!--                style="margin-right: 8px"-->
<!--              >-->
<!--                more-->
<!--              </el-button>-->

              <el-button
                type="success"
                size="small"
                @click="submitEdit(scope.row)"
                v-if="isEditMode"
              >
                提交修改
              </el-button>
            </template>
          </el-table-column>
        </el-table>

        <!-- 分页组件（保持不变） -->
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
        >
        </el-pagination>

        <!-- 详情弹窗（保持不变） -->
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
  name: "BrowseUpateData",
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
      dialogVisible: false,
      id:[],
      allgene:[],//全部脂肪细胞因子
      options:[],
      gene:[],
      allGeneData:[],
      examplesstyle1 : false,
      examplesstyle2 : false,
      loadingShow : false,

      // 新增：编辑模式相关
      isEditMode: false, // 编辑开关状态
      editData: {} // 存储每行的临时修改值：key=旧Symbol，value={newSymbol, newEnsemblId}
    }
  },
  created:function (){
    this.loadingShow = true;
    //获取所有基因数据
    setTimeout(() => {
      this.$http.get('http://121.37.88.191:8990/args/all').then((response) => {
        this.tableDate = response.data;
        this.initPageData(); // 调用分页初始化方法
        this.$http.get('http://121.37.88.191:8990/args/homogene').then(res => {
          this.allgene = res.data;
          this.loadingShow = false;
        });
        const selectedDiv = document.querySelector(`#choice-1`);
        selectedDiv.classList.add('selected');
      });
    }, 500);
  },
  methods:{
    // 新增：初始化分页数据（用于复用）
    initPageData() {
      this.pageNum = Math.ceil(this.tableDate.length / this.pagesize) || 1;
      this.totalPage = []; // 重置分页数组
      for (let i = 0; i <= this.pageNum; i++) {
        this.totalPage[i] = this.tableDate.slice(this.pagesize * i, this.pagesize * (i + 1));
      }
      this.datashow = this.totalPage[this.currentPage];
    },

    // 新增：获取当前行的临时编辑数据
    getEditData(row) {
      const key = row.symbol; // 用旧Symbol作为唯一标识
      if (!this.editData[key]) {
        // 初始化临时数据，默认为旧值
        this.$set(this.editData, key, {
          newSymbol: row.symbol,
          newEnsemblId: row.ensembl_ID
        });
      }
      return this.editData[key];
    },

    // 新增：编辑模式切换事件
    handleEditModeChange() {
      if (!this.isEditMode) {
        // 关闭编辑模式时，清空临时数据
        this.editData = {};
      }
    },

    // 新增：分页切换时关闭编辑模式
    handlePageChange() {
      this.isEditMode = false;
      this.editData = {};
    },

    // 新增：提交修改
    submitEdit(row) {
      const editInfo = this.getEditData(row);
      // 简单校验
      if (!editInfo.newSymbol || !editInfo.newEnsemblId || !row.species_Evidence) {
        this.$message.warning('新Symbol、新Ensembl ID和Species Evidence不能为空！');
        return;
      }

      this.loadingShow = true;
      // 调用后端更新接口
      this.$http.post('http://121.37.88.191:8990/args/updateGene', {
        oldSymbol: row.symbol,
        speciesEvidence: row.species_Evidence,
        newSymbol: editInfo.newSymbol,
        newEnsemblId: editInfo.newEnsemblId
      }).then(res => {
        this.$message.success(res.data);
        // 刷新数据
        this.$http.get('http://121.37.88.191:8990/args/all').then(response => {
          this.tableDate = response.data;
          this.initPageData();
          this.loadingShow = false;
          // 成功后关闭编辑模式
          this.isEditMode = false;
          this.editData = {};
        });
      }).catch(err => {
        this.loadingShow = false;
        this.$message.error(err.response && err.response.data || '修改失败，请重试！');
      });
    },

    // 原有方法：远程搜索
    remoteMethod(query) {
      if (query !== "") {
        this.options = this.allgene.filter((item) => {
          return item.toLowerCase().indexOf(query.toLowerCase()) > -1
        });
      } else {
        this.options = [];
      }
    },

    // 原有方法：分页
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
      this.isEditMode = false;
      this.editData = {};
    },

    // 原有方法：more详情
    moremsg(gene) {
      this.gene = gene;
      this.dialogVisible = true;
      this.$nextTick(() => {
        this.$refs.result.getrnadata(this.gene);
      });
      console.log(this.gene);
      this.$http.get("http://121.37.88.191:8990/args/browser/" + this.gene);
    },

    // 原有方法：物种筛选（已添加关闭编辑模式逻辑）
    choiceAll(){
      this.isEditMode = false;
      const speciesDivs = document.querySelectorAll('.choice-box');
      speciesDivs.forEach(div => {
        div.classList.remove('selected');
      });
      const selectedDiv = document.querySelector(`#choice-1`);
      selectedDiv.classList.add('selected');
      this.loadingShow = true;
      setTimeout(() => {
        this.$http.get('http://121.37.88.191:8990/args/all').then((response) => {
          this.tableDate = response.data;
          this.initPageData();
          this.$http.get('http://121.37.88.191:8990/args/homogene').then(res => {
            this.allgene = res.data;
            this.loadingShow = false;
          });
        });
      }, 500);
    },
    choiceMus(){
      this.isEditMode = false;
      const speciesDivs = document.querySelectorAll('.choice-box');
      speciesDivs.forEach(div => {
        div.classList.remove('selected');
      });
      const selectedDiv = document.querySelector(`#choice-2`);
      selectedDiv.classList.add('selected');
      this.loadingShow = true;
      setTimeout(() => {
        this.$http.get('http://121.37.88.191:8990/args/Species/Mus musculus').then((response) => {
          this.tableDate = response.data;
          this.initPageData();
          this.$http.get('http://121.37.88.191:8990/args/Species/Mus musculus').then(res => {
            this.allgene = res.data;
            this.loadingShow = false;
          });
        });
      }, 500);
    },
    choiceHomo(){
      this.isEditMode = false;
      const speciesDivs = document.querySelectorAll('.choice-box');
      speciesDivs.forEach(div => {
        div.classList.remove('selected');
      });
      const selectedDiv = document.querySelector(`#choice-3`);
      selectedDiv.classList.add('selected');
      this.loadingShow = true;
      setTimeout(() => {
        this.$http.get('http://121.37.88.191:8990/args/Species/Homo sapiens').then((response) => {
          this.tableDate = response.data;
          this.initPageData();
          this.$http.get('http://121.37.88.191:8990/args/Species/Homo sapiens').then(res => {
            this.allgene = res.data;
            this.loadingShow = false;
          });
        });
      }, 500);
    },
    choiceRattus(){
      this.isEditMode = false;
      const speciesDivs = document.querySelectorAll('.choice-box');
      speciesDivs.forEach(div => {
        div.classList.remove('selected');
      });
      const selectedDiv = document.querySelector(`#choice-4`);
      selectedDiv.classList.add('selected');
      this.loadingShow = true;
      setTimeout(() => {
        this.$http.get('http://121.37.88.191:8990/args/Species/Rattus norvegicus').then((response) => {
          this.tableDate = response.data;
          this.initPageData();
          this.$http.get('http://121.37.88.191:8990/args/Species/Rattus norvegicus').then(res => {
            this.allgene = res.data;
            this.loadingShow = false;
          });
        });
      }, 500);
    },
    choiceBos(){
      this.isEditMode = false;
      const speciesDivs = document.querySelectorAll('.choice-box');
      speciesDivs.forEach(div => {
        div.classList.remove('selected');
      });
      const selectedDiv = document.querySelector(`#choice-5`);
      selectedDiv.classList.add('selected');
      this.loadingShow = true;
      setTimeout(() => {
        this.$http.get('http://121.37.88.191:8990/args/Species/Bos taurus').then((response) => {
          this.tableDate = response.data;
          this.initPageData();
          this.$http.get('http://121.37.88.191:8990/args/Species/Bos taurus').then(res => {
            this.allgene = res.data;
            this.loadingShow = false;
          });
        });
      }, 500);
    },
    choiceCanis(){
      this.isEditMode = false;
      const speciesDivs = document.querySelectorAll('.choice-box');
      speciesDivs.forEach(div => {
        div.classList.remove('selected');
      });
      const selectedDiv = document.querySelector(`#choice-6`);
      selectedDiv.classList.add('selected');
      this.loadingShow = true;
      setTimeout(() => {
        this.$http.get('http://121.37.88.191:8990/args/Species/Canis familiaris').then((response) => {
          this.tableDate = response.data;
          this.initPageData();
          this.$http.get('http://121.37.88.191:8990/args/Species/Canis familiaris').then(res => {
            this.allgene = res.data;
            this.loadingShow = false;
          });
        });
      }, 500);
    },
    choiceEquus(){
      this.isEditMode = false;
      const speciesDivs = document.querySelectorAll('.choice-box');
      speciesDivs.forEach(div => {
        div.classList.remove('selected');
      });
      const selectedDiv = document.querySelector(`#choice-7`);
      selectedDiv.classList.add('selected');
      this.loadingShow = true;
      setTimeout(() => {
        this.$http.get('http://121.37.88.191:8990/args/Species/Equus caballus').then((response) => {
          this.tableDate = response.data;
          this.initPageData();
          this.$http.get('http://121.37.88.191:8990/args/Species/Equus caballus').then(res => {
            this.allgene = res.data;
            this.loadingShow = false;
          });
        });
      }, 500);
    },
    choiceMacaca(){
      this.isEditMode = false;
      const speciesDivs = document.querySelectorAll('.choice-box');
      speciesDivs.forEach(div => {
        div.classList.remove('selected');
      });
      const selectedDiv = document.querySelector(`#choice-8`);
      selectedDiv.classList.add('selected');
      this.loadingShow = true;
      setTimeout(() => {
        this.$http.get('http://121.37.88.191:8990/args/Species/Macaca mulatta').then((response) => {
          this.tableDate = response.data;
          this.initPageData();
          this.$http.get('http://121.37.88.191:8990/args/Species/Macaca mulatta').then(res => {
            this.allgene = res.data;
            this.loadingShow = false;
          });
        });
      }, 500);
    },
    choiceFelis(){
      this.isEditMode = false;
      const speciesDivs = document.querySelectorAll('.choice-box');
      speciesDivs.forEach(div => {
        div.classList.remove('selected');
      });
      const selectedDiv = document.querySelector(`#choice-9`);
      selectedDiv.classList.add('selected');
      this.loadingShow = true;
      setTimeout(() => {
        this.$http.get('http://121.37.88.191:8990/args/Species/Felis catus').then((response) => {
          this.tableDate = response.data;
          this.initPageData();
          this.$http.get('http://121.37.88.191:8990/args/Species/Felis catus').then(res => {
            this.allgene = res.data;
            this.loadingShow = false;
          });
        });
      }, 500);
    },
    choicePan(){
      this.isEditMode = false;
      const speciesDivs = document.querySelectorAll('.choice-box');
      speciesDivs.forEach(div => {
        div.classList.remove('selected');
      });
      const selectedDiv = document.querySelector(`#choice-10`);
      selectedDiv.classList.add('selected');
      this.loadingShow = true;
      setTimeout(() => {
        this.$http.get('http://121.37.88.191:8990/args/Species/Pan troglodytes').then((response) => {
          this.tableDate = response.data;
          this.initPageData();
          this.$http.get('http://121.37.88.191:8990/args/Species/Pan troglodytes').then(res => {
            this.allgene = res.data;
            this.loadingShow = false;
          });
        });
      }, 500);
    },
    choiceSus(){
      this.isEditMode = false;
      const speciesDivs = document.querySelectorAll('.choice-box');
      speciesDivs.forEach(div => {
        div.classList.remove('selected');
      });
      const selectedDiv = document.querySelector(`#choice-11`);
      selectedDiv.classList.add('selected');
      this.loadingShow = true;
      setTimeout(() => {
        this.$http.get('http://121.37.88.191:8990/args/Species/Sus scrofa').then((response) => {
          this.tableDate = response.data;
          this.initPageData();
          this.$http.get('http://121.37.88.191:8990/args/Species/Sus scrofa').then(res => {
            this.allgene = res.data;
            this.loadingShow = false;
          });
        });
      }, 500);
    }
  },
}
</script>

<style scoped>
/* 原有样式不变 */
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
.choice-box-img img{
  max-width: 110px;
  margin-left: 5px;
  margin-right: 5px;
}
.choice-box p{
  color: #7f7f7f;
}
.selected p{
  color: purple;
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
  margin-top: 20px;
}
.summary-table{
  margin-top: 20px;
}

/* 新增：编辑开关和输入框样式 */
.edit-switch {
  font-size: 16px;
  color: #333;
}
.el-input {
  --el-input-height: 32px;
}
</style>
