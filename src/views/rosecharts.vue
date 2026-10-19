<template>
<div id="SpeciesCharts" style="width: 700px;height: 500px"></div>
</template>

<script>
import * as echarts from 'echarts';


export default {
  name: "rosecharts",
  data() {
    return {
      chartData: {}
    };
  },
  mounted() {
    this.initChart();
  },
  methods: {
    initChart() {
      var chartDom = document.getElementById('SpeciesCharts');
      var myChart = echarts.init(chartDom);
      var option;
      option = {
        // 标题
        title: {
          text: 'Nightingale Chart',
          subtext: 'Fake Data',
          left: 'center'
        },
        // tooltip: 鼠标悬停在图表上时显示的提示框，可以设置触发方式 trigger 和提示框的格式 formatter。
        tooltip: {
          trigger: 'item',
          formatter: '{a} <br/>{b} : {c} ({d}%)'
        },
        // legend: 设置图例，即图表中的标记和标签，可以设置位置 left 和 top，以及数据 data，这里是饼图中每个扇区对应的名称。
        legend: {
          left: 'center',
          top: 'bottom',
          data: [
            'Human',
            'Mouse',
            'Rat',
          ]
        },
        // toolbox: 工具栏，可以在图表中显示一系列功能按钮，例如标记、数据视图、还原和保存为图片等。
        toolbox: {
          show: true,
          feature: {
            mark: { show: true },
            dataView: { show: true, readOnly: false },
            restore: { show: true },
            saveAsImage: { show: true }
          }
        },
        // series: 设置图表中的系列，一个系列可以包含多个数据点，用来绘制具体的图表。在这个例子中，设置了一个饼图系列，包括名称 name、类型 type、半径 radius、中心位置 center、玫瑰图类型 roseType、扇区样式 itemStyle、以及具体的数据 data。
        series: [
          {
            name: 'Area Mode',
            type: 'pie',
            radius: [20, 140],
            center: ['50%', '50%'],
            // roseType: 'area',
            itemStyle: {
              borderRadius: 5
            },
            data: [
              { value: 304, name: 'Human' ,itemStyle:{}},
              { value: 148, name: 'Mouse' },
              { value: 25, name: 'Rat' },
            ]
          }
        ]
      };

      option && myChart.setOption(option);
    }
  }
}
</script>

<style scoped>

</style>
