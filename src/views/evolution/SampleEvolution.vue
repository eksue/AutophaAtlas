<template>
  <div class="evo-card">
    <button @click="exportSVG"
            style="padding:6px 14px;border-radius:6px;border:1px solid #3b82f6;
                   background:#3b82f6;color:white;cursor:pointer;">
      导出 SVG
    </button>
    <button @click="exportPNG"
            style="padding:6px 14px;border-radius:6px;border:1px solid #10b981;
                   background:#10b981;color:white;cursor:pointer;margin-left:10px;">
      导出 PNG
    </button>

    <div ref="chart" class="evo-chart"></div>
  </div>
</template>

<script>
import * as echarts from "echarts";
import treeJson from "../../assets/evolution/evolution304.json";

/**
 * Newick parser (keeps same behavior as your baseline)
 */
function parseNewick(newick) {
  if (!newick || typeof newick !== "string") return {};
  const tokens = newick.split(/\s*(;|\(|\)|,|:)\s*/).filter(function(t){
    return t !== undefined && t !== "";
  });
  var ancestors = [];
  var tree = {};
  var current = tree;

  for (var i = 0; i < tokens.length; i++) {
    var token = tokens[i];

    if (token === "(") {
      var child = {};
      if (!current.children) current.children = [];
      current.children.push(child);
      ancestors.push(current);
      current = child;

    } else if (token === ",") {
      var sibling = {};
      var parent = ancestors[ancestors.length - 1];
      if (parent) parent.children.push(sibling);
      current = sibling;

    } else if (token === ")") {
      current = ancestors.pop() || current;

    } else if (token === ":") {
      continue;

    } else if (token === ";") {
      break;

    } else {
      var prev = tokens[i - 1];
      if (prev === ":") {
        var num = parseFloat(token);
        current.value = isNaN(num) ? 0 : num;

      } else if (prev === ")") {
        var asInt = parseInt(token, 10);
        if (String(asInt) === token) {
          current.support = asInt;
        } else {
          current.name = token;
        }

      } else {
        current.name = token;
      }
    }
  }
  return tree;
}

export default {
  name: "SampleEvolution",

  data: function() {
    return {
      chart: null,
      _chartInitRetryTimer: null,
      currentNewick: "",
      gene: "BECN1"
    };
  },

  watch: {
    gene: {
      immediate: true,
      handler: function(newVal) {
        if (!newVal) return;

        // 兼容写法（避免 optional chaining）
        var upper = String(newVal).toUpperCase();
        var item = null;
        for (var i = 0; i < treeJson.length; i++) {
          var t = treeJson[i];
          if (t && t.gene && String(t.gene).toUpperCase() === upper) {
            item = t;
            break;
          }
        }

        if (!item) {
          console.warn("❌ gene 未找到：", newVal);
          this.currentNewick = "";
          return;
        }

        this.currentNewick = item.treefile;

        if (this.chart && this.currentNewick) {
          this.renderFromNewick(this.currentNewick);
        }
      }
    }
  },

  mounted: function() {
    this.safeInitChartAndRender();
    window.addEventListener("resize", this.onWindowResize);
  },

  beforeDestroy: function() {
    window.removeEventListener("resize", this.onWindowResize);
    clearTimeout(this._chartInitRetryTimer);
    if (this.chart) this.chart.dispose();
  },

  methods: {
    onWindowResize: function() {
      if (this.chart) this.chart.resize();
    },

    safeInitChartAndRender: function(retryDelay, maxRetry) {
      retryDelay = typeof retryDelay === "number" ? retryDelay : 60;
      maxRetry = typeof maxRetry === "number" ? maxRetry : 30;
      var dom = this.$refs.chart;
      var self = this;
      if (!dom) {
        if (maxRetry <= 0) return console.error("Chart container not found");
        this._chartInitRetryTimer = setTimeout(function() {
          self.safeInitChartAndRender(retryDelay, maxRetry - 1);
        }, retryDelay);
        return;
      }

      dom.style.display = "block";
      var width = dom.clientWidth;
      var height = dom.clientHeight;

      if (width === 0 || height === 0) {
        if (maxRetry <= 0) return console.error("Chart container has no size");
        this._chartInitRetryTimer = setTimeout(function() {
          self.safeInitChartAndRender(retryDelay, maxRetry - 1);
        }, retryDelay);
        return;
      }

      if (this.chart) this.chart.dispose();

      try {
        // 使用 SVG renderer 以利于导出矢量图
        this.chart = echarts.init(dom, null, { renderer: "svg" });

        if (this.currentNewick) {
          this.renderFromNewick(this.currentNewick);
        }
        this.chart.resize();
      } catch (e) {
        console.error("Chart init error:", e);
        if (maxRetry > 0) {
          this._chartInitRetryTimer = setTimeout(function() {
            self.safeInitChartAndRender(retryDelay, maxRetry - 1);
          }, retryDelay);
        }
      }
    },

    renderFromNewick: function(newick) {
      if (!newick || !this.chart) return;

      var parsed = parseNewick(newick);
      var use = parsed;

      if (!use.name && use.children && use.children.length === 1) {
        use = use.children[0];
        use.name = use.name || "Vertebrates";
      }
      if (!use.children) use.children = [];

      var data = JSON.parse(JSON.stringify(use));

      // collect values
      var values = [];
      (function collect(node) {
        if (!node) return;
        if (node.value !== undefined && node.value !== null && !isNaN(Number(node.value))) {
          values.push(Number(node.value));
        }
        if (node.children && node.children.length) {
          node.children.forEach(collect);
        }
      })(data);

      var minV = values.length ? Math.min.apply(null, values) : 0;
      var maxV = values.length ? Math.max.apply(null, values) : 0;

      var NODE_MIN = 6, NODE_MAX = 14;
      var LINE_MIN = 0.9, LINE_MAX = 3.0;
      var COLOR_START = "#3b82f6";
      var COLOR_END = "#ef4444";

      function hexToRgb(hex) {
        var h = hex.replace("#", "");
        return [
          parseInt(h.substring(0, 2), 16),
          parseInt(h.substring(2, 4), 16),
          parseInt(h.substring(4, 6), 16)
        ];
      }

      function rgbToHex(rgb) {
        return "#" + rgb.map(function(v) {
          var s = Math.round(v).toString(16);
          return s.length === 1 ? "0" + s : s;
        }).join("");
      }

      function mixColor(a, b, t) {
        var A = hexToRgb(a), B = hexToRgb(b);
        return rgbToHex([
          A[0] + (B[0] - A[0]) * t,
          A[1] + (B[1] - A[1]) * t,
          A[2] + (B[2] - A[2]) * t
        ]);
      }

      function norm(v) {
        if (v === undefined || v === null || isNaN(Number(v))) return 0;
        if (maxV === minV) return 0.5;
        return (Number(v) - minV) / (maxV - minV);
      }

      // inject visuals
      (function inject(node) {
        if (!node) return;
        var v = (node.value !== undefined && node.value !== null && !isNaN(Number(node.value))) ? Number(node.value) : undefined;
        var t = v === undefined ? 0 : norm(v);

        node.symbolSize = v === undefined ? NODE_MIN : Math.round(NODE_MIN + t * (NODE_MAX - NODE_MIN));
        node.lineStyle = node.lineStyle || {};
        node.lineStyle.width = v === undefined ? LINE_MIN : (LINE_MIN + t * (LINE_MAX - LINE_MIN));
        node.lineStyle.color = mixColor(COLOR_START, COLOR_END, t);

        if (node.children && node.children.length) {
          node.children.forEach(inject);
        }
      })(data);

      var option = {
        tooltip: {
          trigger: "item",
          triggerOn: "mousemove",
          confine: true,
          backgroundColor: "rgba(255,255,255,0.98)",
          borderColor: "#e6eef8",
          borderWidth: 1,
          padding: [8, 10],
          textStyle: { color: "#0f172a", fontSize: 13 },
          formatter: function(params) {
            var d = params.data || {};
            var name = d.name ? String(d.name).replace(/_/g, " ") : "(internal node)";
            var lines = ["<b style='color:#0f172a'>" + name + "</b>"];
            if (d.value !== undefined && d.value !== null && d.value !== "") {
              lines.push("Branch length: " + Number(d.value).toFixed(6));
            }
            if (d.support !== undefined && d.support !== null && d.support !== "") {
              lines.push("Bootstrap: " + d.support);
            }
            return lines.join("<br/>");
          }
        },

        visualMap: {
          min: minV,
          max: maxV,
          orient: "vertical",
          right: 10,
          top: "center",
          calculable: true,
          precision: 6,
          text: ["High ", "Low "],
          inRange: { color: ['#3b82f6', '#ef4444'] }
        },

        series: [{
          type: "tree",
          data: [data],
          top: "1%",
          left: "7%",
          bottom: "1%",
          right: "20%",
          symbolSize: 7,
          initialTreeDepth: -1,
          label: {
            position: "left",
            verticalAlign: "middle",
            align: "right",
            fontSize: 9,
            show: true,
            formatter: function(params) {
              var d = params.data || {};
              var name = d.name ? String(d.name).replace(/_/g, " ") : "";
              var sup = d.support !== undefined && d.support !== null && d.support !== "" ? d.support : null;
              return sup !== null ? (name + " (" + sup + ")") : name;
            }
          },
          leaves: {
            label: {
              position: "right",
              verticalAlign: "middle",
              align: "left",
              formatter: function(params) {
                var d = params.data || {};
                var name = d.name ? String(d.name).replace(/_/g, " ") : "";
                var sup = d.support !== undefined && d.support !== null && d.support !== "" ? d.support : null;
                return sup !== null ? (name + " (" + sup + ")") : name;
              }
            }
          },
          emphasis: { focus: "descendant" },
          expandAndCollapse: true,
          animationDuration: 550,
          animationDurationUpdate: 750
        }]
      };

      this.chart.setOption(option, true);
    },

    exportSVG() {
      if (!this.chart) return;
      try {
        const dataURL = this.chart.getDataURL({ type: 'svg', pixelRatio: 1 });
        // 方案 A（最简单）：直接用 dataURL 下载（浏览器会识别并保存）
        const a = document.createElement('a');
        a.href = dataURL;
        a.download = (this.gene || 'gene') + '_evolution_tree.svg';
        document.body.appendChild(a);
        a.click();
        a.remove();
        // 方案 B（更通用）：如果担心兼容性，可以转换为 Blob 再下载（见注释）
        // const blob = this._dataURLToBlob(dataURL);
        // const url = URL.createObjectURL(blob);
        // const a = document.createElement('a');
        // a.href = url;
        // a.download = (this.gene || 'gene') + '_evolution_tree.svg';
        // document.body.appendChild(a);
        // a.click();
        // a.remove();
        // URL.revokeObjectURL(url);
      } catch (e) {
        console.error('exportSVG error:', e);
      }
    },

    // exportPNG: 更稳妥地把 SVG 序列化 -> Blob -> Image -> canvas，并处理 DPR 与 crossOrigin
    exportPNG() {
      try {
        const svgDom = this.$refs.chart && this.$refs.chart.querySelector('svg');
        if (!svgDom) {
          console.warn('没有找到 SVG 节点，无法导出 PNG');
          return;
        }

        // 保证 xmlns 存在（否则一些浏览器解析时会报错）
        if (!svgDom.getAttribute('xmlns')) {
          svgDom.setAttribute('xmlns', 'http://www.w3.org/2000/svg');
        }

        // 序列化 SVG
        let svgStr = new XMLSerializer().serializeToString(svgDom);

        // 添加 XML 声明（可选，但对一些解析器有帮助）
        if (!svgStr.startsWith('<?xml')) {
          svgStr = '<?xml version="1.0" encoding="UTF-8"?>\n' + svgStr;
        }

        const blob = new Blob([svgStr], { type: 'image/svg+xml;charset=utf-8' });
        const url = URL.createObjectURL(blob);
        const img = new Image();

        // 避免 tainted canvas（如果 SVG 内含外部资源且 CORS 不允许，这也可能失败）
        img.crossOrigin = 'anonymous';

        img.onload = () => {
          try {
            // 获取 SVG 的显示尺寸（优先使用 viewBox 或 SVG 的实际像素大小）
            let width = svgDom.getAttribute('width');
            let height = svgDom.getAttribute('height');

            if (width && height) {
              width = parseFloat(width);
              height = parseFloat(height);
            } else {
              // fallback to bounding box / client rect
              const rect = svgDom.getBoundingClientRect();
              width = rect.width || 800;
              height = rect.height || 600;
            }

            // 使用 devicePixelRatio 获取高清图
            const DPR = window.devicePixelRatio || 1;
            const canvas = document.createElement('canvas');
            canvas.width = Math.round(width * DPR);
            canvas.height = Math.round(height * DPR);
            canvas.style.width = width + 'px';
            canvas.style.height = height + 'px';

            const ctx = canvas.getContext('2d');
            // 保证图片不被模糊
            ctx.setTransform(DPR, 0, 0, DPR, 0, 0);
            ctx.drawImage(img, 0, 0, width, height);

            const pngData = canvas.toDataURL('image/png');
            const a = document.createElement('a');
            a.href = pngData;
            a.download = (this.gene || 'gene') + '_evolution_tree.png';
            document.body.appendChild(a);
            a.click();
            a.remove();

          } catch (err) {
            console.error('exportPNG canvas error:', err);
            alert('导出 PNG 失败（可能与 SVG 中的外部资源或 CORS 有关）。');
          } finally {
            URL.revokeObjectURL(url);
          }
        };

        img.onerror = (err) => {
          console.error('Image load error for SVG -> PNG:', err);
          URL.revokeObjectURL(url);
          alert('SVG 转图片加载失败（可能与 SVG 内容或浏览器兼容性有关）。');
        };

        img.src = url;
      } catch (e) {
        console.error('exportPNG outer error:', e);
      }
    },

  }

};
</script>

<style scoped>
.evo-card {
  max-width: 620px;
  margin: 10px auto;
  background: #ffffff;
  border-radius: 14px;
  padding: 14px;
  box-shadow: 0 8px 30px rgba(14, 75, 120, 0.06);
  border: 1px solid rgba(20, 70, 120, 0.04);
}

.evo-header h3 {
  margin: 0;
  color: #12324a;
  font-size: 18px;
  font-weight: 700;
}

.evo-header .muted {
  margin: 4px 0 10px;
  color: #475569;
  font-size: 13px;
}

.evo-chart {
  width: 1000px;
  height: 700px;
  border-radius: 10px;
  border: 1px solid rgba(30, 58, 138, 0.05);
  background: #ffffff;
  overflow: hidden;
}
</style>
