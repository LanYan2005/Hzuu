/* A single interruptible toast: transforms animate, layout changes once per message. */
(() => {
  'use strict';

  const island = document.getElementById('island');
  const surface = island?.querySelector('.island-surface');
  const content = island?.querySelector('.island-content');
  const label = content?.querySelector('span');
  const motion = window.IOSMotion;
  if (!island || !surface || !content || !label || !motion) return;

  const reduceMotion = window.matchMedia('(prefers-reduced-motion: reduce)');
  const measuringContext = document.createElement('canvas').getContext('2d');
  const pausedBy = new Set();
  const hiddenPose = { y: -12, scale: .8, opacity: 0 };
  const visiblePose = { y: 0, scale: 1, opacity: 1 };
  let generation = 0;
  let phase = 'hidden';
  let active = false;
  let requestedText = '';
  let renderedText = '';
  let width = 0;
  let requestedWidth = 0;
  let timer = 0;
  let deadline = 0;
  let remaining = 1800;
  let pending = Promise.resolve(true);

  function animated() {
    return !reduceMotion.matches && window.IOSUI?.getState?.().motion !== false;
  }

  function spring(element, target, response = .4, damping = .86) {
    return motion.spring(element, target, { response, damping, instant: !animated() });
  }

  function clearTimer() {
    if (timer) window.clearTimeout(timer);
    timer = 0;
  }

  function scheduleDismiss() {
    clearTimer();
    if (!active || phase !== 'shown' || pausedBy.size) return;
    const token = generation;
    deadline = performance.now() + remaining;
    timer = window.setTimeout(() => {
      timer = 0;
      if (active && token === generation) dismiss();
    }, remaining);
  }

  function pause(reason) {
    if (timer) remaining = Math.max(0, deadline - performance.now());
    pausedBy.add(reason);
    clearTimer();
  }

  function resume(reason) {
    pausedBy.delete(reason);
    scheduleDismiss();
  }

  function setAccessible(visible) {
    island.style.visibility = visible ? 'visible' : 'hidden';
    island.style.pointerEvents = visible ? 'auto' : 'none';
    island.setAttribute('aria-hidden', String(!visible));
    if ('inert' in island) island.inert = !visible;
  }

  // Text is measured once at the beginning of each distinct show request.
  // No layout reads occur inside the animation loop.
  function measure(text) {
    const textStyle = getComputedStyle(label);
    const contentStyle = getComputedStyle(content);
    const icon = content.querySelector('.icon');
    const iconWidth = icon ? parseFloat(getComputedStyle(icon).width) || 14 : 0;
    const padding = (parseFloat(contentStyle.paddingLeft) || 0) + (parseFloat(contentStyle.paddingRight) || 0);
    const gap = icon ? parseFloat(contentStyle.columnGap) || 6 : 0;
    const spacing = (parseFloat(textStyle.letterSpacing) || 0) * Math.max(0, Array.from(text).length - 1);
    measuringContext.font = textStyle.font || `${textStyle.fontWeight} ${textStyle.fontSize} ${textStyle.fontFamily}`;
    const textWidth = measuringContext.measureText(text).width + spacing;
    const available = Math.max(40, (island.parentElement.clientWidth || window.innerWidth) - 24);
    return Math.min(available, Math.max(80, Math.ceil(textWidth + iconWidth + gap + padding + 2)));
  }

  function resizeSurface(nextWidth, initial = false) {
    const currentScale = motion.snapshot(surface).scaleX ?? 1;
    const visualWidth = width * currentScale;
    width = nextWidth;
    island.style.width = `${width}px`;
    motion.set(surface, { scaleX: initial ? .74 : visualWidth / Math.max(1, width) });
    return spring(surface, { scaleX: 1 }, .36, .88);
  }

  function show(value) {
    const text = String(value ?? '').trim();
    if (!text) return dismiss();
    remaining = Array.from(text).length > 18 ? 2400 : 1800;
    clearTimer();

    // A repeated message extends its stay without restarting its entrance.
    if (active && text === requestedText) {
      scheduleDismiss();
      return pending;
    }

    const token = ++generation;
    const wasHidden = phase === 'hidden';
    active = true;
    requestedText = text;
    requestedWidth = measure(text);
    phase = 'entering';
    setAccessible(true);

    pending = (async () => {
      if (wasHidden) {
        motion.set(island, hiddenPose);
        motion.set(content, { y: 0, opacity: 1 });
        label.textContent = renderedText = text;
        await Promise.all([
          spring(island, visiblePose),
          resizeSurface(requestedWidth, true)
        ]);
      } else {
        // Retargeting keeps the outer capsule at its current position/velocity.
        const entrance = spring(island, visiblePose);
        if (renderedText !== text) {
          await spring(content, { y: 2, opacity: 0 }, .15, 1);
          if (!active || token !== generation) return false;
          label.textContent = renderedText = text;
          const expansion = resizeSurface(requestedWidth);
          motion.set(content, { y: -2, opacity: 0 });
          await Promise.all([entrance, expansion, spring(content, { y: 0, opacity: 1 }, .23, 1)]);
        } else {
          await Promise.all([
            entrance,
            spring(surface, { scaleX: 1 }, .36, .88),
            spring(content, { y: 0, opacity: 1 }, .23, 1)
          ]);
        }
      }
      if (!active || token !== generation) return false;
      phase = 'shown';
      scheduleDismiss();
      return true;
    })();
    return pending;
  }

  function dismiss() {
    clearTimer();
    if (!active && (phase === 'hidden' || phase === 'exiting')) return pending;
    const token = ++generation;
    active = false;
    phase = 'exiting';
    island.style.pointerEvents = 'none';
    pausedBy.clear();
    pending = (async () => {
      await Promise.all([
        spring(island, hiddenPose, .32, .9),
        spring(surface, { scaleX: .74 }, .32, .9)
      ]);
      if (active || token !== generation) return false;
      phase = 'hidden';
      setAccessible(false);
      return true;
    })();
    return pending;
  }

  function finishForReducedMotion() {
    if (animated() || phase === 'hidden') return;
    ++generation;
    clearTimer();
    if (active) {
      label.textContent = renderedText = requestedText;
      width = requestedWidth;
      island.style.width = `${width}px`;
      motion.set(island, visiblePose);
      motion.set(surface, { scaleX: 1 });
      motion.set(content, { y: 0, opacity: 1 });
      phase = 'shown';
      setAccessible(true);
      scheduleDismiss();
    } else {
      motion.set(island, hiddenPose);
      motion.set(surface, { scaleX: .74 });
      motion.set(content, { y: 0, opacity: 1 });
      phase = 'hidden';
      setAccessible(false);
    }
    pending = Promise.resolve(true);
  }

  island.addEventListener('pointerenter', event => { if (event.pointerType !== 'touch') pause('hover'); });
  island.addEventListener('pointerleave', () => resume('hover'));
  island.addEventListener('focusin', () => pause('focus'));
  island.addEventListener('focusout', event => { if (!island.contains(event.relatedTarget)) resume('focus'); });
  if (reduceMotion.addEventListener) reduceMotion.addEventListener('change', finishForReducedMotion);
  else reduceMotion.addListener(finishForReducedMotion);
  new MutationObserver(finishForReducedMotion).observe(document.body, { attributes: true, attributeFilter: ['class'] });

  motion.set(island, hiddenPose);
  motion.set(surface, { scaleX: .74 });
  motion.set(content, { y: 0, opacity: 1 });
  setAccessible(false);
  window.IOSToast = { show, dismiss, isVisible: () => active };
})();
