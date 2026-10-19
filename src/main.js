// The Vue build version to load with the `import` command
// (runtime-only or standalone) has been set in webpack.base.conf with an alias.
import Vue from 'vue'
import App from './App'
import router from './router'
import 'element-ui/lib/theme-chalk/index.css'
import ElementUI from 'element-ui'
import axios from 'axios'
import api_  from './api'
import *as echarts from 'echarts'
import locale from 'element-ui/lib/locale/lang/en'


Vue.config.productionTip = false
Vue.use(ElementUI,{locale})
Vue.prototype.$http= axios
Vue.prototype.api=api_
axios.defaults.baseURL = api_.baseURL
Vue.prototype.$echarts = echarts

/* eslint-disable no-new */
new Vue({
  el: '#app',
  render: h => h(App),
  router,
  components: { App },
  template: '<App/>'
})
