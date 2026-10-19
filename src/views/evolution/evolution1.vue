<template>
  <div class="evo-card">
    <div ref="chart" class="evo-chart"></div>
  </div>
</template>

<script>
import * as echarts from "echarts";
import treeJson from "../../assets/evolution/evolution304.json";

// -----------------------
//  Newick Parser (KEPT)
// -----------------------
function parseNewick(newick) {
  if (!newick || typeof newick !== "string") return {};
  const tokens = newick.split(/\s*(;|\(|\)|,|:)\s*/).filter(function(t){
    return t !== undefined && t !== "";
  });
  let ancestors = [];
  let tree = {};
  let current = tree;

  for (let i = 0; i < tokens.length; i++) {
    const token = tokens[i];

    if (token === "(") {
      const child = {};
      if (!current.children) current.children = [];
      current.children.push(child);
      ancestors.push(current);
      current = child;

    } else if (token === ",") {
      const sibling = {};
      const parent = ancestors[ancestors.length - 1];
      if (parent) parent.children.push(sibling);
      current = sibling;

    } else if (token === ")") {
      current = ancestors.pop() || current;

    } else if (token === ":") {
      continue;

    } else if (token === ";") {
      break;

    } else {
      const prev = tokens[i - 1];
      if (prev === ":") {
        const num = parseFloat(token);
        current.value = isNaN(num) ? 0 : num;

      } else if (prev === ")") {
        const asInt = parseInt(token, 10);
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
  name: "EvolutionRadial",

  props: {
    gene: {
      type: String,
      required: true
    }
  },

  data() {
    return {
      chart: null,
      _chartInitRetryTimer: null,
      currentNewick: ""
    };
  },

  // --------------------
  // WATCH gene
  // --------------------
  watch: {
    gene: {
      immediate: true,
      handler(newVal) {
        if (!newVal) return;

        // Vue2 无可选链写法
        const upper = newVal.toUpperCase();
        const item = treeJson.find(function(t){
          return t.gene && t.gene.toUpperCase() === upper;
        });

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

  mounted() {
    this.safeInitChartAndRender();
    window.addEventListener("resize", this.onWindowResize);
  },

  beforeDestroy() {
    window.removeEventListener("resize", this.onWindowResize);
    clearTimeout(this._chartInitRetryTimer);
    if (this.chart) this.chart.dispose();
  },

  methods: {
    onWindowResize() {
      if (this.chart) this.chart.resize();
    },

    // -----------------------
    // Safe Init ECharts
    // -----------------------
    safeInitChartAndRender(retryDelay = 60, maxRetry = 30) {
      const dom = this.$refs.chart;
      if (!dom) {
        if (maxRetry <= 0) return console.error("Chart container not found");
        this._chartInitRetryTimer = setTimeout(
          () => this.safeInitChartAndRender(retryDelay, maxRetry - 1),
          retryDelay
        );
        return;
      }

      dom.style.display = "block";
      const width = dom.clientWidth;
      const height = dom.clientHeight;

      if (width === 0 || height === 0) {
        if (maxRetry <= 0) return console.error("Chart container has no size");
        this._chartInitRetryTimer = setTimeout(
          () => this.safeInitChartAndRender(retryDelay, maxRetry - 1),
          retryDelay
        );
        return;
      }

      if (this.chart) this.chart.dispose();

      try {
        this.chart = echarts.init(dom);
        // 修复 bug：原代码是 this.newick（不存在）
        if (this.currentNewick) {
          this.renderFromNewick(this.currentNewick);
        }
        this.chart.resize();
      } catch (e) {
        console.error("Chart init error:", e);
        if (maxRetry > 0) {
          this._chartInitRetryTimer = setTimeout(
            () => this.safeInitChartAndRender(retryDelay, maxRetry - 1),
            retryDelay
          );
        }
      }
    },

    // -----------------------
    // Render Newick Tree
    // -----------------------
    renderFromNewick(newick) {
      if (!newick || !this.chart) return;

      const parsed = parseNewick(newick);
      let use = parsed;

      if (!use.name && use.children && use.children.length === 1) {
        use = use.children[0];
        use.name = use.name || "Vertebrates";
      }
      if (!use.children) use.children = [];

      const data = JSON.parse(JSON.stringify(use));

      // --- Collect values ---
      const values = [];
      (function collect(node) {
        if (!node) return;
        if (node.value !== undefined && node.value !== null && !isNaN(Number(node.value))) {
          values.push(Number(node.value));
        }
        if (node.children && node.children.length) {
          node.children.forEach(collect);
        }
      })(data);

      const minV = values.length ? Math.min.apply(null, values) : 0;
      const maxV = values.length ? Math.max.apply(null, values) : 0;

      const NODE_MIN = 6, NODE_MAX = 14;
      const LINE_MIN = 0.9, LINE_MAX = 3.0;
      const COLOR_START = "#3b82f6";
      const COLOR_END = "#ef4444";

      function hexToRgb(hex) {
        const h = hex.replace("#", "");
        return [
          parseInt(h.substring(0,2),16),
          parseInt(h.substring(2,4),16),
          parseInt(h.substring(4,6),16)
        ];
      }
      function rgbToHex(rgb) {
        return "#" + rgb.map(function(v){
          const s = Math.round(v).toString(16);
          return s.length === 1 ? "0"+s : s;
        }).join("");
      }
      function mixColor(a, b, t) {
        const A = hexToRgb(a), B = hexToRgb(b);
        return rgbToHex([
          A[0] + (B[0]-A[0])*t,
          A[1] + (B[1]-A[1])*t,
          A[2] + (B[2]-A[2])*t
        ]);
      }
      function norm(v) {
        if (v === undefined || v === null || isNaN(Number(v))) return 0;
        if (maxV === minV) return 0.5;
        return (Number(v) - minV) / (maxV - minV);
      }

      // --- Inject visual attributes ---
      (function inject(node) {
        if (!node) return;
        const v = (node.value !== undefined && node.value !== null && !isNaN(Number(node.value)))
          ? Number(node.value)
          : undefined;

        const t = v === undefined ? 0 : norm(v);

        node.symbolSize = v === undefined
          ? NODE_MIN
          : Math.round(NODE_MIN + t * (NODE_MAX - NODE_MIN));

        node.lineStyle = node.lineStyle || {};
        node.lineStyle.width = v === undefined
          ? LINE_MIN
          : (LINE_MIN + t * (LINE_MAX - LINE_MIN));
        node.lineStyle.color = mixColor(COLOR_START, COLOR_END, t);

        if (node.children && node.children.length) {
          node.children.forEach(inject);
        }
      })(data);

      const option = {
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
            const d = params.data || {};
            const name = d.name ? String(d.name).replace(/_/g, " ") : "(internal node)";
            const lines = ["<b style='color:#0f172a'>" + name + "</b>"];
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
          inRange: {
            color: ['#3b82f6', '#ef4444']
          }
        },

        series: [
          {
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
                const d = params.data || {};
                const name = d.name ? String(d.name).replace(/_/g, " ") : "";
                const sup = d.support !== undefined && d.support !== null && d.support !== ""
                  ? d.support
                  : null;
                return sup !== null ? (name + " (" + sup + ")") : name;
              }
            },
            leaves: {
              label: {
                position: "right",
                verticalAlign: "middle",
                align: "left",
                formatter: function(params) {
                  const d = params.data || {};
                  const name = d.name ? String(d.name).replace(/_/g, " ") : "";
                  const sup = d.support !== undefined && d.support !== null && d.support !== ""
                    ? d.support
                    : null;
                  return sup !== null ? (name + " (" + sup + ")") : name;
                }
              }
            },
            emphasis: {
              focus: "descendant"
            },
            expandAndCollapse: true,
            animationDuration: 550,
            animationDurationUpdate: 750
          }
        ]
      };

      this.chart.setOption(option, true);
    }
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
  width: 600px;
  height: 700px;
  border-radius: 10px;
  border: 1px solid rgba(30, 58, 138, 0.05);
  background: #ffffff;
  overflow: hidden;
}
</style>
