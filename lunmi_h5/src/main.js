import { createSSRApp } from 'vue'
import { createPinia } from 'pinia'
import App from './App.vue'
import { storeGlobal } from '@/stores/store'
import { prepare_initial_entry } from '@/utils/routeGuard'
import { install_i18n } from '@/utils/i18n'
import { register_coin_purchase_sync } from '@/utils/coinPurchaseSync'
import { emailLogin } from '@/api/auth'

const prepare_hosted_account_entry = (account_store) => {
  if (typeof window === 'undefined' || window.LunmiNativeConfiguration?.APP_HOST_ACCOUNT_ENTRY !== '1') return false
  let submitting = false

  // 凭据只由宿主一次性交给安装包内的主页。沿用 A 包接口和会话存储。
  window.lunmiEnterHostedAccount = async ({ mode, email, password, nickname } = {}) => {
    if (submitting) return false
    submitting = true
    try {
      if (mode === 'resume') {
        if (!account_store.hasToken || !account_store.userId) return false
      } else {
        if (mode !== 'login' && mode !== 'register') return false
        if (typeof email !== 'string' || typeof password !== 'string') return false
        const params = { userEmail: email.trim().toLowerCase(), password: password.trim(), type: 2 }
        if (mode === 'register') {
          if (typeof nickname !== 'string' || !nickname.trim()) return false
          params.type = 1
          params.userName = nickname.trim()
        }
        const result = await emailLogin(params)
        const token = result.data?.token
        if (!result.success || typeof token !== 'string' || !token.trim() || !result.data?.userId) return false
        account_store.login(token.trim(), result.data)
      }

      let destination = '/pages/home/index'
      if (mode === 'register' || !account_store.userInfo?.userName) destination = '/pages/profile/setup/index'
      return await new Promise((resolve) => {
        uni.reLaunch({ url: destination, success: () => resolve(true), fail: () => resolve(false) })
      })
    } finally {
      submitting = false
    }
  }
  return true
}

export const createApp = () => {
  const pinia = createPinia()
  const account_store = storeGlobal(pinia)
  account_store.initLoginStatus()
  const hosted_account_entry = prepare_hosted_account_entry(account_store)
  prepare_initial_entry({ has_session: !hosted_account_entry && account_store.hasToken })

  const app = createSSRApp(App)
  app.use(pinia)
  register_coin_purchase_sync()
  install_i18n(app)

  return {
    app,
    pinia
  }
}
