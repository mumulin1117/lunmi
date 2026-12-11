(() => {
  'use strict';

  // 由登录、注册和相机准备状态驱动，同一时间只绘制一层。
  const requests = new Map();
  let overlay;
  let title;
  let isPresenting = false;
  let shownAt = 0;
  let showTimer;
  let hideTimer;
  let cleanupTimer;

  function show() {
    const request = Array.from(requests.values()).at(-1);
    if (!request) return;
    if (!overlay) {
      overlay = document.createElement('div');
      overlay.className = 'lunmi-loading lunmi-registration-loading';
      overlay.setAttribute('role', 'status');
      overlay.setAttribute('aria-live', 'polite');
      overlay.setAttribute('aria-busy', 'true');
      overlay.innerHTML = `<div class="lunmi-loading__panel">
        <div class="lunmi-loading__lantern" aria-hidden="true">
          <img alt="" draggable="false" src="./assets/lunmi/login_lotus.png">
        </div>
        <strong class="lunmi-loading__title"></strong>
      </div>`;
      document.body.append(overlay);
      title = overlay.querySelector('strong');
    }

    clearTimeout(cleanupTimer);
    title.textContent = request.message;
    overlay.hidden = false;
    overlay.removeAttribute('aria-hidden');
    if (!isPresenting) {
      isPresenting = true;
      shownAt = Date.now();
      requestAnimationFrame(() => {
        if (isPresenting) overlay.classList.add('is-presented');
      });
    }
  }

  function update(key, message, immediate = false) {
    if (message) requests.set(key, { message });
    else requests.delete(key);

    if (requests.size) {
      clearTimeout(hideTimer);
      if (isPresenting || immediate) {
        clearTimeout(showTimer);
        showTimer = undefined;
        show();
      } else if (showTimer === undefined) {
        showTimer = setTimeout(() => {
          showTimer = undefined;
          show();
        }, 140);
      }
      return;
    }

    clearTimeout(showTimer);
    showTimer = undefined;
    clearTimeout(hideTimer);
    if (!isPresenting) return;
    hideTimer = setTimeout(() => {
      if (requests.size) return;
      isPresenting = false;
      overlay.classList.remove('is-presented');
      overlay.setAttribute('aria-hidden', 'true');
      cleanupTimer = setTimeout(() => {
        if (!isPresenting) overlay.hidden = true;
      }, 205);
    }, Math.max(0, 340 - (Date.now() - shownAt)));
  }

  document.documentElement.classList.add('has-lunmi-loading');
  window.LunmiRegistrationLoading = Object.freeze({ update });
})();
