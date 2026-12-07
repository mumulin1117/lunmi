<template>
  <LunmiLoadingOverlay
    :title="$t(title)"
  />
</template>

<script setup>
import LunmiLoadingOverlay from '@/components/LunmiLoadingOverlay.vue'

defineProps({
  title: { type: String, default: 'Deleting...' }
})
</script>
