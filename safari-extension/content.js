(() => {
  if (window.__torAutoClickerLoaded) return;
  window.__torAutoClickerLoaded = true;

  let timer = null;
  let count = 0;
  let settings = { mode: "both", selector: "button", x: 200, y: 200, interval: 1000, maxClicks: 100 };

  const stop = () => {
    if (timer) clearInterval(timer);
    timer = null;
  };

  const clickElement = (el) => {
    if (!el || !el.isConnected) return false;
    el.scrollIntoView({ block: "center", inline: "center", behavior: "instant" });
    el.dispatchEvent(new MouseEvent("mouseover", { bubbles: true, view: window }));
    el.dispatchEvent(new MouseEvent("mousedown", { bubbles: true, view: window, buttons: 1 }));
    el.dispatchEvent(new MouseEvent("mouseup", { bubbles: true, view: window }));
    el.click();
    return true;
  };

  const clickPosition = (x, y) => {
    const el = document.elementFromPoint(Number(x), Number(y));
    if (!el) return false;
    return clickElement(el.closest("button, a, [role='button'], input") || el);
  };

  const start = (opts) => {
    stop();
    settings = { ...settings, ...opts };
    count = 0;
    const interval = Math.max(250, Math.min(60000, Number(settings.interval) || 1000));
    const maxClicks = Math.max(1, Math.min(1000, Number(settings.maxClicks) || 100));
    timer = setInterval(() => {
      let didClick = false;
      if (settings.mode === "button" || settings.mode === "both") {
        try {
          const el = document.querySelector(settings.selector || "button");
          didClick = clickElement(el) || didClick;
        } catch (e) {
          console.warn("Tor Auto Clicker: invalid CSS selector", e);
        }
      }
      if (settings.mode === "position" || settings.mode === "both") {
        didClick = clickPosition(settings.x, settings.y) || didClick;
      }
      if (didClick) count += 1;
      if (count >= maxClicks) stop();
    }, interval);
  };

  browser.runtime.onMessage.addListener((message, _sender, sendResponse) => {
    if (message && message.type === "TOR_START") {
      start(message.settings || {});
      sendResponse({ running: !!timer, count });
    } else if (message && message.type === "TOR_STOP") {
      stop();
      sendResponse({ running: false, count });
    } else if (message && message.type === "TOR_STATUS") {
      sendResponse({ running: !!timer, count });
    }
    return true;
  });
})();