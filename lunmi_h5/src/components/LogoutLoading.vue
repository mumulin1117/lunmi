<template>
  <LunmiLoadingOverlay
    :title="$t('Logging out...')"
    :caption="$t('Your session is being closed.')"
  />
</template>

<script setup>
import LunmiLoadingOverlay from '@/components/LunmiLoadingOverlay.vue'
</script>
