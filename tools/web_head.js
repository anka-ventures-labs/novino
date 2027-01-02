(() => {
  const LANG_KEY = 'novino-lang'
  const COPY = {
    en: {
      title: 'NOVINO',
      subtitle: 'Last Bell at Ocean Park',
      loading: 'Loading Vinhomes Ocean Park…',
      retrying: 'Connection dropped. Trying to download again…',
      preparing: 'Preparing graphics for the street',
      starting: 'Opening the gates…',
      retry: 'Try again',
      reload: 'Reload this page to try again.',
      slow: 'This is taking longer than usual. You can keep waiting or reload the page.',
      loadFailed: 'Could not finish downloading the game. Check your connection and try again.',
      soundDesktop: 'Click anywhere or press a key to turn on sound.',
      soundTouch: 'Tap the screen to turn on sound.',
      turnPhone: 'Turn your phone sideways to play.',
      missingEngine: 'The game engine failed to load.',
      missingLoader: 'Part of the game loader failed to arrive.',
      unsupported: 'This browser cannot run Novino. It is missing:',
      startFailed: 'Novino could not start in this browser.',
    },
    vi: {
      title: 'NOVINO',
      subtitle: 'Hồi Trống Cuối ở Ocean Park',
      loading: 'Đang tải Vinhomes Ocean Park…',
      retrying: 'Mạng bị gián đoạn. Đang thử tải lại…',
      preparing: 'Đang chuẩn bị đồ họa cho khu phố',
      starting: 'Đang mở cổng vào khu đô thị…',
      retry: 'Thử lại',
      reload: 'Hãy tải lại trang để thử lại.',
      slow: 'Quá trình tải đang lâu hơn bình thường. Bạn có thể chờ thêm hoặc tải lại trang.',
      loadFailed: 'Không thể tải xong trò chơi. Hãy kiểm tra kết nối mạng rồi thử lại.',
      soundDesktop: 'Nhấn chuột hoặc phím bất kỳ để bật âm thanh.',
      soundTouch: 'Chạm vào màn hình để bật âm thanh.',
      turnPhone: 'Hãy xoay ngang điện thoại để chơi.',
      missingEngine: 'Không thể tải bộ máy trò chơi.',
      missingLoader: 'Một phần trình tải trò chơi đã không tới được.',
      unsupported: 'Trình duyệt này không thể chạy Novino vì thiếu:',
      startFailed: 'Không thể khởi động Novino trên trình duyệt này.',
    },
  }

  let saved = ''
  try { saved = localStorage.getItem(LANG_KEY) || '' } catch {}
  const browserLang = (navigator.language || 'en').toLowerCase().startsWith('vi') ? 'vi' : 'en'
  const lang = saved === 'vi' || saved === 'en' ? saved : browserLang
  window.novinoInitialLang = lang
  document.documentElement.lang = lang

  // Keep the sound-unlock hint clear of the top-right HUD clock/wallet and top-left objective box.
  const style = document.createElement('style')
  style.textContent = '#sound{top:14px;right:auto;left:50%;transform:translateX(-50%);white-space:nowrap}'
  document.head.append(style)

  const chosen = COPY[lang]
  window.atumWarming = true
  window.atumWeb = {
    ...(window.atumWeb || {}),
    title: chosen.title,
    subtitle: chosen.subtitle,
    paceKey: 'novino-pace',
    phone: !!window.novinoMobile,
    glCache: true,
    parallelShaders: true,
    text: chosen,
  }

  // Desktop piece streaming: raise steady.js Cache Storage / HTTP parallelism from 6 to 12
  // (phones stay at steady.js's default 2 to keep in-flight buffers small).
  Object.defineProperty(window, 'atumSteady', {
    configurable: true,
    set(steady) {
      Object.defineProperty(window, 'atumSteady', { value: steady, writable: true, configurable: true })
      if (steady && !window.atumMobile) steady.concurrency = 12
    },
  })

  // Compile all recorded play ('drive') programs in parallel behind the loading curtain before
  // bootDone, while preserving bit 2 ('drive') so over('early') never evicts play shaders and
  // leaving urgentMask = 0 so open play is never throttled by background pipeline draws.
  Object.defineProperty(window, 'atumAhead', {
    configurable: true,
    set(ahead) {
      Object.defineProperty(window, 'atumAhead', { value: ahead, writable: true, configurable: true })
      if (!ahead || typeof ahead.begin !== 'function') return
      const origBegin = ahead.begin
      ahead.begin = function (canvas, text) {
        if (!window.atumAheadRecord && typeof text === 'string' && text.length > 2) {
          try {
            const plan = JSON.parse(text)
            if (Array.isArray(plan.programs) && plan.programs.length) {
              for (const row of plan.programs) {
                if (Array.isArray(row) && typeof row[3] === 'number' && (row[3] & 2) !== 0) row[3] |= 1
              }
              plan.first = plan.programs.length
              text = JSON.stringify(plan)
            }
          } catch {}
        }
        return origBegin.call(this, canvas, text)
      }
    },
  })

  window.novinoLang = (next) => {
    const code = next === 'vi' ? 'vi' : 'en'
    try { localStorage.setItem(LANG_KEY, code) } catch {}
    document.documentElement.lang = code
    const t = COPY[code]
    if (window.atumWebText) Object.assign(window.atumWebText, t)
    const soundEl = document.getElementById('sound')
    if (soundEl) soundEl.textContent = window.atumMobile ? t.soundTouch : t.soundDesktop
    const retryEl = document.getElementById('retry')
    if (retryEl) retryEl.textContent = t.retry
    for (const el of document.querySelectorAll('.turned')) el.textContent = t.turnPhone
    const heading = document.getElementById('title')
    if (heading) {
      heading.textContent = t.title
      const sub = document.createElement('small')
      sub.textContent = t.subtitle
      heading.append(sub)
    }
  }
})()
