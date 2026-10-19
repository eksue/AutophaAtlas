import Vue from 'vue'
import Router from 'vue-router'

Vue.use(Router)

export default new Router({
  scrollBehavior(to, from, savedPosition) {
    // 浏览器前进 / 后退
    if (savedPosition) {
      return savedPosition
    }
    // 普通路由跳转，回到顶部
    return { x: 0, y: 0 }
  },
  routes: [
    {
      path: '/',
      redirect:'/home'
    },
    {
      path:'/home',
      name:'home',
      component:() =>import('../views/home.vue')
    },
    {
      path:'/genedata', name:'Browser', component:() =>import('../views/browser/Browser.vue')


    },
    {
      path:'/lowerCodeTools' ,name:'lowerCodeTools',component:()=>import('../views/tools/UpdateGene.vue'),

    },
    {
      path: '/anaLoading' , name:'anaLoading' , component:()=>import('../views/analysis/analysisIndex.vue')
    },
    {
      path:'/analysis', name:'analysis', component:()=>import('../views/analysis/MainAnalysis.vue'),
      children:[
        {
          path:'basic', name:'basic', component:()=>import('../views/analysis/Analysis.vue')
        },
        {
          path:'immune', name:'immune', component:()=>import('../views/analysis/immume/immume.vue')
        },
        {
          path:'drug', name:'drug', component:()=>import('../views/analysis/drug/drug.vue')
        }
      ]
    },
    {
      path:'/drugIndex' , name:'drugScore',component:()=>import('../views/Drug/DrugIndex.vue')
    },
    {
      path:'/help' , name:'help' , component:()=>import('../views/help/help.vue')
    },
    {
      path:'/evolution' , name:'evolution' ,component:()=>import('../views/evolution/evolutionIndex.vue')
    },
    {
      path:'/Contact', name:'Contact', component:()=>import('../views/Contact.vue')
    },
    {
      path:'/geneDetail' , name : 'GeneDetail', component:()=>import('../views/GeneDetail/GeneDetail.vue')
    },
    {
      path:'/network' , name : 'Network' , component:()=>import('../views/network/networkIndex.vue')
    },
    {
      path:'/MolecularOverview' , name: 'MolecularOverview' , component:()=>import('../views/MolecularOverview/Mainmolercular.vue')
    },
    {
      path:'/SampleEvolution' , name: 'SampleEvolution' , component:()=>import('../views/evolution/SampleEvolution.vue')
    }
  ]
})
