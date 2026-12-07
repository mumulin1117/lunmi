<template>
  <LunmiLoadingOverlay
    :title="$t('Publishing...')"
    :caption="$t('Sharing your moment with the community.')"
  />
</template>

<script setup>
import LunmiLoadingOverlay from '@/components/LunmiLoadingOverlay.vue'
</script>
