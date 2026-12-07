<template>
  <LunmiLoadingOverlay
    :title="$t(loading_copy.title)"
    :caption="$t(loading_copy.caption)"
  />
</template>

<script setup>
import { computed } from 'vue'
import LunmiLoadingOverlay from '@/components/LunmiLoadingOverlay.vue'

const props = defineProps({
  action: {
    type: String,
    default: 'logout',
    validator: (value) => ['login', 'create', 'purchase', 'logout', 'delete'].includes(value)
  }
})

const loading_messages = {
  login: { title: 'Logging in...', caption: 'Getting your account ready.' },
  create: { title: 'Creating account...', caption: 'Setting up your account.' },
  purchase: { title: 'Purchasing...', caption: 'Waiting for App Store confirmation.' },
  logout: { title: 'Logging out...', caption: 'Securing your session.' },
  delete: { title: 'Deleting account...', caption: 'Updating your account status.' }
}

const loading_copy = computed(() => loading_messages[props.action])
</script>
