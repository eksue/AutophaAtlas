<template>
  <div>
    <div style="margin: 20px;">
      <el-form :inline="true" class="demo-form-inline">
        <!--longivity gene-->
<!--        <el-form-item label="Gene" v-show="!allGene">-->
        <span style="font-size: 16px">Gene:&nbsp&nbsp</span>
        <gene-select v-model="gene" />

<!--        <el-select-->
<!--            v-model="gene"-->
<!--            filterable-->
<!--            remote-->
<!--            placeholder="please enter gene symbol"-->
<!--            :remote-method="remoteMethod"-->
<!--            :loading="loading">-->
<!--            &lt;!&ndash; remote-method封装好的钩子函数。当用户在输入框中输入内容的时候，会触发这个函数的执行，-->
<!--            把输入框对应的值作为参数带给回调函数，loading的意思就是远程搜索的时候等待的时间，即：加载中&ndash;&gt;-->
<!--            <el-option-->
<!--              v-for="option in options"-->
<!--              :label="option"-->
<!--              :value="option"-->
<!--              :key="option">-->
<!--            </el-option>-->
<!--          </el-select>-->

        <el-button type="primary" @click="getimmucellPic">Click</el-button>
      </el-form>
    </div>

    <hr>

    <el-empty description="Wait For Your Click" v-show="!show" style="height: 600px"></el-empty>

    <div v-loading="loading" v-show="show"  style="display: flex;top:-10%">
      <div class="checkpoint-left" style="  margin-left: 15%;position: relative; padding: 10px;width: 58%;height: 100%;margin-bottom: 50px;background-color: #ffffff;">
        <!--免疫检查点图片图片-->
        <el-image
          style=" width: 120%"
          :src="'data:image/png/;base64,' + png64"
          fit="contain">
        </el-image>

        <el-button type="primary" round @click="downloadDiffImg">Download</el-button>
      </div>

<!--      <div class="checkpoint-right" style=" position: relative; margin-left: 8%; margin-top: 22PX;padding: 10px;margin-bottom: 50px;width: 40%; background-color: #ffffff;">-->
<!--        &lt;!&ndash;拿到checkpoint数据&ndash;&gt;-->
<!--        <span style="font-weight: bold;font-size: 15px"> Correlation with cell </span>-->
<!--        <el-table-->
<!--          :stripe="true"-->
<!--          :data="cell"-->
<!--          height="500"-->
<!--          border-->
<!--          style="width: 100%;height: 85%;top: 20px">-->
<!--          <el-table-column-->
<!--            prop="gene"-->
<!--            label="gene">-->
<!--          </el-table-column>-->
<!--          <el-table-column-->
<!--            prop="cancer"-->
<!--            label="cancer">-->
<!--          </el-table-column>-->
<!--          <el-table-column-->
<!--            prop="cell"-->
<!--            label="cell">-->
<!--          </el-table-column>-->
<!--          <el-table-column-->
<!--            prop="cor"-->
<!--            label="cor">-->
<!--          </el-table-column>-->
<!--          <el-table-column-->
<!--            prop="sig"-->
<!--            label="sig">-->
<!--          </el-table-column>-->

<!--        </el-table>-->

<!--        <el-button type="primary" round @click="downloadDiffDataData" style="position: relative;margin-top: 7%">Download</el-button>-->
<!--      </div>-->


    </div>

  </div>
</template>

<script>
import jsPDF from "jspdf";
import GeneSelect from "../../GeneSelect.vue";

export default {
  name: "immucell",
  components: {GeneSelect},
  data() {
    return{
      png64:"",
      show: false,
      allGenes: [],
      options: [],
      cell:[],
      // gene and cancer
      gene: 'ABHD5',
      loading: false,
      allGene: false,
    }

  },
  methods:{
    //模糊搜索
    remoteMethod(query) {
      // 如果用户输入内容了，就发请求拿数据，远程搜索模糊查询
      if (query !== "") {
        this.options = this.allGenes.filter((item) => {
          // 大于-1说明只要有就行，不论是不是开头也好，中间也好，或者结尾也好
          return item.toLowerCase().indexOf(query.toLowerCase()) > -1
        })
      } else {
        this.options = [];
      }
    },
    //获取免疫检查点图
    getimmucellPic() {
      this.show = true;
      this.loading = true;
      this.png64 = "";
      Promise.all([
        this.$http.get("http://121.37.88.191:8989/r/immu/immucell/" + this.gene),
        this.$http.get("http://121.37.88.191:8989/data/cell/" + this.gene)
      ]).then(([imgRes, dataRes]) => {
        this.png64 = imgRes.data;
        this.cell = dataRes.data;
        // 将 loading 设置为 false
        this.loading = false;
      });
    },
    downloadDiffImg(){
      let doc = new jsPDF({
        orientation: 'landscape', // 设置页面横向显示
        unit: 'px', // 使用像素作为单位
        format: [2572, 1715] // 设置页面尺寸 下载时1200/2100（png图片大小）比例正好
      });

      // 将图片插入到 PDF 文档中
      // 这里的 0, 0 表示图片在 PDF 文档的位置，根据需要进行调整
      doc.addImage('data:image/png;base64,' + this.png64, 'PNG', 0, 0);

      // 保存 PDF 文件
      let filename = this.gene + '_immucell_image.pdf';
      doc.save(filename);
    },
    //将表格内内容下载下来
    downloadDiffDataData(){
      let headerRow = ['Gene', 'Cancer', 'Immucell', 'Cor', 'Sig'];
      //将csv表格内内容格式化
      // let csvContent = headerRow.join(",") + "\n" // 添加标题行
      //   + this.checkpoint.map(row => Object.values(row).join(",")).join("\n");
      let csvContent = headerRow.join(",") + "\n"; // 添加标题行

      // 生成数据行
      let csvData = this.cell.map(row => {
        // 过滤掉 id 属性，只取需要的属性值
        let { id, ...rowData } = row;
        return Object.values(rowData).join(",");
      });

      csvContent += csvData.join("\n");

      let blob = new Blob([csvContent], { type: 'text/csv;charset=utf-8;' });
      // 创建下载链接
      let link = document.createElement("a");
      let filename = this.gene+'_immucell.csv'
      if (link.download !== undefined) {
        let url = URL.createObjectURL(blob);
        link.setAttribute("href", url);
        link.setAttribute("download", filename);
        link.style.visibility = 'hidden';
        document.body.appendChild(link);
        link.click();
        document.body.removeChild(link);
      }
    }
  },
  mounted() {
    this.$http.get("http://121.37.88.191:8990/args/homogene").then(res => {
      this.allGenes = res.data;
    });
  }
}
</script>

<style scoped>

</style>
