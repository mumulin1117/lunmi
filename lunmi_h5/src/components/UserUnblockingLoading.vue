<template>
  <LunmiLoadingOverlay
    :title="$t('Unblocking user...')"
    :caption="$t('Updating your content filters.')"
  />
</template>

<script setup>
import LunmiLoadingOverlay from '@/components/LunmiLoadingOverlay.vue'
</script>
