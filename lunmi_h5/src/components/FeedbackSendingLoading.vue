<template>
  <LunmiLoadingOverlay
    :title="$t('Sending feedback...')"
    :caption="$t('Thanks for helping us improve.')"
  />
</template>

<script setup>
import LunmiLoadingOverlay from '@/components/LunmiLoadingOverlay.vue'
</script>
