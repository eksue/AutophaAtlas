<template>
  <section class="result-gallery">
    <header class="gallery-header">
      <h2>{{ title }}</h2>
      <p>{{ description }}</p>
    </header>

    <article v-for="figure in figures" :key="figure.id" :id="figure.id" class="result-card">
      <div class="figure-frame" @click="openViewer(figure)">
        <img :src="assetUrl(figure.src)" :alt="figure.alt || figure.title" />
      </div>
      <div class="figure-copy">
        <h3>{{ figure.title }}</h3>
        <p>{{ figure.legend }}</p>
        <p v-if="figure.source" class="figure-source"><strong>Data source:</strong> {{ figure.source }}</p>
      </div>
    </article>

    <div v-if="viewerFigure" class="viewer-mask" @click="closeViewer">
      <button class="viewer-close" type="button" aria-label="Close image" @click="closeViewer">×</button>
      <div class="viewer-panel" @click.stop>
        <img :src="assetUrl(viewerFigure.src)" :alt="viewerFigure.alt || viewerFigure.title" />
        <div class="viewer-caption">{{ viewerFigure.title }}</div>
      </div>
    </div>
  </section>
</template>

<script>
export default {
  name: "StaticResultGallery",
  props: {
    title: { type: String, required: true },
    description: { type: String, default: "" },
    figures: { type: Array, required: true }
  },
  data() {
    return { viewerFigure: null };
  },
  methods: {
    assetUrl(path) {
      const root = process.env.NODE_ENV === "production" ? "/autophagy/" : "/";
      return root + String(path || "").replace(/^\//, "");
    },
    openViewer(figure) {
      this.viewerFigure = figure;
      document.body.style.overflow = "hidden";
    },
    closeViewer() {
      this.viewerFigure = null;
      document.body.style.overflow = "";
    }
  },
  beforeDestroy() {
    document.body.style.overflow = "";
  }
};
</script>

<style scoped>
.result-gallery { margin: 32px 0; color: #263547; text-align: left; }
.gallery-header { position: relative; overflow: hidden; padding: 24px 28px 24px 32px; border-radius: 14px; background: linear-gradient(135deg, #edf6ff, #fbfdff); border: 1px solid #d5e7f7; text-align: left; }
.gallery-header::before { content: ""; position: absolute; inset: 0 auto 0 0; width: 7px; background: linear-gradient(#1c78b5, #4db5c8); }
.gallery-header h2 { margin: 0 0 8px; color: #163e65; font-size: 26px; }
.gallery-header p { margin: 0; color: #5b6b7c; line-height: 1.65; }
.result-card { position: relative; margin-top: 24px; padding: 22px; background: #fff; border: 1px solid #dfe8f0; border-radius: 14px; box-shadow: 0 8px 26px rgba(31, 65, 96, .08); }
.figure-frame { position: relative; overflow: hidden; min-height: 180px; padding: 12px; background: #f7fafc; border: 1px solid #edf2f6; border-radius: 10px; cursor: zoom-in; text-align: center; }
.figure-frame img { display: block; width: 100%; height: auto; max-height: 920px; object-fit: contain; margin: 0 auto; border-radius: 4px; }
.figure-copy { padding: 17px 6px 2px; text-align: left; border-top: 1px solid transparent; }
.figure-copy h3 { margin: 0 0 8px; color: #1f4f78; font-size: 20px; }
.figure-copy p { margin: 0; max-width: 1120px; color: #4b5e70; line-height: 1.72; }
.figure-source { margin-top: 8px !important; font-size: 13px; color: #6b7280 !important; }
.viewer-mask { position: fixed; inset: 0; z-index: 10000; display: flex; align-items: center; justify-content: center; padding: 28px; background: rgba(4, 12, 22, .9); }
.viewer-panel { max-width: 96vw; max-height: 92vh; overflow: auto; text-align: center; }
.viewer-panel img { max-width: none; width: auto; min-width: 70vw; max-height: 84vh; object-fit: contain; background: #fff; }
.viewer-caption { color: #fff; margin-top: 10px; font-size: 15px; }
.viewer-close { position: fixed; top: 18px; right: 24px; z-index: 10001; border: 0; color: #fff; background: transparent; font-size: 42px; cursor: pointer; }
@media (max-width: 768px) {
  .result-card { padding: 12px; border-radius: 10px; }
  .gallery-header { padding: 18px; }
  .gallery-header h2 { font-size: 22px; }
  .figure-frame { padding: 6px; }
}
</style>
