// Ambient cursor spotlight shared by homepage and download page.
const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');
const ambientBg = document.querySelector('.ambient-bg');

if (ambientBg && !reducedMotion.matches) {
  let pointerActive = false;
  window.addEventListener('pointermove', (event) => {
    if (event.pointerType !== 'mouse') return;
    ambientBg.style.setProperty('--mx', `${event.clientX}px`);
    ambientBg.style.setProperty('--my', `${event.clientY}px`);
    if (!pointerActive) {
      pointerActive = true;
      document.body.classList.add('has-pointer');
    }
  }, { passive: true });

  document.addEventListener('pointerleave', () => {
    pointerActive = false;
    document.body.classList.remove('has-pointer');
  });
}

// Interactive Notch Demo (homepage only).
const demo = document.querySelector('.demo');
const notch = document.querySelector('.notch');

if (demo && notch) {
  const trigger = document.querySelector('.notch-trigger');
  const panel = document.querySelector('.notch-panel');
  const companion = document.querySelector('.notch-companion');
  const session = document.querySelector('.notch-session');
  const sessionAction = document.querySelector('.session-action');
  const message = document.querySelector('.notch-message');
  const countdown = document.querySelector('.countdown');
  const status = document.querySelector('#rest-status');
  const playMascot = createNotchMascot(panel.querySelector('canvas'), reducedMotion);

  // The five entries and default durations follow NotchExperimentView and EyeRestSession.
  const activities = {
    distance: { preparation: '', stages: [['distance', 20]] },
    closed: { preparation: '准备闭眼小憩 · 10 秒', stages: [['closed', 10]] },
    blinking: { stages: [['blinking', 6]] },
    combined: { preparation: '望远 20 秒 → 闭眼 10 秒', stages: [['distance', 20], ['closed', 10]] },
    away: { preparation: '准备离屏休息 · 5 分钟', stages: [['away', 300]] }
  };

  let pinned = false;
  let phase = 'idle';
  let hoverTimer;
  let closeTimer;
  let sessionTimer;
  let finishTimer;
  let snoozeTimer;

  function keepsKeyboardFocus() {
    const focused = document.activeElement;
    return notch.contains(focused) && focused.matches(':focus-visible');
  }

  // Same quadratic shoulders and lower corners as NotchSurface. The mask also
  // limits pointer events to the visible shape throughout the width/height transition.
  function updateSurface() {
    const { width, height } = notch.getBoundingClientRect();
    if (!width || !height) return;
    const travel = Math.max(1, Math.min(300, demo.clientWidth - 12) - 197);
    const progress = Math.max(0, Math.min(1, (width - 197) / travel));
    const top = Math.min(6 + 8 * progress, width / 4, height / 3);
    const bottom = Math.min(12 + 10 * progress, (width - 2 * top) / 2, height - top);
    const right = width - top;
    notch.style.clipPath = `path("M 0 0 Q ${top} 0 ${top} ${top} V ${height - bottom} Q ${top} ${height} ${top + bottom} ${height} H ${right - bottom} Q ${right} ${height} ${right} ${height - bottom} V ${top} Q ${right} 0 ${width} 0 Z")`;
  }

  function openDemo() {
    const wasOpen = notch.classList.contains('is-open');
    const wasClosing = notch.classList.contains('is-closing');
    clearTimeout(closeTimer);
    demo.classList.add('has-interacted');
    if (!wasOpen || wasClosing) {
      notch.classList.remove('is-closing', 'is-rest');
      phase = 'idle';
      panel.dataset.phase = 'idle';
      companion.hidden = false;
      session.hidden = true;
      status.textContent = '';
      playMascot('greeting', !wasOpen);
    }
    notch.classList.add('is-open');
    trigger.setAttribute('aria-expanded', 'true');
    trigger.setAttribute('aria-label', '收起刘海');
    panel.inert = false;
  }

  function closeDemo() {
    if (!notch.classList.contains('is-open') || notch.classList.contains('is-closing')) return;
    clearTimeout(hoverTimer);
    clearTimeout(closeTimer);
    clearTimeout(finishTimer);
    clearInterval(sessionTimer);
    pinned = false;
    if (panel.contains(document.activeElement)) trigger.focus({ preventScroll: true });
    panel.inert = true;
    notch.classList.add('is-closing');
    playMascot('sleeping');

    function collapse() {
      notch.classList.remove('is-open', 'is-rest', 'is-closing');
      trigger.setAttribute('aria-expanded', 'false');
      trigger.setAttribute('aria-label', '展开刘海');
    }

    if (reducedMotion.matches) collapse();
    else closeTimer = setTimeout(collapse, 220);
  }

  function sessionCopy(kind, next, seconds) {
    switch (next) {
      case 'prepare':
        return [activities[kind].preparation, String(seconds), '稍后提醒'];
      case 'distance':
        return [
          kind === 'combined' ? '1/2 · 先看看真实的远处' : '现在看看真实的远处',
          `${seconds} 秒 · ${kind === 'combined' ? '接着闭眼 10 秒' : '不用盯着这里'}`,
          '结束这次计时'
        ];
      case 'closed':
        return [
          kind === 'combined' ? '2/2 · 现在轻轻闭眼' : '轻轻闭眼，小憩一会儿',
          `${seconds} 秒 · 不用用力，也不用看这里`,
          '结束这次计时'
        ];
      case 'away': {
        const time = [Math.floor(seconds / 60), seconds % 60].map((value) => String(value).padStart(2, '0')).join(':');
        return ['离开屏幕，走动一下', `${time} · 不用在这里等`, '结束这次计时'];
      }
      case 'blinking':
        return ['自然眨眨眼，放松一下', '轻轻闭合、睁开，不用用力', '结束示范'];
      default:
        return ['这次休息计时结束了', '还想休息的话，就再待一会儿', '收起来'];
    }
  }

  function startSession(kind, shouldFocus = true) {
    const activity = activities[kind];
    clearTimeout(snoozeTimer);
    clearTimeout(finishTimer);
    clearInterval(sessionTimer);
    openDemo();
    pinned = true;
    notch.classList.add('is-rest');
    session.hidden = false;
    phase = 'idle';
    const stages = kind === 'blinking' ? activity.stages : [['prepare', 3], ...activity.stages];
    const started = performance.now();
    session.dataset.activity = kind;

    function update() {
      let elapsed = (performance.now() - started) / 1000;
      let next = 'finished';
      let remaining = 0;
      for (const [stage, duration] of stages) {
        if (elapsed < duration) {
          next = stage;
          remaining = Math.ceil(duration - elapsed);
          break;
        }
        elapsed -= duration;
      }

      const [title, detail, action] = sessionCopy(kind, next, remaining);
      if (next !== phase) {
        phase = next;
        panel.dataset.phase = phase;
        session.toggleAttribute('data-preparing', phase === 'prepare');
        message.textContent = title;
        sessionAction.textContent = action;
        playMascot(phase);
        status.textContent = phase === 'prepare' ? (title || '准备倒计时，3 秒') : title;
        if (phase === 'finished') {
          clearInterval(sessionTimer);
          finishTimer = setTimeout(() => {
            pinned = false;
            if (!notch.matches(':hover') && !keepsKeyboardFocus()) closeDemo();
          }, 3000);
        }
      }
      if (countdown.textContent !== detail) countdown.textContent = detail;
      countdown.setAttribute('aria-hidden', String(phase === 'prepare'));
    }

    update();
    if (shouldFocus) sessionAction.focus({ preventScroll: true });
    companion.hidden = true;
    sessionTimer = setInterval(update, 100);
  }

  notch.addEventListener('pointerenter', (event) => {
    if (event.pointerType !== 'mouse' || (notch.classList.contains('is-open') && !notch.classList.contains('is-closing'))) return;
    clearTimeout(hoverTimer);
    hoverTimer = setTimeout(openDemo, 200);
  });

  notch.addEventListener('pointerleave', (event) => {
    if (event.pointerType !== 'mouse') return;
    clearTimeout(hoverTimer);
    if (!notch.classList.contains('is-open') || notch.classList.contains('is-closing')) return;
    hoverTimer = setTimeout(() => {
      if (!pinned && !keepsKeyboardFocus()) closeDemo();
    }, 350);
  });

  notch.addEventListener('focusout', (event) => {
    if (!pinned && !notch.classList.contains('is-closing') &&
        !notch.contains(event.relatedTarget) && !notch.matches(':hover')) closeDemo();
  });

  notch.addEventListener('keydown', (event) => {
    if (event.key !== 'Escape') return;
    event.preventDefault();
    closeDemo();
  });

  trigger.addEventListener('click', () => {
    clearTimeout(hoverTimer);
    if (notch.classList.contains('is-open') && !notch.classList.contains('is-closing')) {
      closeDemo();
    } else {
      pinned = true;
      openDemo();
    }
  });

  companion.addEventListener('click', (event) => {
    const choice = event.target.closest('[data-rest]');
    if (choice) startSession(choice.dataset.rest);
  });

  sessionAction.addEventListener('click', () => {
    if (phase === 'prepare') {
      const kind = session.dataset.activity;
      snoozeTimer = setTimeout(() => {
        if (!document.hidden && window.scrollY < 32) startSession(kind, false);
      }, 5 * 60 * 1000);
    }
    closeDemo();
  });

  demo.hidden = false;
  updateSurface();
  new ResizeObserver(updateSurface).observe(notch);
}
