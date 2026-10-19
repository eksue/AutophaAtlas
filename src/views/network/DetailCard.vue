<template>
  <div v-if="visible" class="ppi-detail-card" :class="{ 'is-locked': isLocked }">
    <div class="card-header" :style="{ background: isLocked ? '#3b82f6' : '#1e293b' }">
      <div class="header-main">
        <span class="gene-name">{{ geneName }}</span>
        <span class="status-icon">{{ isLocked ? '📌' : '👁️' }}</span>
      </div>
      <div class="header-sub">Connectivity: {{ neighbors.length }} Partners</div>
    </div>

    <div class="card-body">
      <div v-for="(n, i) in neighbors.slice(0, 30)" :key="i" class="neighbor-row">
        <span class="n-name">{{ n.target }}</span>
        <span class="n-score">{{ n.score.toFixed(3) }}</span>
      </div>
    </div>

    <div class="card-footer">
      <span v-if="isLocked">LOCKED - Click background to release</span>
      <span v-else>Click node to Lock</span>
    </div>
  </div>
</template>

<script>
export default {
  props: {
    visible: Boolean,
    geneName: String,
    isLocked: Boolean,
    interactions: Array
  },
  computed: {
    neighbors() {
      if (!this.geneName) return [];
      return this.interactions
        .filter(l => l.source === this.geneName || l.target === this.geneName)
        .map(l => ({
          target: l.source === this.geneName ? l.target : l.source,
          score: l.score
        }))
        .sort((a, b) => b.score - a.score);
    }
  }
}
</script>

<style scoped>
.ppi-detail-card {
  position: absolute;
  top: 20px;
  left: 20px;
  width: 260px;
  background: white;
  border-radius: 12px;
  box-shadow: 0 10px 25px rgba(0,0,0,0.15);
  z-index: 1000;
  overflow: hidden;
  border: 2px solid #e2e8f0;
  transition: border-color 0.3s;
  pointer-events: auto; /* 允许点击内部滚动条 */
}
.ppi-detail-card.is-locked { border-color: #3b82f6; }
.card-header { padding: 12px 15px; color: white; }
.header-main { display: flex; justify-content: space-between; align-items: center; }
.gene-name { font-size: 16px; font-weight: bold; }
.header-sub { font-size: 11px; opacity: 0.8; margin-top: 4px; }
.card-body { max-height: 250px; overflow-y: auto; padding: 10px 15px; }
.neighbor-row { display: flex; justify-content: space-between; padding: 6px 0; border-bottom: 1px dashed #e2e8f0; }
.n-name { color: #3b82f6; font-weight: 600; font-size: 13px; }
.n-score { color: #94a3b8; font-size: 11px; font-family: monospace; }
.card-footer { background: #f8fafc; padding: 8px; font-size: 11px; text-align: center; color: #94a3b8; }
</style>
