// MarkdownFu reader script. Runs in an isolated content world injected by the
// app; the document itself can never run scripts (see the page's CSP).
(() => {
  'use strict';

  const CONTENT_ID = '__mdfu_content__';
  let restoreState = null;
  let userMoved = false;

  const content = () => document.getElementById(CONTENT_ID);
  const maxScroll = () => Math.max(0, document.documentElement.scrollHeight - window.innerHeight);

  // Remember the nearest heading at or above the top of the viewport, plus the
  // relative position as a fallback for when that heading disappears.
  function capture() {
    const y = window.scrollY;
    if (y <= 0) return { atTop: true };
    let anchor = null;
    for (const h of content().querySelectorAll('h1[id],h2[id],h3[id],h4[id],h5[id],h6[id]')) {
      const top = h.getBoundingClientRect().top;
      if (top <= 1) anchor = { id: h.id, offset: top };
      else break;
    }
    const max = maxScroll();
    return { atTop: false, anchor, fraction: max > 0 ? y / max : 0 };
  }

  function restore(state) {
    if (!state || state.atTop) {
      window.scrollTo(window.scrollX, 0);
      return;
    }
    if (state.anchor) {
      const el = document.getElementById(state.anchor.id);
      if (el) {
        window.scrollTo(window.scrollX, window.scrollY + el.getBoundingClientRect().top - state.anchor.offset);
        return;
      }
    }
    window.scrollTo(window.scrollX, state.fraction * maxScroll());
  }

  function showAlt(img) {
    const span = document.createElement('span');
    span.className = 'img-alt';
    span.title = 'Image not shown';
    span.textContent = img.alt || 'Image not shown';
    img.replaceWith(span);
  }

  function wireImages() {
    for (const img of content().querySelectorAll('img')) {
      img.addEventListener('error', () => showAlt(img), { once: true });
      // Images change layout as they load: keep the reader anchored until they move.
      img.addEventListener('load', () => { if (!userMoved && restoreState) restore(restoreState); }, { once: true });
    }
  }

  function update(html, first) {
    const state = first ? null : capture();
    content().innerHTML = html;
    restoreState = state;
    userMoved = false;
    wireImages();
    if (!first) restore(state);
    return true;
  }

  function scrollToAnchor(id) {
    if (id === '') {
      window.scrollTo(window.scrollX, 0);
      return true;
    }
    const el = document.getElementById(id) || document.getElementsByName(id)[0];
    if (!el) return false;
    el.scrollIntoView({ block: 'start' });
    return true;
  }

  for (const type of ['wheel', 'keydown', 'mousedown', 'touchstart']) {
    window.addEventListener(type, () => { userMoved = true; }, { passive: true, capture: true });
  }

  function onLinkClick(event) {
    if (!(event.target instanceof Element)) return;
    const link = event.target.closest('a[href]');
    if (!link) return;
    event.preventDefault();
    window.webkit.messageHandlers.mdfu.postMessage({ type: 'link', href: link.getAttribute('href') });
  }
  document.addEventListener('click', onLinkClick, true);
  document.addEventListener('auxclick', onLinkClick, true);

  window.MarkdownFu = { update, scrollToAnchor };
})();
