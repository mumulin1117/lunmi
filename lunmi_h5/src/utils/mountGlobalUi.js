import { createVNode, render } from 'vue'

// uni-app H5 replaces App's template with its router layout. Shared UI uses
// the same app context (router, Pinia and components), outside the page lifecycle.
export const mount_global_ui = (component, app_context, props = null, host_name = 'main-tab-bar') => {
  if (typeof document === 'undefined' || !app_context) return () => {}
  const host = document.createElement('div')
  host.setAttribute('data-global-ui', host_name)
  document.body.appendChild(host)
  const vnode = createVNode(component, props)
  vnode.appContext = app_context
  render(vnode, host)
  return () => {
    render(null, host)
    host.remove()
  }
}
