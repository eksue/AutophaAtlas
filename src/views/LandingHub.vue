<template>
  <div class="landing-container">

    <!-- 模块入口 -->
    <div class="landing-grid">
      <div
        v-for="item in modules"
        :key="item.title"
        class="landing-card"
        @click="go(item)"
      >
        <!-- 能量光效层 -->
        <div class="card-glow"></div>



        <!-- 文本 -->
        <div class="card-title">{{ item.title }}</div>
        <div class="card-desc">{{ item.desc }}</div>
        <!-- 图标 -->
        <div class="card-icon-wrapper">
          <div
            class="card-icon"
            :class="item.icon"
          ></div>
        </div>
      </div>
    </div>
  </div>
</template>

<script>
export default {
  name: "LandingHub",
  data() {
    return {
      modules: [
        {
          title: "Gene Browser",
          desc: "246 homo autogene",
          path: "/genedata",
          icon: "icon-gene"
        },
        {
          title: "Molecular Landscape",
          desc: "Pan-cancer molecular overview and alteration patterns",
          path: "/MolecularOverview",
          query: {
            module: "MolecularOverview",
            focus: "overview",
            from: "landing"
          },
          icon: "icon-molecular"
        },
        // {
        //   title: "Basic Analysis",
        //   desc: "Mutation, CNV and expression analysis across cancers",
        //   path: "/analysis/basic",
        //   query: {
        //     module: "pan-cancer",
        //     focus: "mut",
        //     from: "landing"
        //   },
        //   icon: "icon-basic"
        // },
        // {
        //   title: "Immune Analysis",
        //   desc: "Immune infiltration and immune-related signatures",
        //   path: "/analysis/immune",
        //   query: {
        //     module: "immune",
        //     focus: "immuinhibitor",
        //     from: "landing"
        //   },
        //   icon: "icon-immune"
        // },
        // {
        //   title: "Drug Analysis",
        //   desc: "Drug response and cross-cellline associations",
        //   path: "/analysis/drug",
        //   query: {
        //     module: "drug",
        //     focus: "CrossCell",
        //     from: "landing"
        //   },
        //   icon: "icon-drug-analysis"
        // },
        {
          title: "Drug Module",
          desc: "Drug information and target exploration",
          path: "/drugIndex",
          icon: "icon-drug"
        },
        // {
        //   title: "Evolution Module",
        //   desc: "Evolutionary phylogenetic analysis",
        //   path: "/evolution",
        //   icon: "icon-evolution"
        // },
        {
          title: "Network Module",
          desc: "Gene, TF and ncRNA regulatory network visualization",
          path: "/network",
          icon: "icon-network"
        }
      ]
    };
  },
  methods: {
    go(item) {
      if (item.query) {
        this.$router.push({ path: item.path, query: item.query });
      } else {
        this.$router.push({ path: item.path });
      }
    }
  }
};
</script>

<style scoped>
/* ================= 页面整体 ================= */
.landing-container {
  max-width: 400px;
  max-height: 400px;
  margin: 0 auto;
  padding: 5px 0 5px;
}

/* ================= 网格布局 ================= */
.landing-grid {
  display: grid;
  grid-template-columns: repeat(2, 1fr);
  gap: 10px;
}

/* ================= 卡片主体 ================= */
.landing-card {
  position: relative;
  overflow: hidden;
  border-radius: 22px;

  cursor: pointer;
  text-align: center;

  /* 玻璃拟态 */
  background: #ffffff;
  backdrop-filter: blur(6px);

  border: 1px solid rgba(90, 150, 255, 0.25);

  box-shadow:
    0 10px 28px rgba(30, 80, 180, 0.18),
    inset 0 0 0 1px rgba(255, 255, 255, 0.6);

  transition: all 0.35s ease;
}

/* 悬停 */
.landing-card {
  position: relative;
  overflow: hidden;
}

.landing-card::before {
  content: "";
  position: absolute;
  inset: -2px;
  border-radius: 22px;
  background: linear-gradient(
    120deg,
    #f7f9ff,
    #ffffff,
    #f7f9ff,
    #ffffff
  );
  background-size: 300% 300%;
  opacity: 0;
  transition: opacity 0.35s ease;
  filter: blur(14px);
  z-index: 0;
}

.landing-card:hover::before {
  opacity: 1;
  animation: rainbowFlow 4s linear infinite;
}

.landing-card:hover {
  transform: translateY(-6px) scale(1.01);
  box-shadow:
    0 18px 48px rgba(30, 80, 180, 0.35);
}

/* 保证内容在最上层 */
.landing-card > * {
  position: relative;
  z-index: 1;
}

/* 彩虹流动动画 */
@keyframes rainbowFlow {
  0% {
    background-position: 0% 50%;
  }
  100% {
    background-position: 300% 50%;
  }
}

/* ================= 能量光效 ================= */
.card-glow {
  position: absolute;
  inset: -40%;
  /*background: radial-gradient(*/
  /*  circle,*/
  /*  rgba(80, 160, 255, 0.35),*/
  /*  transparent 60%*/
  /*);*/
  opacity: 0;
  transition: opacity 0.35s ease;
}

.landing-card:hover .card-glow {
  opacity: 1;
}

/* ================= 图标区域 ================= */
.card-icon-wrapper {
  position: relative;
  width: 132px;
  height: 65px;
  margin: 0 auto 16px;
  border-radius: 50%;


}

.card-icon {
  width: 80px;
  height: 60px;
  margin: 6px auto 0;
  background-image: url("../assets/LandingHub1.png");
  background-repeat: no-repeat;
  background-size: 360px 240px;
}

/* 第一行 */
.icon-gene { background-position: 5% 15%; }
.icon-molecular { background-position: 35% 15%; }
.icon-basic { background-position: 65% 15%; }
.icon-immune { background-position: 95% 15%; }

/* 第二行 */
.icon-drug-analysis { background-position: 5% 70%; }
.icon-drug { background-position: 35% 70%; }
.icon-evolution { background-position: 65% 70%; }
.icon-network { background-position: 95% 70%; }

/* ================= 文本 ================= */
.card-title {
  font-size: 18px;
  font-weight: 700;
  color: #2f4db6;
  margin-top: 10px;
  padding: 2px;
  height: 40px;
  width: 100%;
  line-height: 40px;
  background: rgba(255, 255, 255, 0.3);
  letter-spacing: 0.4px;
  border-radius: 5px;
  text-shadow: 0 0 6px rgba(80, 160, 255, 0.35);
}

.card-desc {
  font-size: 14px;
  padding: 5px;
  line-height: 1.6;
  font-weight: 600;
  color: #4a5568;
}
</style>
