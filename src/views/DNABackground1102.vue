<template>
  <div class="dna-container">
    <!-- 用 v-for 自动生成 12 段 -->
    <div
      v-for="n in 24"
      :key="n"
      class="line"
      :style="{ '--d': n }"
    >

      <span></span>
    </div>

  </div>
</template>

<script>
export default {
  name: "DNABackground"
};
</script>

<style scoped>
* {
  margin: 0;
  padding: 0;
  box-sizing: border-box;

}

/* 整体容器可作为背景使用 */
.dna-container {
  opacity: 0.15;
  width: 200px;
  height: 700px;
  position: absolute; /* 可自行改为 relative，根据页面需要放置 */
  top: 50%;
  left: 50%;
  transform: translate(-50%, -50%) rotateZ(-110deg);
  transform-style: preserve-3d;
  perspective: 1000px;
  pointer-events: none; /* 不阻挡页面交互 */
  z-index: 0;
}

/* 每一层 DNA 片段 */
.line {
  width: 200px;
  height: 30px;
  position: absolute;
  top: calc(50px * var(--d));
  animation: roll 10s linear infinite;
  animation-delay: calc(0.3s * var(--d));

}

/* 左右两端圆 */
.line::before,
.line::after {
  content: "";
  width: 25px;
  height: 25px;
  border-radius: 50%;
  position: absolute;
  top: 0;
}

/* 左圆——浅蓝 */
.line::before {
  background: radial-gradient(circle at 30% 30%, #83b2ff, #35499b);
  position: absolute;
  left: 0;
  box-shadow: 0 0 12px rgba(63, 140, 255, 0.6);
  filter: brightness(1.2);

}

/* 右圆——深蓝 */
.line::after {
  background: radial-gradient(circle at 30% 30%, #bff0ff, #35499b);
  position: absolute;
  right: 0;
  box-shadow: 0 0 12px rgba(63, 140, 255, 0.6);
  filter: brightness(1.2);
}

@keyframes roll {
  0% {
    transform: rotateY(180deg) translateZ(0px) scale(1);
    filter: brightness(1) blur(0px);
  }
  25% {
    transform: rotateY(270deg) translateZ(-50px) scale(0.85);
    filter: brightness(0.9) blur(1px);
  }
  50% {
    transform: rotateY(360deg) translateZ(0px) scale(1);
    filter: brightness(1) blur(0px);
  }
  75% {
    transform: rotateY(0deg) translateZ(0px) scale(1);
    filter: brightness(1) blur(0px);
  }
  100% {
    transform: rotateY(90deg) translateZ(50px) scale(0.85);
    filter: brightness(0.9) blur(1px);
  }

}
/* 中间连线 */
.line span {
  width: 140px;
  height: 10px;
  background: linear-gradient(to top, #d2e4ff 0%, #ffffff 40%, #e9f7ff 95%, #ecf5ff);
  position: absolute;
  left: 30px;
  top: 15px;
  border-radius: 2px;
}

/* 旋转动画：形成3D螺旋感 */
@keyframes roll {
  100% {
    transform: rotateY(360deg);
  }
}

/* 响应式缩放 */
@media (max-width: 768px) {
  .dna-container {
    transform: translate(-50%, -50%) scale(0.4) rotateZ(15deg);
  }
}
</style>
