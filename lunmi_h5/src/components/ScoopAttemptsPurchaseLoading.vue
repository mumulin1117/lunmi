<template>
  <LunmiLoadingOverlay
    :title="$t(loading_title)"
    :caption="$t(loading_copy)"
    :visible="visible"
  />
</template>

<script setup>
import { computed } from 'vue'
import LunmiLoadingOverlay from '@/components/LunmiLoadingOverlay.vue'

const props = defineProps({
  visible: { type: Boolean, default: false },
  // 区分捞灯和寻找心愿的文案。
  variant: { type: String, default: 'scoop' }
})

const loading_title = computed(() => (
  props.variant === 'wish_find' ? 'Buying finds...' : 'Buying scoops...'
))

const loading_copy = computed(() => (
  props.variant === 'wish_find'
    ? 'Confirming coins and starting your first find.'
    : 'Confirming coins and starting your first scoop.'
))
</script>
