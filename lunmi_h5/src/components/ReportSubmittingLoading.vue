<template>
  <LunmiLoadingOverlay
    :title="$t('Sending report...')"
    :caption="$t('Please wait a moment.')"
  />
</template>

<script setup>
import LunmiLoadingOverlay from '@/components/LunmiLoadingOverlay.vue'
</script>
