<template>
  <div class="science-card" :style="cardContainerStyle">
    <div v-if="title" class="card-header">
      <div class="header-accent"></div>
      <span class="title-text">{{ title }}</span>
    </div>

    <div class="card-image-wrapper" ref="imageWrapper" :style="imageWrapperStyle">
      <img
        :src="internalSrc"
        :alt="alt || title"
        class="card-img"
        :class="{ 'img-loaded': isLoaded }"
        @load="onImageLoad"
      />

      <div v-if="!isLoaded" class="loading-state">
        <span class="loading-dot"></span>
      </div>
    </div>

    <div v-if="caption" class="card-caption">
      <span class="caption-label">Fig.</span>
      <span class="caption-text">{{ caption }}</span>
    </div>
  </div>
</template>

<script>
export default {
  name: 'ScienceFigureCard',
  props: {
    // 唯一必填项
    src: {
      type: String,
      required: true
    },
    // 宽度：可选，默认 100%
    width: {
      type: [String, Number],
      default: '100%'
    },
    // 高度：可选，默认 auto (自适应)
    height: {
      type: [String, Number],
      default: 'auto'
    },
    // 标题：可选
    title: {
      type: String,
      default: ''
    },
    // 标注：可选
    caption: {
      type: String,
      default: ''
    },
    // Alt 文本：可选
    alt: {
      type: String,
      default: ''
    }
  },
  data() {
    return {
      internalSrc: '', // 懒加载实际路径
      isLoaded: false, // 是否加载完成
      observer: null   // 观察器实例
    };
  },
  computed: {
    // 卡片容器样式
    cardContainerStyle() {
      const w = typeof this.width === 'number' ? `${this.width}px` : this.width;
      return {
        width: w,
        // 你的指定背景色
        background: 'linear-gradient(to right, #ffffff 0%, #ffffff 20%, #f3f9ff)'
      };
    },
    // 图片包裹层样式 (控制高度)
    imageWrapperStyle() {
      const h = typeof this.height === 'number' ? `${this.height}px` : this.height;
      return {
        height: h
      };
    }
  },
  mounted() {
    this.initLazyLoad();
  },
  beforeDestroy() {
    if (this.observer) {
      this.observer.disconnect();
    }
  },
  methods: {
    initLazyLoad() {
      if ('IntersectionObserver' in window) {
        this.observer = new IntersectionObserver((entries) => {
          if (entries[0].isIntersecting) {
            this.internalSrc = this.src;
            this.observer.disconnect();
          }
        });
        this.observer.observe(this.$refs.imageWrapper);
      } else {
        // 降级处理
        this.internalSrc = this.src;
      }
    },
    onImageLoad() {
      this.isLoaded = true;
    }
  }
};
</script>

<style scoped>
/* --- 整体容器：科研严谨风 --- */
.science-card {
  /* 使用深灰色边框，更具定义感 */
  border: 1px solid #dcdfe6;
  /* 4px 微圆角，不显得过于圆润 */
  border-radius: 4px;
  /* 阴影非常淡，仅做层次分离 */
  box-shadow: 0 2px 6px rgba(0, 0, 0, 0.04);
  overflow: hidden;
  display: flex;
  flex-direction: column;
  /* 确保字体清晰 */
  font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif;
  box-sizing: border-box;
}

/* --- 1. 标题栏 --- */
.card-header {
  /* 稍微深一点的背景色区分头部 */
  background-color: rgba(255, 255, 255, 0.6);
  border-bottom: 1px solid #e4e7ed;
  padding: 10px 14px;
  display: flex;
  align-items: center;
}

/* 左侧蓝色装饰条，增加学术感 */
.header-accent {
  width: 4px;
  height: 14px;
  background-color: #409eff; /* 科研蓝 */
  margin-right: 10px;
  border-radius: 2px;
}

.title-text {
  font-size: 14px;
  font-weight: 700; /* 加粗 */
  color: #303133; /* 主要文字色 */
  letter-spacing: 0.5px;
}

/* --- 2. 图片区域 --- */
.card-image-wrapper {
  width: 100%;
  position: relative;
  /* 默认背景，防止图片加载前的空白 */
  background-color: #f5f7fa;
  display: flex;
  justify-content: center;
  align-items: center;
  overflow: hidden;
}

.card-img {
  width: 100%;
  height: 100%;
  display: block;
  /* Cover 模式保证填满区域，如果是展示数据图表建议改为 contain */
  object-fit: cover;
  opacity: 0;
  transition: opacity 0.4s ease-out;
}

.card-img.img-loaded {
  opacity: 1;
}

/* Loading 动画点 */
.loading-dot {
  width: 8px;
  height: 8px;
  background-color: #909399;
  border-radius: 50%;
  animation: pulse 1.5s infinite;
}
@keyframes pulse {
  0% { opacity: 0.3; transform: scale(1); }
  50% { opacity: 1; transform: scale(1.2); }
  100% { opacity: 0.3; transform: scale(1); }
}

/* --- 3. 标注栏 (Caption) --- */
.card-caption {
  padding: 10px 14px;
  border-top: 1px solid #e4e7ed;
  font-size: 13px; /* 稍微小一点的字 */
  color: #606266; /* 次要文字色 */
  line-height: 1.5;
  text-align: left; /* 论文通常左对齐或两端对齐 */
}

.caption-label {
  font-weight: 600;
  color: #909399;
  margin-right: 6px;
}
</style>
