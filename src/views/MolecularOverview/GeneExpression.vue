<template>
  <div class="gene-expression-page">
    <!-- 基因选择筛选栏 -->
    <div class="filter-bar">
      <el-select
        v-model="selectedGene"
        placeholder="Select a Gene"
        filterable
        style="width: 300px"
        @change="handleGeneChange"
      >
        <el-option
          v-for="gene in geneList"
          :key="gene.value"
          :label="gene.label"
          :value="gene.value"
        ></el-option>
      </el-select>
      <el-button
        type="primary"
        @click="refreshImage"
        style="margin-left: 12px"
        :loading="refreshLoading"
      >
        Refresh Image
      </el-button>
    </div>

    <!-- 图片展示区域 -->
    <div class="image-container" v-if="selectedGene">
      <div class="image-card">
        <div class="card-header">
          <span>Gene Expression: {{ selectedGene }}</span>
        </div>
        <div class="image-wrapper">
          <!-- 加载中状态 -->
          <div v-if="imageLoading" class="loading-container">
            <i class="el-icon-loading loading-icon"></i>
            <span class="loading-text">Loading image...</span>
          </div>

          <!-- 图片展示：完全简化属性 -->
          <img
            v-else
            :src="imageUrl"
            alt="Gene Expression Image"
            class="exp-image"
            @click="openImageViewer"
          />

          <div class="image-tip" v-if="!imageLoading">Click image to view enlarged</div>
        </div>
      </div>
    </div>

    <!-- 无选择提示 -->
    <div class="empty-tip" v-else>
      Please select a gene from the dropdown list
    </div>

    <!-- 图片放大预览浮窗 -->
    <div v-if="viewerVisible" class="image-viewer-mask" @click="closeImageViewer">
      <div class="image-viewer-container" @click.stop>
        <button class="viewer-close" @click="closeImageViewer">×</button>
        <img
          :src="imageUrl"
          alt="Enlarged Gene Image"
          class="viewer-image"
        />
      </div>
    </div>
  </div>
</template>

<script>
export default {
  name: 'GeneExpression',
  data() {
    return {
      // 基因列表
      geneList: [
        { label: 'ABL1', value: 'ABL1' },
        { label: 'ANAPC1', value: 'ANAPC1' },
        { label: 'ATM', value: 'ATM' },
        { label: 'ATR', value: 'ATR' },
        { label: 'CCNA2', value: 'CCNA2' },
        { label: 'CCNB1', value: 'CCNB1' },
        { label: 'CCND1', value: 'CCND1' },
        { label: 'CCNE1', value: 'CCNE1' },
        { label: 'CDC16', value: 'CDC16' },
        { label: 'CDC25A', value: 'CDC25A' },
        { label: 'CDC27', value: 'CDC27' },
        { label: 'CDK1', value: 'CDK1' },
        { label: 'CDK2', value: 'CDK2' },
        { label: 'CDK4', value: 'CDK4' },
        { label: 'CDKN1A', value: 'CDKN1A' },
        { label: 'E2F1', value: 'E2F1' },
        { label: 'MCM2', value: 'MCM2' },
        { label: 'ORC1', value: 'ORC1' },
        { label: 'PLK1', value: 'PLK1' },
        { label: 'RB1', value: 'RB1' },
        { label: 'TGFB1', value: 'TGFB1' },
        { label: 'TP53', value: 'TP53' }
      ],
      selectedGene: '',
      imageUrl: '',
      viewerVisible: false,
      baseUrl: 'http://tmliang.cn/pic/yxn/MolecularResults/exp/',
      // 仅保留核心Loading状态
      imageLoading: false,
      refreshLoading: false
    }
  },
  methods: {
    // 拼接图片URL（完全ES5语法）
    getImageUrl: function() {
      if (!this.selectedGene) return ''
      return this.baseUrl + this.selectedGene + '.png'
    },

    // 基因选择变更处理
    handleGeneChange: function() {
      this.imageLoading = true
      this.imageUrl = this.getImageUrl()
      // 延迟关闭loading（模拟加载，兼容无@load的情况）
      setTimeout(function() {
        this.imageLoading = false
      }.bind(this), 800)
      localStorage.setItem('selectedGene', this.selectedGene)
    },

    // 手动刷新图片
    refreshImage: function() {
      if (!this.selectedGene) {
        this.$message.warning('Please select a gene first!')
        return
      }
      this.refreshLoading = true
      this.imageLoading = true
      // 加时间戳避免缓存（ES5语法）
      this.imageUrl = this.baseUrl + this.selectedGene + '.png?t=' + new Date().getTime()
      // 关闭loading
      setTimeout(function() {
        this.refreshLoading = false
        this.imageLoading = false
      }.bind(this), 800)
    },

    // 打开图片预览
    openImageViewer: function() {
      this.viewerVisible = true
      document.body.style.overflow = 'hidden'
    },

    // 关闭图片预览
    closeImageViewer: function() {
      this.viewerVisible = false
      document.body.style.overflow = ''
    },
    scrollToSection(sectionId) {
      const element = document.getElementById(sectionId)
      if (element) {
        // 1. 获取顶部导航栏高度（固定60px，也可动态获取）
        const navBarHeight = 60;
        // 2. 获取元素相对于文档顶部的位置
        const elementTop = element.getBoundingClientRect().top + window.scrollY;
        // 3. 计算目标滚动位置（抵消导航栏高度）
        const targetPosition = elementTop - navBarHeight - 20; // 20px是额外预留间距

        // 4. 平滑滚动到目标位置（指定滚动容器，避免全局滚动）
        const mainContent = document.querySelector('.main-content'); // 父组件滚动容器
        if (mainContent) {
          // 优先滚动main-content（避免侧边栏位移）
          mainContent.scrollTo({
            top: targetPosition - mainContent.getBoundingClientRect().top + mainContent.scrollTop,
            behavior: 'smooth'
          });
        } else {
          // 兼容全局滚动
          window.scrollTo({
            top: targetPosition,
            behavior: 'smooth'
          });
        }
      }
    },

  },
  created: function() {
    // 读取缓存基因
    var cachedGene = localStorage.getItem('selectedGene')
    if (cachedGene) {
      this.selectedGene = cachedGene
      this.imageLoading = true
      this.imageUrl = this.getImageUrl()
      setTimeout(function() {
        this.imageLoading = false
      }.bind(this), 800)
    }
  }
}
</script>

<style scoped>
/* 极简样式，仅保留核心功能 */
.gene-expression-page {
  width: 96%;
  margin: 20px auto;
  padding: 0;
}

.filter-bar {
  padding: 16px;
  background: #fff;
  border-radius: 8px;
  box-shadow: 0 1px 6px rgba(0, 0, 0, 0.06);
  margin-bottom: 20px;
}

.image-container {
  width: 100%;
}

.image-card {
  background: #fff;
  border-radius: 8px;
  box-shadow: 0 4px 14px rgba(25, 118, 210, 0.06);
  padding: 20px;
  text-align: center;
}

.card-header {
  font-size: 18px;
  font-weight: 600;
  color: #0d47a1;
  margin-bottom: 16px;
  padding-bottom: 8px;
  border-bottom: 1px solid #f0f0f0;
}

.image-wrapper {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  min-height: 500px;
}

.exp-image {
  max-width: 100%;
  max-height: 600px;
  border-radius: 4px;
  cursor: pointer;
  transition: box-shadow 0.2s ease;
}

.exp-image:hover {
  box-shadow: 0 0 12px rgba(0, 0, 0, 0.15);
}

.empty-tip {
  text-align: center;
  color: #999;
  padding: 100px 0;
  font-size: 14px;
  background: #fff;
  border-radius: 8px;
  box-shadow: 0 1px 6px rgba(0, 0, 0, 0.06);
}

.image-tip {
  font-size: 12px;
  color: #666;
  margin-top: 12px;
}

/* 图片预览浮窗 */
.image-viewer-mask {
  position: fixed;
  top: 0;
  left: 0;
  width: 100%;
  height: 100%;
  background: rgba(0, 0, 0, 0.85);
  display: flex;
  align-items: center;
  justify-content: center;
  z-index: 9999;
  padding: 20px;
}

.image-viewer-container {
  position: relative;
  max-width: 90%;
  max-height: 90%;
}

.viewer-close {
  position: absolute;
  top: -40px;
  right: 0;
  background: rgba(255, 255, 255, 0.2);
  border: none;
  color: #fff;
  font-size: 24px;
  width: 40px;
  height: 40px;
  border-radius: 50%;
  cursor: pointer;
  display: flex;
  align-items: center;
  justify-content: center;
}

.viewer-close:hover {
  background: rgba(255, 255, 255, 0.4);
}

.viewer-image {
  max-width: 100%;
  max-height: 80vh;
}

/* Loading样式（极简） */
.loading-container {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  padding: 40px 0;
  color: #999;
}

.loading-icon {
  font-size: 32px;
  margin-bottom: 12px;
  color: #2f78c1;
  animation: loading 1.2s linear infinite;
}

.loading-text {
  font-size: 14px;
}

/* 加载动画 */
@keyframes loading {
  0% { transform: rotate(0deg); }
  100% { transform: rotate(360deg); }
}
</style>
