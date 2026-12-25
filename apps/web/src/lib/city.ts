/**
 * The city on the public pages: a stylised Siliguri seen from above, drawn on a canvas.
 * Buildings lean away from the camera, so moving along the route feels like flying over it.
 * The colours are the sign colours from index.css, fixed because the sign is dark in both themes.
 */
const C = {
  ground: '#0a3d31',
  park: '#0e4d3c',
  parkRow: '#14604a',
  road: '#1a6351',
  side: '#062c23',
  tops: ['#125645', '#15604d', '#104e3f'],
  river: '#1b7c74',
  rail: '#2c7a67',
  cream: '#fff6da',
  mint: '#84f2d6',
  coral: '#fc6b3f',
  ink: '#1f130e',
  label: '#b9d9cf',
};

interface Pt {
  x: number;
  y: number;
}
interface Step extends Pt {
  a: number;
}
interface Building {
  x: number;
  y: number;
  w: number;
  d: number;
  h: number;
  top: string;
}

const PICKUP: Pt = { x: 1750, y: 420 };
const DROP: Pt = { x: 480, y: 980 };
const COLS = [900, 1200, 1460, 1750, 2050, 2330];
const ROWS = [140, 420, 700, 980, 1250];

const clamp = (n: number) => Math.min(1, Math.max(0, n));
const mix = (a: number, b: number, t: number) => a + (b - a) * t;
const ease = (t: number) => t * t * (3 - 2 * t);
/** How far p is between two moments of the story, eased. */
const between = (p: number, from: number, to: number) => ease(clamp((p - from) / (to - from)));

/** Straight streets with rounded corners, cut into even steps. */
function streetPath(points: Pt[], radius = 34): Step[] {
  const out: Step[] = [];
  const add = (x: number, y: number) => {
    const last = out.at(-1);
    if (last && Math.hypot(x - last.x, y - last.y) < 3) return;
    if (last) last.a = Math.atan2(y - last.y, x - last.x);
    out.push({ x, y, a: last?.a ?? 0 });
  };
  points.forEach((p, i) => {
    const prev = points[i - 1];
    const next = points[i + 1];
    if (!prev) return add(p.x, p.y);
    const inLen = Math.hypot(p.x - prev.x, p.y - prev.y);
    const cut = next ? radius : 0;
    const end = {
      x: p.x - ((p.x - prev.x) / inLen) * cut,
      y: p.y - ((p.y - prev.y) / inLen) * cut,
    };
    const start = out.at(-1)!;
    const straight = Math.hypot(end.x - start.x, end.y - start.y);
    const from = { x: start.x, y: start.y };
    for (let d = 5; d <= straight; d += 5) {
      add(mix(from.x, end.x, d / straight), mix(from.y, end.y, d / straight));
    }
    if (!next) return;
    const outLen = Math.hypot(next.x - p.x, next.y - p.y);
    const leave = {
      x: p.x + ((next.x - p.x) / outLen) * radius,
      y: p.y + ((next.y - p.y) / outLen) * radius,
    };
    for (let t = 0.1; t <= 1; t += 0.1) {
      const u = 1 - t;
      add(
        u * u * end.x + 2 * u * t * p.x + t * t * leave.x,
        u * u * end.y + 2 * u * t * p.y + t * t * leave.y,
      );
    }
  });
  return out;
}

const at = (path: Step[], t: number) => path[Math.round(clamp(t) * (path.length - 1))]!;

const TO_PICKUP = streetPath([
  { x: 2050, y: 980 },
  { x: 2050, y: 700 },
  { x: 1750, y: 700 },
  PICKUP,
]);
const TRIP = streetPath([
  PICKUP,
  { x: 1750, y: 700 },
  { x: 1200, y: 700 },
  { x: 1200, y: 980 },
  DROP,
]);

const riverX = (y: number) => 1345 - y * 0.12 + Math.sin(y / 170) * 55;

/** The same city every time: a small seeded generator instead of Math.random. */
function buildCity(): Building[] {
  let seed = 7;
  const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
  const out: Building[] = [];
  for (let c = 0; c < COLS.length - 1; c++) {
    for (let r = 0; r < ROWS.length - 1; r++) {
      const x0 = COLS[c]! + 30;
      const y0 = ROWS[r]! + 30;
      const cw = (COLS[c + 1]! - COLS[c]! - 60) / 3;
      const ch = (ROWS[r + 1]! - ROWS[r]! - 60) / 3;
      for (let i = 0; i < 9; i++) {
        const x = x0 + (i % 3) * cw + 5;
        const y = y0 + Math.floor(i / 3) * ch + 5;
        const w = cw - 10 - rnd() * 14;
        const d = ch - 10 - rnd() * 14;
        const h = 0.04 + rnd() ** 2 * 0.13;
        const top = C.tops[Math.floor(rnd() * 3)]!;
        if (rnd() < 0.1 || Math.abs(x + w / 2 - riverX(y + d / 2)) < 78) continue;
        out.push({ x, y, w, d, h, top });
      }
    }
  }
  // The terminal, and hangars beside the runway.
  for (const [x, y, w, d] of [
    [300, 1020, 150, 46],
    [470, 1036, 90, 60],
    [330, 1100, 60, 44],
    [250, 850, 80, 50],
    [160, 900, 60, 44],
  ] as const) {
    out.push({ x, y, w, d, h: 0.05, top: C.tops[1]! });
  }
  return out;
}

/** When each part of the story happens, as a share of the whole scroll. */
export const MOMENTS = [0.07, 0.25, 0.42, 0.6, 0.93] as const;

/** Where the camera looks: x, y and zoom at each moment. While driving it follows the car. */
function camera(p: number, car: Pt) {
  const keys: [number, number, number, number][] = [
    [0, 1330, 640, 0.78],
    [0.12, 1700, 470, 1.35],
    [0.28, 1750, 430, 1.75],
    [0.4, 1750, 480, 1.5],
    [0.46, car.x, car.y, 1.35],
    [0.9, car.x, car.y, 1.35],
    [1, 500, 960, 1.6],
  ];
  const i = Math.max(
    0,
    keys.findLastIndex((k) => k[0] <= p),
  );
  const a = keys[i]!;
  const b = keys[i + 1] ?? a;
  const t = b === a ? 0 : between(p, a[0], b[0]);
  return { x: mix(a[1], b[1], t), y: mix(a[2], b[2], t), z: mix(a[3], b[3], t) };
}

export interface CityOptions {
  /** 0 to 1 through the story, or null to keep driving the route by itself. */
  progress: (() => number) | null;
  /** Where on the canvas the camera's subject sits, as shares of width and height. */
  focus: () => [number, number];
}

/** Starts drawing; returns a function that stops. Pauses while off screen. */
export function drawCity(canvas: HTMLCanvasElement, { progress, focus }: CityOptions): () => void {
  const g = canvas.getContext('2d');
  if (!g) return () => undefined;
  const calm = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  const buildings = buildCity();
  const traffic = Array.from({ length: 16 }, (_, i) => ({
    row: i % 2 === 0,
    lane: i % 2 === 0 ? ROWS[(i / 2) % 5]! : COLS[((i - 1) / 2) % 6]!,
    offset: (i * 397) % 1500,
    speed: (i % 4 < 2 ? 1 : -1) * (45 + (i % 5) * 12),
  }));
  let w = 0;
  let h = 0;
  let p = progress?.() ?? 0;
  let frame = 0;
  let visible = false;
  let lastDrawn = -1;
  let before = 0;

  const size = () => {
    const dpr = Math.min(window.devicePixelRatio || 1, 1.75);
    w = canvas.clientWidth;
    h = canvas.clientHeight;
    canvas.width = Math.round(w * dpr);
    canvas.height = Math.round(h * dpr);
    g.setTransform(dpr, 0, 0, dpr, 0, 0);
    lastDrawn = -1;
  };

  function draw(now: number) {
    const secs = now / 1000;
    // By time, not by frame, so it feels the same on every screen.
    const catchUp = 1 - Math.exp(-Math.min(0.1, secs - before) * 9);
    before = secs;
    let car: Step;
    let cam: { x: number; y: number; z: number };
    if (progress) {
      const target = clamp(progress());
      p = calm || Math.abs(target - p) < 0.0004 ? target : mix(p, target, catchUp);
      if (calm && p === lastDrawn) return;
      car = p < 0.6 ? at(TO_PICKUP, between(p, 0.42, 0.57)) : at(TRIP, between(p, 0.6, 0.93));
      cam = camera(p, car);
    } else {
      if (calm && lastDrawn === 0) return;
      p = 0.75;
      // There and back forever, slowly; still for people who asked for less motion.
      const t = calm ? 0.35 : (secs / 46) % 1;
      car = at(TRIP, t);
      cam = { x: car.x, y: car.y, z: 1.15 };
      if (calm) p = 0;
    }
    lastDrawn = p;

    const z = cam.z * Math.max(w / 1500, 0.62);
    const [fx, fy] = focus();
    const ox = w * fx;
    const oy = h * fy;
    const sx = (x: number, up = 0) => ox + ((x - cam.x) * z) / (1 - up);
    const sy = (y: number, up = 0) => oy + ((y - cam.y) * z) / (1 - up);
    const line = (pts: Pt[], color: string, width: number, dash: number[] = []) => {
      g!.beginPath();
      pts.forEach((q, i) => (i ? g!.lineTo(sx(q.x), sy(q.y)) : g!.moveTo(sx(q.x), sy(q.y))));
      g!.strokeStyle = color;
      g!.lineWidth = width * z;
      g!.setLineDash(dash.map((d) => d * z));
      g!.stroke();
      g!.setLineDash([]);
    };

    g!.lineCap = 'round';
    g!.lineJoin = 'round';
    g!.fillStyle = C.ground;
    g!.fillRect(0, 0, w, h);

    // Tea gardens west of the town.
    g!.fillStyle = C.park;
    g!.fillRect(sx(-400), sy(-300), 1240 * z, 1040 * z);
    for (let y = -280; y < 730; y += 26) {
      line(
        [
          { x: -390, y },
          { x: 830, y: y + 14 },
        ],
        C.parkRow,
        5,
      );
    }
    g!.fillStyle = C.park;
    g!.fillRect(sx(-400), sy(1290), 1180 * z, 700 * z);
    for (let y = 1310; y < 1980; y += 26) {
      line(
        [
          { x: -390, y },
          { x: 770, y: y + 14 },
        ],
        C.parkRow,
        5,
      );
    }
    // River, railway, streets.
    line(
      Array.from({ length: 34 }, (_, i) => ({ x: riverX(i * 60 - 300), y: i * 60 - 300 })),
      C.river,
      88,
    );
    const rails = [
      { x: 2900, y: 1330 },
      { x: 700, y: 560 },
      { x: -400, y: 300 },
    ];
    line(rails, C.rail, 9);
    line(rails, C.ground, 5, [2, 13]);
    for (const x of COLS)
      line(
        [
          { x, y: -300 },
          { x, y: 1700 },
        ],
        C.road,
        30,
      );
    for (const y of ROWS)
      line(
        [
          { x: y === 980 ? 440 : 870, y },
          { x: 2900, y },
        ],
        C.road,
        30,
      );
    // The airport.
    line(
      [
        { x: 60, y: 1160 },
        { x: 640, y: 800 },
      ],
      C.road,
      46,
    );
    line(
      [
        { x: 90, y: 1141 },
        { x: 610, y: 819 },
      ],
      C.label,
      2.5,
      [24, 22],
    );

    // The route: planned as dashes once asked for, solid once driven.
    const asked = progress ? between(p, 0.07, 0.2) : 1;
    if (asked > 0) {
      line(TRIP.slice(0, Math.ceil(TRIP.length * asked)), C.cream, 5, [2, 16]);
    }
    const driven = progress ? between(p, 0.6, 0.93) : 1;
    if (driven > 0) {
      const upTo = progress ? Math.ceil(TRIP.length * driven) : TRIP.indexOf(car) + 1;
      if (upTo > 1) line(TRIP.slice(0, upTo), C.coral, 11);
    }

    if (!calm) {
      for (const v of traffic) {
        const span = 1500;
        const pos = (((v.offset + secs * v.speed) % span) + span) % span;
        const x = v.row ? 890 + pos : v.lane + (v.speed > 0 ? -7 : 7);
        const y = v.row ? v.lane + (v.speed > 0 ? 7 : -7) : pos - 60;
        g!.fillStyle = C.label;
        g!.beginPath();
        g!.roundRect(
          sx(x) - (v.row ? 9 : 4.5) * z,
          sy(y) - (v.row ? 4.5 : 9) * z,
          (v.row ? 18 : 9) * z,
          (v.row ? 9 : 18) * z,
          3 * z,
        );
        g!.fill();
      }
    }

    if (!progress || p > 0.4) drawCar(sx(car.x), sy(car.y), car.a, z);

    // Tall things last, nearest the camera on top.
    const far = (b: Building) => Math.hypot(b.x + b.w / 2 - cam.x, b.y + b.d / 2 - cam.y);
    const onScreen = buildings.filter((b) => {
      const x = sx(b.x + b.w / 2);
      const y = sy(b.y + b.d / 2);
      return x > -160 * z && x < w + 160 * z && y > -160 * z && y < h + 160 * z;
    });
    onScreen.sort((a, b) => far(b) - far(a));
    for (const b of onScreen) {
      const xs = [b.x, b.x + b.w, b.x + b.w, b.x];
      const ys = [b.y, b.y, b.y + b.d, b.y + b.d];
      g!.fillStyle = C.side;
      for (let i = 0; i < 4; i++) {
        const j = (i + 1) % 4;
        g!.beginPath();
        g!.moveTo(sx(xs[i]!), sy(ys[i]!));
        g!.lineTo(sx(xs[j]!), sy(ys[j]!));
        g!.lineTo(sx(xs[j]!, b.h), sy(ys[j]!, b.h));
        g!.lineTo(sx(xs[i]!, b.h), sy(ys[i]!, b.h));
        g!.fill();
      }
      g!.fillStyle = b.top;
      g!.fillRect(sx(b.x, b.h), sy(b.y, b.h), (b.w * z) / (1 - b.h), (b.d * z) / (1 - b.h));
    }

    const pins = progress ? between(p, 0.06, 0.13) : 1;
    if (pins > 0) {
      const approved = progress ? between(p, 0.27, 0.36) : 0;
      if (approved > 0 && approved < 1) {
        g!.globalAlpha = 1 - approved;
        ring(sx(PICKUP.x), sy(PICKUP.y), (20 + approved * 120) * z, C.mint, 8 * z);
        g!.globalAlpha = 1;
      }
      const drop = (1 - pins) * -90 * z;
      g!.globalAlpha = pins;
      g!.fillStyle = C.ground;
      g!.beginPath();
      g!.arc(sx(PICKUP.x), sy(PICKUP.y) + drop, 15 * z, 0, 7);
      g!.fill();
      ring(sx(PICKUP.x), sy(PICKUP.y) + drop, 15 * z, approved === 1 ? C.mint : C.cream, 7 * z);
      const s = 17 * z * (1 + 0.25 * (progress ? between(p, 0.92, 0.96) : 0));
      g!.fillStyle = C.coral;
      g!.beginPath();
      g!.roundRect(sx(DROP.x) - s, sy(DROP.y) + drop - s, s * 2, s * 2, 6 * z);
      g!.fill();
      g!.globalAlpha = 1;
      label('Sevoke Road', sx(PICKUP.x), sy(PICKUP.y) - 32 * z, C.cream, pins);
      label('Bagdogra Airport', sx(DROP.x), sy(DROP.y) + 48 * z, C.cream, pins);
    }
    label('Mahananda', sx(riverX(560)), sy(560), C.label, 0.8);
  }

  function ring(x: number, y: number, r: number, color: string, width: number) {
    g!.strokeStyle = color;
    g!.lineWidth = width;
    g!.beginPath();
    g!.arc(x, y, r, 0, 7);
    g!.stroke();
  }

  function label(text: string, x: number, y: number, color: string, alpha: number) {
    g!.globalAlpha = alpha;
    g!.font = "700 15px 'Overpass Variable', system-ui, sans-serif";
    g!.textAlign = 'center';
    g!.lineWidth = 5;
    g!.strokeStyle = C.ground;
    g!.strokeText(text, x, y);
    g!.fillStyle = color;
    g!.fillText(text, x, y);
    g!.globalAlpha = 1;
  }

  function drawCar(x: number, y: number, a: number, z: number) {
    g!.save();
    g!.translate(x, y);
    g!.rotate(a);
    g!.scale(z, z);
    const beam = g!.createLinearGradient(20, 0, 130, 0);
    beam.addColorStop(0, 'rgba(255,246,218,.5)');
    beam.addColorStop(1, 'rgba(255,246,218,0)');
    g!.fillStyle = beam;
    g!.beginPath();
    g!.moveTo(18, -7);
    g!.lineTo(130, -34);
    g!.lineTo(130, 34);
    g!.lineTo(18, 7);
    g!.fill();
    g!.fillStyle = C.cream;
    g!.beginPath();
    g!.roundRect(-23, -12, 46, 24, 8);
    g!.fill();
    g!.fillStyle = C.ink;
    g!.beginPath();
    g!.roundRect(4, -9, 8, 18, 3);
    g!.roundRect(-17, -9, 6, 18, 3);
    g!.fill();
    g!.restore();
  }

  const loop = (now: number) => {
    draw(now);
    frame = visible ? requestAnimationFrame(loop) : 0;
  };
  const seen = new IntersectionObserver(([entry]) => {
    visible = !!entry?.isIntersecting;
    if (visible && !frame) frame = requestAnimationFrame(loop);
  });
  const resized = new ResizeObserver(size);
  size();
  seen.observe(canvas);
  resized.observe(canvas);
  return () => {
    visible = false;
    cancelAnimationFrame(frame);
    seen.disconnect();
    resized.disconnect();
  };
}
