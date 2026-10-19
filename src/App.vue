<template>
  <div id="app">
    <div class="app-container">
      <!--背景图以及背景图上显示的文字-->
<!--      <div class="app-backimg">-->
<!--        <div class="app-backing-img">-->
<!--          <div style="background-color: rgba(240,233,243,0.8)">-->
<!--            <span style="color: #685d6c;font-size: 26px;line-height: 4;font-weight: bold;">Autophagy Pathways Across Species Evolutionary Landscape Database </span>-->
<!--          </div>-->
<!--        </div>-->
<!--        &lt;!&ndash;菜单栏&ndash;&gt;-->
<!--      </div>-->
      <el-container class="flex-container">
        <DNABackground1102 style="margin-left: -64%;margin-top: 20px"/>
        <DNABackground1102 style="margin-left: 34%"/>


        <div class="da-wrap">
              <div class="item1">
                <router-link to="/home" class="flex-content">
                  <div class="menu">
                    <span> Home</span>
                  </div>
                </router-link>
              </div>

              <div class="item1">
                <router-link to="/genedata">
                <div class="menu">
                  <span> Browser</span>
                </div>

                </router-link>
              </div>



<!--              <div class="item2">-->
<!--                <router-link to="/immume" >-->
<!--                  <div class="menu">-->
<!--                    <span> Autophagy in Human Diseases</span>-->
<!--                  </div>-->
<!--                </router-link>-->
<!--              </div>-->
              <div class="item2">
                <router-link to="/anaLoading" class="flex-content">
                  <div class="menu">
                    <span> Molecular Landscape</span>
                    <!--                    Evloution-->
<!--                    打包analysis tools（三个部分）-->
<!--                    临床应用-->
                  </div>
                </router-link>
              </div>
              <div class="item1">
                <router-link to="/drugIndex" class="flex-content">
                  <div class="menu">
                    <span> Drug</span>
<!--                    Evloution-->
                  </div>
                </router-link>
              </div>


              <div class="item1">
                <router-link to="/evolution">
                  <div class="menu">
                    <span class="flex-content"> Evolution </span>
<!--                    Drug-->
<!--                    进化分析-->
                  </div>
                </router-link>
              </div>

          <div class="item1">
            <router-link to="/network">
              <div class="menu">
                <span class="flex-content"> Network </span>
                <!--                    Drug-->
                <!--                    进化分析-->
              </div>
            </router-link>
          </div>

              <div class="item1">
                <router-link to="/help" class="flex-content">
                  <div class="menu">
                    <span>Help</span>
                  </div>
                </router-link>
              </div>

              <div class="item1">
                <div class="menu" style="width: 150px"  @click="sendEmail"  >
                  <span  style="font-size: 18px"><i class="el-icon-message "></i> Contact us</span>
                </div>
              </div>
            </div>
      </el-container>
    </div>
    <div class="app-route">
      <router-view></router-view>
      <MyFooter></MyFooter>
    </div>


  </div>
</template>

<script>
import MyFooter from './views/footer.vue'
import DNABackground from "./views/DNABackground.vue";
import DNABackground1102 from "./views/DNABackground1102.vue";
export default {
  name: 'App',
  components:{
    DNABackground1102,
    DNABackground,
    MyFooter,
  },

  methods:{
    sendEmail() {
      // 定义邮件的基本信息
      const email = "tmliang@njnu.edu.cn"; // 收件人邮箱
      const subject = "About AutophaAtlas"; // 邮件主题
      // const body = ""; // 邮件正文

      // 构建mailto链接
      // 跳转到邮件客户端
      window.location.href = `mailto:${email}?subject=${encodeURIComponent(subject)}`;
    },
  }
}
</script>

<style>
#app {
  font-family: 'Avenir', Helvetica, Arial, sans-serif;
  -webkit-font-smoothing: antialiased;
  -moz-osx-font-smoothing: grayscale;
  position: relative;
  min-height:100vh ;
  height: 100%;
  text-align: center;
  color: #2c3e50;
  background-color: #f4f5f8;
}

::-webkit-scrollbar {
  display: none;}

body, div, dl, dt, dd, ul, ol, li, h1, h2, h3, h4, h5, h6, pre, form, fieldset, legend, input, textarea, button, p, blockquote, th, td
{margin: 0;}
body{text-align: center;font-family: Helvetica Neue,Helvetica,Arial,Microsoft Yahei,Hiragino Sans GB,Heiti SC,WenQuanYi Micro Hei,sans-serif;}
li{ list-style: none;}
img{border: none;}
.app-container{
  position: sticky;
  top:0;
  z-index: 9999;
  width: 1400px;
  margin: 0 auto;
  background: #ffffff;
}
.app-route{
  position: relative;
  margin: 0 auto;
}




/*导航栏背景*/
.da-wrap{
  display: flex;
  justify-content: center; /* 水平居中 */
  left: 0;
  width: 100%;
  font-size: 20px;
  background: linear-gradient(to right, #35499b 0%, #232f6b 40%, #2a397c 95%,#35499b);
}
.da-wrap a{
  text-decoration: none;
  color: #e1e1e1
}
.item1{
  width: 130px;
  color: #e1e1e1;
}
.item2{
  width: 300px;
  color: #e1e1e1;
}
.menu{
  width: 100%;
  height: 60px;
  line-height: 60px;
  text-align: center;
  position: relative;
  overflow: hidden;
  border-top-left-radius: 3px;
  border-top-right-radius: 3px;
  font-weight: bold;
  font-size: 20px;
}
.router-link-active div{
  overflow: visible;
  background-color: #ffffff;
  color: #232a2f;
  z-index: 999;
  cursor: pointer;
}
.menu:hover{
  overflow: visible;
  background: linear-gradient(to right,#ffffff, #fbfbff);
  color: rgb(100, 88, 59);
  z-index: 999;
  cursor: pointer;
  font-size: 21px;
  line-height: 58px;

}
.flex-container {
  flex: 1; /* 使 el-container 占据剩余的空间 */
  display: flex;
  flex-direction: column;
  position: relative;
  overflow: hidden;
}

/*一些下拉菜单的样式*/
.drop{
  background: #ffffff;
  color: #3a3838;
  text-align: center;
  width: 100%;
  height: 45px;
  line-height: 45px;
  overflow: hidden;
}
.drop:hover{
  background: #e1e1e1;
  cursor: pointer;
}
.drop:active{
  background: #e1e1e1;
  overflow: hidden;
}


</style>
