<template>
  <Transition name="lunmi-loading-fade">
    <div v-if="presenter && display" class="lunmi-loading" role="status" aria-live="polite" aria-busy="true">
      <div class="lunmi-loading__panel">
        <div class="lunmi-loading__lantern" aria-hidden="true">
          <img src="/static/icon/login_lotus.png" alt="" draggable="false" />
        </div>
        <strong class="lunmi-loading__title">{{ display.title }}</strong>
        <span v-if="display.caption" class="lunmi-loading__caption">{{ display.caption }}</span>
      </div>
    </div>
  </Transition>
</template>

<script>
import { shallowReactive } from 'vue'

// 多个页面可以发出加载请求，但只由 App 顶层绘制一个面板。
const requests = shallowReactive(new Map())
</script>

<script setup>
import { computed, onActivated, onBeforeUnmount, onDeactivated, ref, watch, watchEffect } from 'vue'
import { t } from '@/utils/i18n'
import { is_login_redirect_loading } from '@/utils/routeGuard'
import '@/styles/lunmi-loading.css'

const props = defineProps({
  presenter: Boolean,
  title: { type: String, default: '' },
  caption: { type: String, default: '' },
  visible: { type: Boolean, default: true }
})

const display = ref(null)
if (props.presenter) {
  const pending = computed(() => {
    if (is_login_redirect_loading.value) return { title: t('Going to login...') }
    return Array.from(requests.values()).at(-1) ?? null
  })

  let timer
  let shownAt = 0
  watch(pending, (request, previous) => {
    if (request && !display.value && previous) return
    clearTimeout(timer)
    if (request && !display.value) {
      // 很快结束的请求不显示面板，避免瞬间闪出又消失。
      timer = setTimeout(() => {
        if (!pending.value) return
        display.value = pending.value
        shownAt = Date.now()
      }, 140)
    } else if (request) {
      display.value = request
    } else if (display.value) {
      timer = setTimeout(() => {
        if (!pending.value) display.value = null
      }, Math.max(0, 340 - (Date.now() - shownAt)))
    }
  }, { immediate: true })
  onBeforeUnmount(() => clearTimeout(timer))
} else {
  const requestId = Symbol()
  const active = ref(true)
  onActivated(() => { active.value = true })
  onDeactivated(() => { active.value = false })
  watchEffect(() => {
    if (active.value && props.visible && props.title) {
      requests.set(requestId, { title: props.title, caption: props.caption })
    } else {
      requests.delete(requestId)
    }
  })
  onBeforeUnmount(() => requests.delete(requestId))
}
</script>
