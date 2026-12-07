<template>
  <LunmiLoadingOverlay
    :title="$t('Releasing...')"
    :caption="$t('Your lantern is heading into the night.')"
  />
</template>

<script setup>
import LunmiLoadingOverlay from '@/components/LunmiLoadingOverlay.vue'
</script>
