<template>
  <LunmiLoadingOverlay
    :title="$t('Saving profile...')"
    :caption="$t('Your updates are being applied.')"
  />
</template>

<script setup>
import LunmiLoadingOverlay from '@/components/LunmiLoadingOverlay.vue'
</script>
