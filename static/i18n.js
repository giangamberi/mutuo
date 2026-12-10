// ---- Mutuo i18n runtime (plain script, no modules) ----
// Exposes window.i18n with t() / apply() / init() / setLang().
//
// Language dictionaries are loaded as <script> tags (static/i18n/<lang>.js),
// NOT fetch()'d JSON: profiles.html is opened over file:// by pywebview and
// Chromium blocks fetch() from file:// origins. Each language file sets
// window.I18N["<code>"] to a STRICT-JSON object (so a Python parity check can
// json.loads() its body). English (en) is the source of truth and the
// per-key fallback for every other language; a missing key renders as the
// key itself as a last resort.
//
// The chosen language lives in the DEVICE-level localStorage key "mutuo.lang"
// (value "system" or a language code). It is deliberately NOT namespaced per
// profile (unlike the app's ptr:<profile>:* keys): the profile picker runs
// before any profile is selected, and the file:// (picker) and http (app)
// origins keep separate localStorage by design — both default to the OS
// language, which is the requirement.
window.I18N = window.I18N || {};

window.i18n = (function () {
  const STORAGE_KEY = 'mutuo.lang';
  // every shipped language code, in picker order (en first = source of truth)
  const SUPPORTED = ['en', 'it', 'de', 'fr', 'es', 'pt', 'pt-BR', 'zh-CN', 'ja', 'ru', 'tr'];
  // case-insensitive lookup: navigator.language may say "pt-br"/"zh-cn"
  const BY_LOWER = {};
  for (const c of SUPPORTED) BY_LOWER[c.toLowerCase()] = c;

  let lang = 'en';      // the currently effective code
  let stored = 'system'; // the raw stored choice ('system' or a code)

  function dict(code) {
    const d = window.I18N[code];
    return (d && typeof d === 'object') ? d : null;
  }

  // {placeholder} interpolation from params; unknown tokens are left as-is
  function interpolate(s, params) {
    if (!params) return s;
    return String(s).replace(/\{(\w+)\}/g, (m, k) => (k in params) ? String(params[k]) : m);
  }

  // OS/browser language → a supported code. Full tag first ("pt-BR"), then
  // the base language: zh* → zh-CN (only variant shipped), pt-PT/pt → pt,
  // everything else → its base code when known, else 'en'.
  function resolveFromNav() {
    const raw = (navigator.language || 'en');
    const low = String(raw).toLowerCase();
    if (BY_LOWER[low]) return BY_LOWER[low];
    const base = low.split('-')[0];
    if (base === 'zh') return 'zh-CN';
    if (base === 'pt') return 'pt'; // pt-BR matched above as a full tag
    if (BY_LOWER[base]) return BY_LOWER[base];
    return 'en';
  }

  function resolveStored(v) {
    if (v && v !== 'system' && BY_LOWER[v.toLowerCase()]) return BY_LOWER[v.toLowerCase()];
    return null;
  }

  // Translate a key: current language → per-key fallback to en → the key.
  function t(key, params) {
    const d = dict(lang);
    let s = d ? d[key] : undefined;
    if (s == null) {
      const e = dict('en');
      s = e ? e[key] : undefined;
    }
    if (s == null) return key;
    return interpolate(s, params);
  }

  // Apply translations to marked-up elements under root:
  //   data-i18n              → textContent
  //   data-i18n-placeholder  → placeholder attribute
  //   data-i18n-title        → title attribute
  // (aria-label is intentionally not covered — see the report.)
  function apply(root) {
    const scope = root && root.querySelectorAll ? root : document;
    scope.querySelectorAll('[data-i18n]').forEach((el) => {
      el.textContent = t(el.getAttribute('data-i18n'));
    });
    scope.querySelectorAll('[data-i18n-placeholder]').forEach((el) => {
      el.setAttribute('placeholder', t(el.getAttribute('data-i18n-placeholder')));
    });
    scope.querySelectorAll('[data-i18n-title]').forEach((el) => {
      el.setAttribute('title', t(el.getAttribute('data-i18n-title')));
    });
  }

  function setHtmlLang() {
    try { document.documentElement.lang = lang; } catch (e) {}
  }

  // Resolve the language (stored choice → OS/browser → en), set <html lang>.
  // Does NOT touch the DOM text — the page calls apply() right after.
  function init() {
    try { stored = localStorage.getItem(STORAGE_KEY) || 'system'; } catch (e) { stored = 'system'; }
    lang = resolveStored(stored) || resolveFromNav();
    setHtmlLang();
  }

  // Persist a choice ('system' or a code), then apply it everywhere at once:
  // static markup via apply(), dynamic views via the page's re-render hook
  // (window.__i18nRerender, which each page defines to clear its render
  // signature guards and rebuild).
  function setLang(code) {
    stored = code || 'system';
    try { localStorage.setItem(STORAGE_KEY, stored); } catch (e) {}
    lang = resolveStored(stored) || resolveFromNav();
    setHtmlLang();
    apply(document);
    if (typeof window.__i18nRerender === 'function') {
      try { window.__i18nRerender(); } catch (e) { /* page hook must not break the switch */ }
    }
  }

  return {
    t: t,
    apply: apply,
    init: init,
    setLang: setLang,
    get lang() { return lang; },
    // the raw stored choice ('system' or a code) — what the picker shows
    get stored() { return stored; },
    supported: SUPPORTED.slice(),
  };
})();