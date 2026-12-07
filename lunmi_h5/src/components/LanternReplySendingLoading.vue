<template>
  <LunmiLoadingOverlay
    :title="$t('Sending reply...')"
    :caption="$t('This note can be sent once.')"
    :visible="visible"
  />
</template>

<script setup>
import LunmiLoadingOverlay from '@/components/LunmiLoadingOverlay.vue'

defineProps({
  visible: { type: Boolean, default: false }
})
</script>
