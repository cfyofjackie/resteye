// Pose values and timings mirror Sources/RestEye/MascotMotion.swift and MascotStage.swift.
function createNotchMascot(canvas, reducedMotion) {
  const context = canvas.getContext('2d');
  if (!context) return () => {};

  const outline = new Path2D('M50 95 C23 95 2 91 6 66 C4 49 16 7 26 8 C37 2 40 20 50 20 C60 20 63 2 74 8 C84 7 96 49 94 66 C98 91 77 95 50 95 Z');
  const whiskers = new Path2D('M15 55 L21 58 M15 67 L21 64 M79 58 L85 55 M79 64 L85 67');
  const color = getComputedStyle(canvas).getPropertyValue('--cat').trim();
  const ink = '#1f1c17';
  const neutral = { eye: 0, gaze: 0, smile: 0.7, tilt: 0, lift: 0, scaleX: 1, scaleY: 1 };
  const ready = { eye: 1, gaze: 0, smile: 0.8, tilt: 0, lift: 0, scaleX: 1, scaleY: 1 };
  const blink = [[170, { eye: 0 }, 160], [360, { eye: 1 }, 900]];
  const cues = {
    greeting: {
      layout: [0, 26, 60],
      frames: [
        [400, { smile: 1, tilt: 0, lift: 0, scaleX: 1, scaleY: 1 }, 250],
        [380, { eye: 0.9 }, 300], [180, { gaze: 0.025 }, 120],
        [320, { tilt: 3 }, 500], [230, { gaze: -0.025 }, 120],
        [360, { tilt: -3 }, 550], [200, { gaze: 0 }], [300, { tilt: 0 }, 250], [180, { eye: 0 }]
      ]
    },
    prepare: { layout: [48, 76.5, 46], still: ready, frames: [[400, ready]] },
    distance: {
      layout: [49, 56, 60],
      still: { eye: 1, gaze: -0.025, smile: 0.6 },
      frames: [[340, { eye: 1, smile: 0.6, lift: 0, scaleX: 1, scaleY: 1 }], [200, { gaze: -0.025 }, 120], [340, { tilt: -3 }]]
    },
    closed: {
      layout: [0, 41, 84],
      still: { smile: 0.2 },
      frames: [[160, { gaze: 0 }], [280, { eye: 0, smile: 0.2 }, 200], [380, { tilt: -2, lift: 1, scaleX: 1, scaleY: 1 }]]
    },
    blinking: { layout: [0, 41, 70], frames: [[300, { ...ready, smile: 0.6 }, 450], ...blink, ...blink] },
    away: {
      layout: [0, 41, 78],
      frames: [
        [240, { eye: 0, gaze: 0, smile: 0.5, tilt: 0 }],
        [240, { lift: 2, scaleX: 1.025, scaleY: 0.955 }, 120],
        [420, { tilt: -3, lift: -3, scaleX: 0.97, scaleY: 1.035 }, 320],
        [420, { tilt: 3 }, 320],
        [500, { tilt: 0, lift: 0, scaleX: 1, scaleY: 1 }]
      ]
    },
    finished: {
      layout: [0, 41, 78],
      still: ready,
      frames: [[550, ready, 250], [200, { lift: 2, scaleY: 0.98 }, 100], [320, { lift: 0, scaleY: 1 }]]
    },
    sleeping: { frames: [[180, { ...neutral, smile: 0.2, tilt: -3, lift: 5 }]] }
  };

  let pose = { ...neutral, smile: 0.2, tilt: -4, lift: 12 };
  let layout = cues.greeting.layout;
  let animation;

  function draw() {
    const [x, y, size] = layout;
    const scale = size / 84;
    canvas.style.transform = `translate(${x - 42}px, ${y - 35 + pose.lift * size / 78}px) rotate(${pose.tilt}deg) scale(${scale * pose.scaleX}, ${scale * pose.scaleY})`;
    context.clearRect(0, 0, canvas.width, canvas.height);
    context.save();
    context.scale(canvas.width / 100, canvas.height / 100);
    context.fillStyle = color;
    context.fill(outline);
    context.strokeStyle = ink;
    context.lineWidth = 3.2;
    context.lineCap = 'round';
    context.stroke(whiskers);

    const eyeAlpha = Math.max(0, Math.min(1, (pose.eye - 0.06) / 0.08));
    context.globalAlpha = 1 - eyeAlpha;
    context.beginPath();
    for (const x of [29, 56]) {
      const control = 58 - 11 * pose.smile;
      context.moveTo(x, 58);
      context.bezierCurveTo(x + 4, control, x + 13, control, x + 17, 58);
    }
    context.stroke();

    context.globalAlpha = eyeAlpha;
    for (const x of [37.5, 64.5]) {
      // Match CatEyeOpening's curved eyelids while the pupils stay round.
      const left = x - 8.5;
      const right = x + 8.5;
      const top = 43 + 15 * (1 - pose.eye);
      const control = top - 11 * pose.smile * (1 - pose.eye);
      const span = 24 * pose.eye;
      context.save();
      context.beginPath();
      context.moveTo(left, top);
      context.bezierCurveTo(left + 4, control, right - 4, control, right, top);
      context.lineTo(right, top + span);
      context.bezierCurveTo(right - 4, control + span, left + 4, control + span, left, top + span);
      context.closePath();
      context.clip();
      context.beginPath();
      context.fillStyle = 'white';
      context.ellipse(x, 55, 8.5, 12, 0, 0, 2 * Math.PI);
      context.fill();
      context.clip();
      context.beginPath();
      context.fillStyle = '#1a1a1a';
      context.ellipse(x + pose.gaze * 100, 55, 3.75, 6.5, 0, 0, 2 * Math.PI);
      context.fill();
      context.restore();
    }
    context.restore();
  }

  function ease(elapsed, duration) {
    const t = Math.min(1, elapsed / duration);
    return t * t * (3 - 2 * t);
  }

  return (name, fresh = false) => {
    cancelAnimationFrame(animation);
    const cue = cues[name];
    if (fresh) pose = { ...neutral, smile: 0.2, tilt: -4, lift: 12 };
    const startLayout = layout;
    const endLayout = cue.layout ?? layout;
    if (reducedMotion.matches) {
      pose = { ...neutral, ...cue.still };
      layout = endLayout;
      draw();
      return;
    }

    let startPose = pose;
    let cursor = 0;
    const steps = cue.frames.map(([duration, change, hold = 0]) => {
      const next = { ...startPose, ...change };
      const step = { from: startPose, to: next, start: cursor, duration, end: cursor + duration + hold };
      cursor = step.end;
      startPose = next;
      return step;
    });
    const started = performance.now();

    function frame(now) {
      const elapsed = Math.max(0, now - started);
      const step = steps.find((step) => elapsed < step.end) ?? steps.at(-1);
      const progress = ease(elapsed - step.start, step.duration);
      pose = Object.fromEntries(Object.keys(step.to).map((key) => [key, step.from[key] + (step.to[key] - step.from[key]) * progress]));
      const layoutProgress = ease(elapsed, 340);
      layout = startLayout.map((value, index) => value + (endLayout[index] - value) * layoutProgress);
      draw();
      if (elapsed < Math.max(cursor, 340)) animation = requestAnimationFrame(frame);
    }

    frame(started);
  };
}
