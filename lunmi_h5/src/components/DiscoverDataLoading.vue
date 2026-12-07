<template>
  <view class="discover-data-loading" :style="loading_style">
    <div class="lunmi-loading__lantern lunmi-loading__lantern--compact" aria-hidden="true">
      <img src="/static/icon/login_lotus.png" alt="" draggable="false" />
    </div>
    <text class="discover-data-loading__text">{{ $t('Loading data...') }}</text>
  </view>
</template>

<script setup>
import theme from '@/config/theme.json'

const loading_style = {
  '--discover-loading-surface': theme.colors.button_change.default.background,
  '--discover-loading-text': theme.colors.text.secondary
}
</script>

<style scoped lang="scss">
.discover-data-loading {
  display: flex;
  align-items: center;
  justify-content: center;
  min-height: 172rpx;
  margin-top: 18rpx;
  border-radius: 28rpx;
  background: var(--discover-loading-surface);
  flex-direction: column;
}

.discover-data-loading__text {
  display: block;
  margin-top: 8rpx;
  color: var(--discover-loading-text);
  font-size: 22rpx;
}

</style>
