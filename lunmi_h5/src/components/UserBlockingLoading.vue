<template>
  <LunmiLoadingOverlay
    :title="$t('Blocking user...')"
    :caption="$t('Updating your content filters.')"
  />
</template>

<script setup>
import LunmiLoadingOverlay from '@/components/LunmiLoadingOverlay.vue'
</script>
