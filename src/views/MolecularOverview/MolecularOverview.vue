<template>
  <div class="ml-page">
    <!-- 图片说明区域 -->
    <div class="image-explanations">
      <h2 style="margin-bottom: 20px;color: #2c3e50">Overview of Core Gene Molecular Landscape</h2>
      <!-- 1. 49基因甲基化FC图 -->
      <div id="methylation-fc" class="image-section">
        <h3 class="section-title">Core Gene Methylation FC in Pancancer</h3>
        <div class="image-content">
          <div class="image-wrapper">
            <img
              v-if="images.methylationFc"
              :src="images.methylationFc"
              alt="49 gene methylation FC in pancancer"
              class="panel-image"
              @click="openImageViewer(images.methylationFc, '49 gene methylation FC in pancer.png')"
            />
            <div v-else class="placeholder">Methylation FC image not loaded</div>
            <!-- 图片名称 -->
            <div class="image-name">49 gene methylation FC in pancer.png</div>
          </div>
          <div class="explanation-content">
            <p class="core-meaning">Pan-cancer differential DNA methylation of autophagy-related genes.</p>
            <p class="popular-meaning">Bubble plot showing differential DNA methylation levels of selected autophagy-, PI3K–AKT–mTOR–, and MAPK-related genes across multiple TCGA cancer types. The x-axis indicates cancer types, and the y-axis lists gene symbols. Color represents the methylation difference between tumor and normal tissues (T–N), with red indicating hypermethylation and blue indicating hypomethylation in tumors. Bubble size corresponds to the statistical significance of differential methylation, expressed as −log10(FDR). Only genes with significant differential methylation in at least one cancer type are shown.</p>
          </div>
        </div>
      </div>

      <!-- 2. 49基因SNV突变图 -->
      <div id="snv-mutation" class="image-section">
        <h3 class="section-title">Core Gene SNV Mutation MAF</h3>
        <div class="image-content">
          <div class="image-wrapper">
            <img
              v-if="images.snvMutation"
              :src="images.snvMutation"
              alt="49 gene SNV mutation"
              class="panel-image"
              @click="openImageViewer(images.snvMutation, '49 gene SNV-mutation_maf-1130.png')"
            />
            <div v-else class="placeholder">SNV Mutation image not loaded</div>
            <!-- 图片名称 -->
            <div class="image-name">49 gene SNV-mutation_maf-1130.png</div>
          </div>
          <div class="explanation-content">
            <p class="core-meaning">Pan-cancer somatic mutation landscape of autophagy-related genes.</p>
            <p class="popular-meaning">Oncoplot summarizing somatic mutation profiles of selected autophagy-associated genes
              across 10,295 tumor samples from TCGA. The upper panel displays tumor mutational burden (TMB) for individual samples. The central matrix indicates gene-level mutation events, with dif
              ferent colors representing distinct mutation types (including missense, nonsense, frameshift, splice site,
              and in-frame mutations). Genes are ordered by overall mutation frequency. The right bar plot shows the prop
              ortion and absolute number of samples harboring mutations in each gene. The percentage of altered samples a
              cross the cohort is indicated at the top.</p>
          </div>
        </div>
      </div>

      <!-- 3. 49基因泛癌热图 -->
      <div id="pancancer-heatmap" class="image-section">
        <h3 class="section-title">Core Gene Pan-Cancer Heatmap</h3>
        <div class="image-content">
          <div class="image-wrapper">
            <img
              v-if="images.pancancerHeatmap"
              :src="images.pancancerHeatmap"
              alt="49 gene pancancer heatmap"
              class="panel-image"
              @click="openImageViewer(images.pancancerHeatmap, '49-gene-pancaner-heatmap.png')"
            />
            <div v-else class="placeholder">Pancancer Heatmap image not loaded</div>
            <!-- 图片名称 -->
            <div class="image-name">49-gene-pancaner-heatmap.png</div>
          </div>
          <div class="explanation-content">
            <p class="core-meaning">Pan-cancer differential expression patterns of autophagy-related genes.</p>
            <p class="popular-meaning">Heatmap showing log2 fold-change (logFC) of selected autophagy-related genes between tumor and normal tissues across multiple TCGA cancer types. Rows represent cancer types and columns represent genes. Color intensity indicates the direction and magnitude of differential expression, with red denoting upregulation and blue denoting downregulation in tumors. Asterisks indicate statistically significant differential expression after multiple-testing correction. This heatmap highlights both cancer-type–specific and shared transcriptional alterations of autophagy-related signaling pathways across human cancers.</p>
          </div>
        </div>
      </div>

      <!-- 4. CNV扩增/缺失频率图 -->
      <div id="cnv-frequency" class="image-section">
        <h3 class="section-title">CNV Amp/Del Frequency Profile</h3>
        <div class="image-content">
          <div class="image-wrapper">
            <img
              v-if="images.cnvFrequency1"
              :src="images.cnvFrequency1"
              alt="CNV amplification/deletion frequency"
              class="panel-image"
              @click="openImageViewer(images.cnvFrequency1, 'cnv_amp_fre_page001.png')"
            />
            <div v-else class="placeholder">CNV Frequency image not loaded</div>
            <!-- 图片名称 -->
            <div class="image-name">cnv_amp_fre_page001.png</div>
          </div>
          <div class="explanation-content">
            <p class="core-meaning">Pan-cancer copy number amplification frequency of autophagy-related genes.</p>
            <p class="popular-meaning">Dot plot illustrating the frequency of copy number amplification events for selected autophagy-related genes across multiple TCGA cancer types. Rows represent cancer types and columns represent genes. Color intensity indicates the proportion of samples exhibiting gene-level copy number amplification, with darker purple reflecting higher amplification frequency. This analysis reveals heterogeneous but recurrent amplification patterns affecting key regulators of autophagy across human cancers.
            </p>
          </div>
        </div>
        <div class="image-content">
          <div class="image-wrapper">
            <img
              v-if="images.cnvFrequency2"
              :src="images.cnvFrequency2"
              alt="CNV amplification/deletion frequency"
              class="panel-image"
              @click="openImageViewer(images.cnvFrequency2, 'cnv_del_fre_page001.png')"
            />
            <div v-else class="placeholder">CNV Frequency image not loaded</div>
            <!-- 图片名称 -->
            <div class="image-name">cnv_del_fre_page001.png</div>
          </div>
          <div class="explanation-content">
            <p class="core-meaning">Pan-cancer copy number deletion frequency of autophagy-related genes.</p>
            <p class="popular-meaning">Dot plot depicting the frequency of copy number deletion events for selected autophagy-related genes across TCGA cancer types. Rows represent cancer types and columns represent genes. Color intensity reflects the proportion of samples with gene-level copy number deletions, with darker green indicating higher deletion frequency. This analysis highlights recurrent and cancer-type–specific loss events affecting key regulators of autophagy across human cancers.</p>
          </div>
        </div>
      </div>

      <!-- 5. 特殊基因SNV突变图 -->
      <div id="special-gene-mutation" class="image-section">
        <h3 class="section-title">MAF SNV & Special Gene Mutations</h3>
        <div class="image-content">
          <div class="image-wrapper">
            <img
              v-if="images.specialGeneMutation1"
              :src="images.specialGeneMutation1"
              alt="Special gene SNV mutation"
              class="panel-image"
              @click="openImageViewer(images.specialGeneMutation1, 'SNV-mutation_maf-1.png')"
            />
            <div v-else class="placeholder">Special Gene Mutation image not loaded</div>
            <!-- 图片名称 -->
            <div class="image-name">SNV-mutation_maf-1.png</div>
          </div>
          <div class="explanation-content">
            <p class="core-meaning">Pan-cancer somatic mutation profile of autophagy-related genes.</p>
            <p class="popular-meaning">Oncoplot summarizing somatic single-nucleotide variants (SNVs) and small insertions/deletions in selected autophagy-related genes across 10,295 TCGA tumor samples. The top panel shows tumor mutational burden (TMB) for individual samples. The central heatmap displays gene-level mutation events, with colors denoting different mutation types, including missense, nonsense, frameshift, splice-site, and in-frame alterations. Genes are ordered by mutation frequency. The right bar plot indicates the number and percentage of samples harboring mutations in each gene, while the overall alteration frequency across the cohort is reported at the top.</p>
          </div>
        </div>
        <div class="image-content">
          <div class="image-wrapper">
            <img
              v-if="images.specialGeneMutation2"
              :src="images.specialGeneMutation2"
              alt="Special gene SNV mutation"
              class="panel-image"
              @click="openImageViewer(images.specialGeneMutation2, 'Special_GENE_mutation_maf-1.png')"
            />
            <div v-else class="placeholder">Special Gene Mutation image not loaded</div>
            <!-- 图片名称 -->
            <div class="image-name">Special_GENE_mutation_maf-1.png</div>
          </div>
          <div class="explanation-content">
            <p class="core-meaning">Somatic mutation landscape of core PI3K–AKT–mTOR pathway genes across pan-cancer cohorts.</p>
            <p class="popular-meaning">Oncoplot depicting somatic mutation profiles of key PI3K–AKT–mTOR pathway genes (PIK3CA, PTEN, MTOR, and ITPR1) across 10,295 TCGA tumor samples. The proportion of samples harboring mutations in each gene is indicated on the right. Different colors represent distinct mutation types, including missense, nonsense, frameshift, splice-site, and in-frame alterations. The overall alteration frequency across the cohort is shown at the top, highlighting recurrent genomic alterations in central regulators of oncogenic signaling.</p>
          </div>
        </div>
      </div>
    </div>

    <HCCStaticResults />

    <!-- 图片放大浮窗 -->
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
      </div>
    </div>
  </div>
</template>

<script>
import axios from 'axios'
import HCCStaticResults from './HCCStaticResults.vue'

export default {
  name: 'MolecularOverview',
  components: { HCCStaticResults },
  data() {
    return {
      // 结构化图片配置 - 对应5类图片
      images: {
        methylationFc: 'http://tmliang.cn/pic/yxn/MolecularResults/49 gene methylation FC in pancer.png',
        snvMutation: 'http://tmliang.cn/pic/yxn/MolecularResults/49 gene SNV-mutation_maf-1130.png',
        pancancerHeatmap: 'http://tmliang.cn/pic/yxn/MolecularResults/49-gene-pancaner-heatmap.png',
        cnvFrequency1: 'http://tmliang.cn/pic/yxn/MolecularResults/cnv_amp_fre_page001.png',
        cnvFrequency2: 'http://tmliang.cn/pic/yxn/MolecularResults/cnv_del_fre_page001.png',
        specialGeneMutation1: 'http://tmliang.cn/pic/yxn/MolecularResults/SNV-mutation_maf-1.png',
        specialGeneMutation2: 'http://tmliang.cn/pic/yxn/MolecularResults/Special_GENE_mutation_maf-1.png'
      },
      // 图片查看器相关
      viewerVisible: false,
      viewerImageUrl: '',
      viewerImageName: '',
      zoomScale: 1.0, // 缩放比例
      minScale: 0.5,   // 最小缩放
      maxScale: 3.0,   // 最大缩放
      // 拖拽相关
      isDragging: false,
      dragX: 0,        // 拖拽X偏移
      dragY: 0,        // 拖拽Y偏移
      startX: 0,       // 拖拽起始X
      startY: 0,       // 拖拽起始Y
      lastX: 0,        // 上一次拖拽X
      lastY: 0         // 上一次拖拽Y
    }
  },
  created() {
    this.loadAllImages()
  },
  methods: {
    // 加载所有图片资源（从后端获取URL）
    async loadAllImages() {
      try {
        // 替换为实际后端接口，获取所有图片URL
        const res = await axios.get('/api/landscape/all-images')
        if (res && res.data) {
          this.images = { ...this.images, ...res.data }
        }
      } catch (err) {
        console.warn('Failed to load overview images', err)
      }
    },
    // 供父组件调用的锚点跳转方法
    scrollToSection(sectionId) {
      const element = document.getElementById(sectionId)
      if (element) {
        // 1. 获取顶部导航栏高度（固定60px，也可动态获取）
        const navBarHeight = 0;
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
    // 打开图片查看器
    openImageViewer(url, name) {
      this.viewerImageUrl = url
      this.viewerImageName = name
      this.zoomScale = 1.0 // 重置缩放
      this.dragX = 0       // 重置拖拽偏移
      this.dragY = 0
      this.isDragging = false
      this.viewerVisible = true
      // 禁用页面滚动
      document.body.style.overflow = 'hidden'
    },
    // 关闭图片查看器
    closeImageViewer() {
      this.viewerVisible = false
      // 恢复页面滚动
      document.body.style.overflow = ''
    },
    // 处理图片缩放
    handleImageZoom(e) {
      e.preventDefault()
      // 只有缩放比例>1时才允许拖拽
      const delta = e.deltaY > 0 ? -0.1 : 0.1
      const newScale = Math.max(this.minScale, Math.min(this.maxScale, this.zoomScale + delta))

      // 计算缩放中心点（鼠标位置）
      const image = this.$refs.viewerImage
      if (image && newScale !== this.zoomScale) {
        const rect = image.getBoundingClientRect()
        const mouseX = e.clientX - rect.left
        const mouseY = e.clientY - rect.top

        // 计算缩放后的偏移量（保证鼠标位置在缩放后不变）
        this.dragX = (this.dragX + mouseX / this.zoomScale - mouseX / newScale)
        this.dragY = (this.dragY + mouseY / this.zoomScale - mouseY / newScale)

        this.zoomScale = newScale
      }
    },
    // 开始拖拽
    startDrag(e) {
      // 只有缩放比例>1时才允许拖拽
      if (this.zoomScale <= 1) return

      this.isDragging = true
      this.startX = e.clientX
      this.startY = e.clientY
      this.lastX = this.dragX
      this.lastY = this.dragY

      // 防止拖拽时选中文字
      e.preventDefault()
    },
    // 处理拖拽
    handleDrag(e) {
      if (!this.isDragging) return

      const dx = e.clientX - this.startX
      const dy = e.clientY - this.startY

      // 计算新的偏移量
      this.dragX = this.lastX + dx
      this.dragY = this.lastY + dy

      // 边界限制（可选：防止图片拖出可视区域过多）
      const image = this.$refs.viewerImage
      if (image) {
        const rect = image.getBoundingClientRect()
        const maxX = (rect.width * (this.zoomScale - 1)) / 2
        const maxY = (rect.height * (this.zoomScale - 1)) / 2

        // 限制X轴拖拽范围
        this.dragX = Math.max(-maxX, Math.min(maxX, this.dragX))
        // 限制Y轴拖拽范围
        this.dragY = Math.max(-maxY, Math.min(maxY, this.dragY))
      }
    },
    // 停止拖拽
    stopDrag() {
      this.isDragging = false
    }
  }
}
</script>

<style scoped>
/* 保留原有基础样式 */
.ml-page {
  width: 96%;
  margin: 0 auto;
  padding: 18px;
  background: #ffffff;
  min-height: calc(100vh - 20px);
}

/* 图片说明区域样式 */
.image-explanations {
  margin-bottom: 20px;
}

/* 每个图片区块样式 */
.image-section {
  background: white;
  border-radius: 8px;
  padding: 16px;
  margin-bottom: 20px;
  box-shadow: 0 4px 14px rgba(25, 118, 210, 0.06);
}

/* 区块标题 */
.section-title {
  font-weight: 600;
  text-align: left;
  margin-bottom: 12px;
  margin-left: 20px;
  color: #0d47a1;
  font-size: 20px;
}

/* 图片内容区域 */
.image-content {
  display: flex;
  flex-direction: column;
  gap: 16px;
  margin-bottom: 20px;
}

/* 响应式调整 - 大屏时图片和文字并排 */
@media (min-width: 768px) {
  .image-content {
    flex-direction: row;
  }

  .image-wrapper {
    flex: 1;
    min-width: 50%;
  }

  .explanation-content {
    flex: 1;
    text-align: left;
    min-width: 46%;
    padding-left: 16px;
  }
}

/* 图片容器 */
.image-wrapper {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  min-height: 260px;
  gap: 8px; /* 图片和名称之间的间距 */
}

/* 图片样式 */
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

/* 图片名称样式 - 灰色小字 */
.image-name {
  font-size: 12px;
  color: #888;
  text-align: center;
  margin-top: 4px;
  line-height: 1.4;
}

/* 占位符样式 */
.placeholder {
  color: #999;
  text-align: center;
  width: 100%;
}

/* 解释文本样式 */
.explanation-content {
  line-height: 1.6;
}

.core-meaning {
  font-weight: 500;
  color: #2d3748;
  font-weight: bold;
  margin-bottom: 8px;
}

.popular-meaning {
  color: #4a5568;
}

/* 备注样式 */
.notes {
  margin-top: 14px;
  color: #666;
  padding: 10px;
  background: white;
  border-radius: 6px;
  box-shadow: 0 1px 6px rgba(0, 0, 0, 0.06);
}

/* 图片查看器遮罩 */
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

/* 图片查看器容器 */
.image-viewer-container {
  position: relative;
  max-width: 90%;
  max-height: 90%;
  display: flex;
  flex-direction: column;
  align-items: center;
}

/* 关闭按钮 */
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

/* 图片查看器内容 */
.image-viewer-content {
  max-width: 100%;
  max-height: 80vh;
  overflow: hidden;
  border-radius: 4px;
  cursor: default;
  position: relative;
}

/* 查看器中的图片 */
.viewer-image {
  max-width: 100%;
  max-height: 80vh;
  transition: transform 0.1s ease;
  transform-origin: center center;
  user-select: none; /* 禁止选中图片 */
}

/* 查看器中的图片名称 */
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

/* 查看器提示文字 */
.viewer-tip {
  color: #ccc;
  font-size: 12px;
  margin-top: 8px;
  text-align: center;
}
</style>
