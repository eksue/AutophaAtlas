<template>
  <el-select
    v-model="innerValue"
    filterable
    default-first-option
    placeholder="请选择或输入基因名（如 ABL1）"
    style="width: 300px"
    :loading="loading"
  >
    <el-option
      v-for="g in geneOptions"
      :key="g"
      :label="g"
      :value="g"
    />
  </el-select>
</template>

<script>
import axios from 'axios'

export default {
  name: 'GeneSelect',
  props: {
    value: {
      type: String,
      default: ''
    },
    /**
     * all       -> 接口获取全部基因
     * drugbank  -> 使用内置 drugbank gene 列表
     */
    mode: {
      type: String,
      default: 'all'
    }
  },
  data () {
    return {
      geneOptions: [],
      loading: false,

      // DrugBank 基因列表（写死）
      drugbankGenes: [
        'ABL1','ABL2','AKT2','AKT3','APOL1','APP','ARF6','AURKA','BAD',
        'BCL2L1','BECN1','BIRC5','CAMP','CAPN1','CAPNS1','CAT','CCND1',
        'CHEK1','CHUK','COX5A','CTNNB1','CTSL','CXCL12','CYB5A','DAP',
        'DAPK3','EEF2','EPHB2','ERN1','FAS','FN1','GAA','GABBR2','GPR18',
        'HDAC6','HGS','HSF1','HSP90AA1','HSPG2','HTR2B','IKBKB','IL2',
        'ITGB4','ITPR1','KDR','LEPR','MAP2K1','MAP2K2','MAPK14','MAPT',
        'MDM2','MET','MMP10','MTOR','NOD2','NOS1','NOS2','NOS3','PDK1',
        'PDK2','PDK4','PIK3C3','PIK3CA','PIK3CB','PIK3R2','PIP4K2B',
        'PIP4K2C','PKM','PLD1','PLD2','PLG','PLK2','PRKD1','PRKDC',
        'PSAP','PTEN','PTGER2','RAB11A','S100A8','S100A9','SDHB','SIK2',
        'SIRT1','SIRT2','SMAD2','SMPD1','SOD2','STK38','TAB2','TACR2',
        'TBK1','TGFB1','TNF','TNFRSF10B','TP73','TRIM13','TUFM','ULK1',
        'ULK2','ULK3','VCP','XPO1','YWHAQ'
      ]
    }
  },
  computed: {
    innerValue: {
      get () {
        return this.value
      },
      set (v) {
        // 统一转为大写，避免大小写不一致
        this.$emit('input', v ? v.toUpperCase() : v)
      }
    }
  },
  watch: {
    // mode 变化时自动切换数据源
    mode: {
      immediate: true,
      handler () {
        this.initOptions()
      }
    }
  },
  methods: {
    async initOptions () {
      if (this.mode === 'drugbank') {
        // 直接使用内置列表
        this.geneOptions = [...this.drugbankGenes]
        return
      }

      // 默认：all → 接口获取
      await this.fetchGenes()
    },

    async fetchGenes () {
      this.loading = true
      try {
        const res = await axios.get(
          'http://121.37.88.191:8990/args/homogene'
        )
        // 期望接口返回 ["ABL1", "BECN1", ...]
        this.geneOptions = Array.isArray(res.data) ? res.data : []
      } catch (e) {
        console.error('Failed to load gene list:', e)
        this.geneOptions = []
      } finally {
        this.loading = false
      }
    }
  }
}
</script>
