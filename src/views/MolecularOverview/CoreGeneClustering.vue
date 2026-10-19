<template>
  <div class="clustering-page">
    <!-- 固定顶部筛选栏 -->
    <div class="filter-bar fixed-filter">
      <el-row type="flex" justify="space-between" align="middle">
        <el-col :span="18">
          <el-select
            v-model="selectedCancer"
            placeholder="Select Cancer Type"
            filterable
            style="width:280px"
            @change="handleCancerChange"
          >
            <el-option
              v-for="cancer in cancerList"
              :key="cancer.value"
              :label="cancer.label"
              :value="cancer.value"
            />
          </el-select>

          <el-select
            v-model="selectedK"
            placeholder="Select K Value"
            style="width:180px; margin-left:12px"
            @change="handleKChange"
          >
            <el-option
              v-for="k in [2,3,4,5,6]"
              :key="k"
              :label="`K = ${k}`"
              :value="k"
            />
          </el-select>

          <el-button type="primary" @click="refreshData" style="margin-left:12px">Refresh</el-button>
        </el-col>

<!--        <el-col :span="6" style="text-align:right">-->
<!--          <el-button @click="downloadCurrentImages" type="text">Download Images</el-button>-->
<!--        </el-col>-->
      </el-row>
    </div>

    <!-- 内容容器（避开固定筛选栏） -->
    <div class="content-container">
      <!-- 1. 聚类分析模块（锚点） -->
      <div id="clustering-analysis" class="module-section">
        <h3 class="module-title">Clustering Analysis (K = {{ selectedK }})</h3>

        <el-row :gutter="20" class="cards-row">
          <!-- K=6时展示4张图，K=2-5时展示2张图 -->
          <el-col
            v-for="(img, index) in clusteringImages"
            :key="index"
            :span="12"
            class="image-col"
          >
            <div class="tf-card">
              <div class="image-wrapper">
                <img
                  v-if="img.url"
                  :src="img.url"
                  :alt="`Clustering ${index + 1}`"
                  class="panel-image"
                  @click="openImageViewer(img.url, img.name)"
                />
                <div v-else class="placeholder">Image loading...</div>
                <div class="image-name">{{ img.name }}</div>
              </div>
              <div class="card-footer">
                Clustering analysis of core genes in {{ selectedCancer }} (K = {{ selectedK }})
              </div>
            </div>
          </el-col>

          <!-- 无数据提示 -->
          <div v-if="clusteringImages.length === 0" class="empty-tip">
            No clustering images available for K = {{ selectedK }}
          </div>
        </el-row>
      </div>

      <!-- 2. ICL分析模块（锚点） -->
      <div id="icl-analysis" class="module-section">
        <h3 class="module-title">Item Consensus (ICL) Analysis</h3>

        <el-row :gutter="20" class="cards-row">
          <el-col
            v-for="(img, index) in iclImages"
            :key="index"
            :span="8"
            class="image-col"
          >
            <div class="tf-card">
              <div class="image-wrapper">
                <img
                  v-if="img.url"
                  :src="img.url"
                  :alt="`ICL ${index + 1}`"
                  class="panel-image"
                  @click="openImageViewer(img.url, img.name)"
                />
                <div v-else class="placeholder">Image loading...</div>
                <div class="image-name">{{ img.name }}</div>
              </div>
              <div class="card-footer">
                Item consensus analysis of core gene clustering
              </div>
            </div>
          </el-col>
        </el-row>
      </div>

      <!-- 3. 生存分析模块（锚点） -->
      <div id="survival-analysis" class="module-section">
        <h3 class="module-title">Survival Analysis</h3>

        <el-row :gutter="20" class="cards-row">
          <el-col :span="12" class="image-col">
            <div class="tf-card">
              <div class="card-header">Survival Curve</div>
              <div class="image-wrapper">
                <img
                  v-if="survivalImage.url"
                  :src="survivalImage.url"
                  alt="Survival Analysis"
                  class="panel-image"
                  @click="openImageViewer(survivalImage.url, survivalImage.name)"
                />
                <div v-else class="placeholder">Image loading...</div>
                <div class="image-name">{{ survivalImage.name }}</div>
              </div>
              <div class="card-footer">
                Survival analysis of core gene clusters in {{ selectedCancer }}
              </div>
            </div>
          </el-col>
        </el-row>
      </div>

      <!-- 备注说明 -->
      <div class="notes">
        <p>Note: All images are cached locally for 24 hours. Click on images to view enlarged version (drag to move when zoomed).</p>
      </div>
    </div>

    <!-- 图片放大浮窗（复用原有逻辑） -->
    <div v-if="viewerVisible" class="image-viewer-mask" @click="closeImageViewer">
      <div class="image-viewer-container" @click.stop>
        <button class="image-viewer-close" @click="closeImageViewer">×</button>
        <div
          class="image-viewer-content"
          @mousedown="startDrag"
          @mousemove="handleDrag"
          @mouseup="stopDrag"
          @mouseleave="stopDrag"
        >
          <img
            :src="viewerImageUrl"
            :alt="viewerImageName"
            class="viewer-image"
            @wheel="handleImageZoom"
            ref="viewerImage"
            :style="{
              transform: `scale(${zoomScale}) translate(${dragX}px, ${dragY}px)`,
              cursor: isDragging || zoomScale > 1 ? 'move' : 'default'
            }"
          />
        </div>
        <div class="viewer-image-name">{{ viewerImageName }}</div>
        <div class="viewer-tip">Scroll to zoom | Drag to move (when zoomed) | Click outside to close</div>
      </div>
    </div>
  </div>
</template>

<script>
import axios from 'axios'

export default {
  name: 'CoreGeneClustering',
  data() {
    return {
      // 基础配置
      cancerList: [
        { label: 'ACC', value: 'ACC' },
        { label: 'BLCA', value: 'BLCA' },
        { label: 'BRCA', value: 'BRCA' },
        { label: 'CESC', value: 'CESC' },
        { label: 'CHOL', value: 'CHOL' },
        { label: 'COAD', value: 'COAD' },
        { label: 'DLBC', value: 'DLBC' },
        { label: 'ESCA', value: 'ESCA' },
        { label: 'GBM', value: 'GBM' },
        { label: 'HNSC', value: 'HNSC' },
        { label: 'KICH', value: 'KICH' },
        { label: 'KIRC', value: 'KIRC' },
        { label: 'KIRP', value: 'KIRP' },
        { label: 'LGG', value: 'LGG' },
        { label: 'LIHC', value: 'LIHC' },
        { label: 'LUAD', value: 'LUAD' },
        { label: 'LUSC', value: 'LUSC' },
        { label: 'MESO', value: 'MESO' },
        { label: 'OV', value: 'OV' },
        { label: 'PAAD', value: 'PAAD' },
        { label: 'PCPG', value: 'PCPG' },
        { label: 'PRAD', value: 'PRAD' },
        { label: 'READ', value: 'READ' },
        { label: 'SARC', value: 'SARC' },
        { label: 'SKCM', value: 'SKCM' },
        { label: 'STAD', value: 'STAD' },
        { label: 'TGCT', value: 'TGCT' },
        { label: 'THCA', value: 'THCA' },
        { label: 'THYM', value: 'THYM' },
        { label: 'UCEC', value: 'UCEC' },
        { label: 'UCS', value: 'UCS' },
        { label: 'UVM', value: 'UVM' }
      ],
      selectedCancer: 'ACC', // 默认癌种
      selectedK: 6, // 默认K值

      // 图片数据
      clusteringImages: [], // 聚类图片（动态数量）
      iclImages: [], // ICL图片（固定3张）
      survivalImage: { url: '', name: '' }, // 生存图片（1张）

      // 图片基础URL配置
      baseUrl: 'http://tmliang.cn/pic/yxn/MolecularResults/49_gene_CLUSTER/',

      // 图片查看器（复用）
      viewerVisible: false,
      viewerImageUrl: '',
      viewerImageName: '',
      zoomScale: 1.0,
      minScale: 0.5,
      maxScale: 3.0,
      isDragging: false,
      dragX: 0,
      dragY: 0,
      startX: 0,
      startY: 0,
      lastX: 0,
      lastY: 0,

      // 缓存配置
      cacheExpire: 24 * 60 * 60 * 1000, // 缓存有效期24小时
    }
  },
  created() {
    // 初始化：拼接图片URL + 缓存逻辑
    this.initData()
  },
  methods: {
    /**
     * 初始化数据（拼接URL + 缓存优先）
     */
    initData() {
      // 拼接完整基础URL（baseURL + 选中癌种-1129）
      const fullBaseUrl = `${this.baseUrl}${this.selectedCancer}-1129/`

      // 处理聚类图片
      this.handleClusteringImages(fullBaseUrl)
      // 处理ICL图片
      this.handleICLImages(fullBaseUrl)
      // 处理生存图片
      this.handleSurvivalImages(fullBaseUrl)
    },

    /**
     * 拼接聚类分析图片URL（K值对应动态编号）
     * @param {string} fullBaseUrl 完整基础URL
     */
    handleClusteringImages(fullBaseUrl) {
      const cacheKey = `clustering_${this.selectedCancer}_${this.selectedK}`
      const cachedData = this.getLocalCache(cacheKey)

      if (cachedData) {
        this.clusteringImages = cachedData
      } else {
        const clusteringBase = `${fullBaseUrl}consensus_images/`
        let clusteringImgs = []

        // K=6时拼接4张图（006/07/08/09）
        if (this.selectedK === 6) {
          clusteringImgs = [
            { url: `${clusteringBase}consensus_page006.png`, name: 'consensus_page006.png' },
            { url: `${clusteringBase}consensus_page007.png`, name: 'consensus_page007.png' },
            { url: `${clusteringBase}consensus_page008.png`, name: 'consensus_page008.png' },
            { url: `${clusteringBase}consensus_page009.png`, name: 'consensus_page009.png' }
          ]
        } else {
          // K=2-5时：拼接2张图（001 + 00K）
          const kNum = this.selectedK.toString().padStart(3, '0') // 补零为3位（2→002，3→003...）
          clusteringImgs = [
            { url: `${clusteringBase}consensus_page001.png`, name: 'consensus_page001.png' },
            { url: `${clusteringBase}consensus_page${kNum}.png`, name: `consensus_page${kNum}.png` }
          ]
        }

        this.clusteringImages = clusteringImgs
        // 缓存聚类图片数据
        this.setLocalCache(cacheKey, clusteringImgs)
      }
    },

    /**
     * 拼接ICL分析图片URL
     * @param {string} fullBaseUrl 完整基础URL
     */
    handleICLImages(fullBaseUrl) {
      const cacheKey = `icl_${this.selectedCancer}`
      const cachedData = this.getLocalCache(cacheKey)

      if (cachedData) {
        this.iclImages = cachedData
      } else {
        const iclBase = `${fullBaseUrl}icl_images/`
        // 拼接3张ICL图片（001/02/03）
        this.iclImages = [
          { url: `${iclBase}icl_page001.png`, name: 'icl_page001.png' },
          { url: `${iclBase}icl_page002.png`, name: 'icl_page002.png' },
          { url: `${iclBase}icl_page003.png`, name: 'icl_page003.png' }
        ]
        // 缓存ICL图片数据
        this.setLocalCache(cacheKey, this.iclImages)
      }
    },

    /**
     * 拼接生存分析图片URL
     * @param {string} fullBaseUrl 完整基础URL
     */
    handleSurvivalImages(fullBaseUrl) {
      const cacheKey = `survival_${this.selectedCancer}`
      const cachedData = this.getLocalCache(cacheKey)

      if (cachedData) {
        this.survivalImage = cachedData
      } else {
        const survivalBase = `${fullBaseUrl}survival_images/`
        // 拼接生存图片（002）
        this.survivalImage = {
          url: `${survivalBase}survival_page002.png`,
          name: 'survival_page002.png'
        }
        // 缓存生存图片数据
        this.setLocalCache(cacheKey, this.survivalImage)
      }
    },

    /**
     * 获取本地缓存
     * @param {string} key 缓存键
     */
    getLocalCache(key) {
      try {
        const cacheStr = localStorage.getItem(key)
        if (!cacheStr) return null

        const cacheObj = JSON.parse(cacheStr)
        // 检查缓存是否过期
        if (Date.now() - cacheObj.timestamp > this.cacheExpire) {
          localStorage.removeItem(key)
          return null
        }
        return cacheObj.data
      } catch (e) {
        console.warn('Cache read error:', e)
        return null
      }
    },

    /**
     * 设置本地缓存
     * @param {string} key 缓存键
     * @param {any} data 缓存数据
     */
    setLocalCache(key, data) {
      try {
        localStorage.setItem(key, JSON.stringify({
          timestamp: Date.now(),
          data: data
        }))
      } catch (e) {
        console.warn('Cache write error:', e)
      }
    },

    /**
     * 癌种变更处理
     */
    handleCancerChange() {
      this.refreshData()
    },

    /**
     * K值变更处理
     */
    handleKChange() {
      this.refreshData()
    },

    /**
     * 手动刷新数据
     */
    refreshData() {
      // 清空当前图片（加载中状态）
      this.clusteringImages = []
      this.iclImages = []
      this.survivalImage = { url: '', name: '' }
      // 重新拼接URL并缓存
      this.initData()
    },

    /**
     * 下载当前图片
     */
    downloadCurrentImages() {
      // 拼接下载URL（示例）
      const downloadUrl = `${this.baseUrl}${this.selectedCancer}-1129/download?k=${this.selectedK}`
      window.open(downloadUrl, '_blank')
    },

    // ========== 图片查看器复用方法 ==========
    openImageViewer(url, name) {
      this.viewerImageUrl = url
      this.viewerImageName = name
      this.zoomScale = 1.0
      this.dragX = 0
      this.dragY = 0
      this.isDragging = false
      this.viewerVisible = true
      document.body.style.overflow = 'hidden'
    },
    closeImageViewer() {
      this.viewerVisible = false
      document.body.style.overflow = ''
    },
    handleImageZoom(e) {
      e.preventDefault()
      const delta = e.deltaY > 0 ? -0.1 : 0.1
      const newScale = Math.max(this.minScale, Math.min(this.maxScale, this.zoomScale + delta))

      if (this.$refs.viewerImage && newScale !== this.zoomScale) {
        const rect = this.$refs.viewerImage.getBoundingClientRect()
        const mouseX = e.clientX - rect.left
        const mouseY = e.clientY - rect.top

        this.dragX = (this.dragX + mouseX / this.zoomScale - mouseX / newScale)
        this.dragY = (this.dragY + mouseY / this.zoomScale - mouseY / newScale)
        this.zoomScale = newScale
      }
    },
    startDrag(e) {
      if (this.zoomScale <= 1) return
      this.isDragging = true
      this.startX = e.clientX
      this.startY = e.clientY
      this.lastX = this.dragX
      this.lastY = this.dragY
      e.preventDefault()
    },
    handleDrag(e) {
      if (!this.isDragging) return
      const dx = e.clientX - this.startX
      const dy = e.clientY - this.startY

      this.dragX = this.lastX + dx
      this.dragY = this.lastY + dy

      // 边界限制
      if (this.$refs.viewerImage) {
        const rect = this.$refs.viewerImage.getBoundingClientRect()
        const maxX = (rect.width * (this.zoomScale - 1)) / 2
        const maxY = (rect.height * (this.zoomScale - 1)) / 2

        this.dragX = Math.max(-maxX, Math.min(maxX, this.dragX))
        this.dragY = Math.max(-maxY, Math.min(maxY, this.dragY))
      }
    },
    stopDrag() {
      this.isDragging = false
    },

    /**
     * 锚点跳转方法（供父组件调用）
     * @param {string} sectionId 模块ID: clustering-analysis/icl-analysis/survival-analysis
     */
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
  }
}
</script>

<style scoped>
/* 页面基础样式 */
.clustering-page {
  width: 96%;
  margin: 0 auto;
  padding: 0;
  background: #ffffff;
  min-height: calc(100vh - 20px);
  position: relative;
}

/* 固定筛选栏 */
.fixed-filter {
  position: sticky;
  top: 0;
  z-index: 99;
  background: white;
  padding: 10px 16px;
  border-radius: 6px;
  box-shadow: 0 1px 6px rgba(0, 0, 0, 0.06);
  margin: 18px 0;

}

/* 内容容器（避开固定栏） */
.content-container {
  padding: 0 0 20px 0;
}

/* 模块样式 */
.module-section {
  background: white;
  border-radius: 8px;
  padding: 16px;
  margin-bottom: 20px;
  box-shadow: 0 4px 14px rgba(25, 118, 210, 0.06);
}

.module-title {
  font-weight: 600;
  margin-bottom: 16px;
  color: #0d47a1;
  font-size: 18px;
  border-bottom: 1px solid #f0f0f0;
  padding-bottom: 8px;
}

/* 卡片行样式 */
.cards-row {
  margin-top: 12px;
}

.image-col {
  margin-bottom: 16px;
}

/* 卡片样式（复用） */
.tf-card {
  background: white;
  border-radius: 8px;
  padding: 12px;
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.05);
  height: 100%;
}

.card-header {
  font-weight: 600;
  margin-bottom: 8px;
  color: #0d47a1;
  font-size: 14px;
}

/* 图片容器 */
.image-wrapper {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  min-height: 260px;
  gap: 8px;
}

.panel-image {
  max-width: 100%;
  max-height: 420px;
  cursor: pointer;
  border-radius: 4px;
  transition: all 0.2s ease;
}

.panel-image:hover {
  box-shadow: 0 0 8px rgba(0, 0, 0, 0.2);
}

/* 图片名称（灰色小字） */
.image-name {
  font-size: 12px;
  color: #888;
  text-align: center;
  line-height: 1.4;
}

/* 占位符 */
.placeholder {
  color: #999;
  text-align: center;
  width: 100%;
  padding: 20px 0;
}

/* 空数据提示 */
.empty-tip {
  width: 100%;
  text-align: center;
  color: #999;
  padding: 40px 0;
  font-size: 14px;
}

/* 卡片底部说明 */
.card-footer {
  margin-top: 8px;
  color: #445;
  font-size: 12px;
  line-height: 1.5;
}

/* 备注样式 */
.notes {
  margin-top: 14px;
  color: #666;
  padding: 10px;
  background: white;
  border-radius: 6px;
  box-shadow: 0 1px 6px rgba(0, 0, 0, 0.06);
  font-size: 12px;
}

/* ========== 图片查看器样式（复用） ========== */
.image-viewer-mask {
  position: fixed;
  top: 0;
  left: 0;
  width: 100vw;
  height: 100vh;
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
  display: flex;
  flex-direction: column;
  align-items: center;
}

.image-viewer-close {
  position: absolute;
  top: -40px;
  right: 0;
  background: rgba(255, 255, 255, 0.2);
  border: none;
  color: white;
  font-size: 24px;
  width: 40px;
  height: 40px;
  border-radius: 50%;
  cursor: pointer;
  display: flex;
  align-items: center;
  justify-content: center;
  transition: background 0.2s;
  z-index: 10;
}

.image-viewer-close:hover {
  background: rgba(255, 255, 255, 0.4);
}

.image-viewer-content {
  max-width: 100%;
  max-height: 80vh;
  overflow: hidden;
  border-radius: 4px;
  cursor: default;
  position: relative;
}

.viewer-image {
  max-width: 100%;
  max-height: 80vh;
  transition: transform 0.1s ease;
  transform-origin: center center;
  user-select: none;
}

.viewer-image-name {
  color: white;
  font-size: 14px;
  margin-top: 12px;
  text-align: center;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
  max-width: 80vw;
}

.viewer-tip {
  color: #ccc;
  font-size: 12px;
  margin-top: 8px;
  text-align: center;
}

/* 响应式适配 */
@media (max-width: 768px) {
  .fixed-filter {
    position: relative;
  }

  .el-col {
    :deep(.el-col-8), :deep(.el-col-12) {
      flex: 0 0 100%;
      max-width: 100%;
    }
  }

  .image-wrapper {
    min-height: 200px;
  }
}
</style>
