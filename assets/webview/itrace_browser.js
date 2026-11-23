/* 暂停 H5 iTrace 统计，保留脚本以便恢复。
(function () {
  const marker = '__MSX_ITRACE_LOADING__';
  if (window.__wpk || window[marker]) return;
  window[marker] = true;

  const timings = [
    'w_unload', 'w_redirect', 'w_appcache', 'w_dns', 'w_tcp', 'w_ssl',
    'w_ttfb', 'w_contentdownload', 'w_domparsing', 'w_res', 'w_firstbyte',
    'w_tti', 'w_domready', 'w_load', 'w_total', 'w_n_rve', 'wl_fcp',
    'wl_fp', 'w_enbdsize', 'w_debdsize', 'w_transize',
  ];

  // Keep the original business path, but never include credentials in the URL.
  function reportPath(pathname) {
    try {
      const decoded = decodeURIComponent(pathname);
      const privateRoute =
        /\/(?:users?|profile|account-id|wallet-address|token|access[-_]token|refresh[-_]token|session|signature|password|reset-password|secret|api[-_]key|email|phone|uid)\/[^/]+/i;
      const privateValue =
        /[;?#@]|%[0-9a-f]{2}|\beyJ[\w-]+\.[\w-]+\.[\w-]+\b|\/0x[a-f0-9]{40,}(?:\/|$)/i;
      return privateRoute.test(decoded) || privateValue.test(decoded)
        ? '/_redacted'
        : pathname;
    } catch (_) {
      return '/_redacted';
    }
  }

  // Keep only page visits and performance records; override SDK-added URL fields.
  function beforeSend(record) {
    if (record.category !== 3 && record.category !== 5) return false;
    const safe = {
      category: record.category,
      w_url: window.location.origin + reportPath(window.location.pathname),
      w_query: '',
      w_ref: '',
      referrer: '',
      w_title: '',
    };
    for (const field of timings) {
      if (Number.isFinite(record[field])) safe[field] = record[field];
    }
    if (['navigate', 'reload', 'back_forward', 'other', 'prerender']
        .includes(record.w_navtype)) {
      safe.w_navtype = record.w_navtype;
    }
    return safe;
  }

  function initialize() {
    if (window.__wpk) return;
    try {
      const reporter = new window.wpkReporter({
        bid: '8iptqpfb-80psfvyf',
        uid: __msxITraceInstallationUid,
        rel: '',
        plugins: [],
        disableCookie: true,
        beforeSend,
      });
      // installAll keeps the vendor's performance and visit plugins. Override
      // the optional plugins that would otherwise inspect API bodies or errors.
      for (const pluginId of ['api', 'gerror', 'ucparam']) {
        const disabled = function () {};
        disabled.prototype.pluginId = pluginId;
        reporter.addPlugin(disabled);
      }
      window.__wpk = reporter;
      reporter.installAll();
      console.info('[WebView iTrace] initialized');
    } catch (_) {
      console.info('[WebView iTrace] initialization failed');
    }
  }

  let observer;
  function appendScript() {
    if (window.__wpk) {
      if (observer) observer.disconnect();
      return;
    }
    const parent = document.head || document.documentElement;
    if (!parent) return;
    if (observer) observer.disconnect();
    const script = document.createElement('script');
    script.type = 'text/javascript';
    script.async = true;
    script.crossOrigin = 'anonymous';
    script.onload = initialize;
    script.onerror = () => console.info('[WebView iTrace] SDK download failed');
    script.src = 'https://g.alicdn.com/woodpeckerx/jssdk??wpkReporter.js';
    parent.appendChild(script);
  }

  if (document.head || document.documentElement) {
    appendScript();
  } else {
    observer = new MutationObserver(appendScript);
    observer.observe(document, { childList: true });
  }
})();
*/
