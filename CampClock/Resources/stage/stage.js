// 캠핑장 무대. iTerm2 세션 패널(panel.html, commit f1c1f44)의 무대를 옮겨 왔다.
// 택배 상자·응답 대기 말풍선·무대 접기는 빼고, 앱(Swift)이 부르는 window.stage 제어만 더했다.
(function () {
  "use strict";
  var $ = function (id) { return document.getElementById(id); };
  var L = window.StageLogic, TIMES = L.TIMES;

  // --- 무대 그림: 시간대와 계절에 맞춰 캔버스 한 장에 그린다.
  // 아래부터 하늘(코드) → 풍경(계절 그림) + 시간대 빛 덮개 → 계절 효과(덮개 절반) → 스스로 빛나는 것(모닥불·반딧불이).
  // 별·달·해는 하늘에 있어 덮개를 받지 않는다. 마스코트는 캔버스 위 DOM이라 밤에도 밝다.
  // fireX·fireY는 풍경 그림에서 모닥불 불꽃 밑동의 가로·세로 비율, ground는 마스코트가 서는 땅 높이(아래에서) 비율이다.
  var MASCOT = { cellW: 38.5, fireX: 0.2755, fireY: 0.824, bgAspect: 594 / 96, ground: 0.1 };
  // 시계는 풍경 그림에서 텐트 왼쪽 빈자리(텐트 왼쪽 끝이 84/594)의 가운데에 선다. w는 회중시계 폭(px)이고,
  // 탁상시계 폭은 desk-clocks.js가 정한다(가장 넓어도 38px라 텐트에 닿지 않는다).
  var CLOCK = { x: 42 / 594, w: 30 };

  // 시간대마다: 하늘색(위·가운데·지평선), 해나 달(풍경 그림 기준 위치), 구름 색,
  // 풍경 덮개(shade로 어둡게 한 뒤 light로 물들임, [r, g, b, 불투명도]), 모닥불 켜짐
  var DAYPART = {
    morning: { sky: ["#86bde8", "#c4e0f0", "#ffdcb4"], sun: { x: .43, y: .2, r: 4.5, c: "#fff2c0" },
      cloud: "#fff7ec", shade: [40, 30, 60, 0], light: [255, 200, 140, .13], lit: 0 },
    afternoon: { sky: ["#4f9de0", "#8ec6ef", "#d4ecf8"], sun: { x: .55, y: .12, r: 4.5, c: "#fffbe2" },
      cloud: "#ffffff", shade: [40, 30, 60, 0], light: [255, 200, 140, 0], lit: 0 },
    dusk: { sky: ["#3d3f7c", "#c75d7e", "#ff9d52"], sun: { x: .5, y: .3, r: 6, c: "#ff7d3c" },
      cloud: "#f4ab9f", shade: [40, 22, 64, .3], light: [255, 126, 64, .2], lit: 1 },
    night: { sky: ["#0a0f26", "#17224a", "#2b3769"], moon: { x: .58, y: .14, r: 4, c: "#f3efcf" },
      cloud: null, shade: [8, 12, 40, .6], light: [70, 95, 170, .08], lit: 1 }
  };
  var SCENERY = {
    spring: "img/scenery-spring.png", summer: "img/scenery-summer.png",
    autumn: "img/scenery-autumn.png", winter: "img/scenery-winter.png"
  };
  // 계절 효과 중 떨어지는 것: 색, 낙하·옆 속도(px/s), 흔들림 폭(px)·빠르기(rad/s), 크기(px)
  var FALL = {
    petal: { c: ["#ffc6d6", "#ff9fbd", "#ffe4ec"], vy: [5, 9], vx: [3, 8], amp: [3, 6], sp: [1.6, 2.8], s: [2, 3] },
    leaf: { c: ["#e0662c", "#f0a43a", "#c2452a", "#d9b13b"], vy: [7, 12], vx: [1, 6], amp: [5, 9], sp: [1, 2], s: [3] },
    snow: { c: ["#ffffff", "#eef4ff"], vy: [5, 11], vx: [-1, 2], amp: [1.5, 3.5], sp: [1, 2], s: [1, 2, 2] }
  };
  var GUST_LEAF = ["#c6ef8f", "#a6de6e", "#e2f7a8"];  // 숲보다 밝아야 바람에 날리는 잎이 보인다
  // 모닥불 불꽃: 겉에서 안으로 겹친 물방울 모양 네 겹. 너비·높이는 바깥 불꽃 대비 비율이다.
  var FLAME = [
    { c: "#d9431e", w: 1, h: 1 }, { c: "#ff8c26", w: .8, h: .82 },
    { c: "#ffd23f", w: .55, h: .6 }, { c: "#fff4b8", w: .3, h: .32 }
  ];
  var SCENE_FADE_MS = 2500;
  // 봄·여름 들판의 들꽃 덤불(flowers.js). 텐트·모닥불·시계 자리를 피해 들판 오른쪽에 핀다.
  // ground는 덤불 밑동 높이(풍경 위에서부터 비율): 앞줄은 풀밭 앞 가장자리, 뒷줄은 조금 안쪽에 작게.
  var FLOWERS = window.STAGE_FLOWERS || {};
  var FLOWER_FIELD = { from: 0.35, to: 0.97, ground: 0.915, backGround: 0.885, backScale: 0.75 };
  // 겨울 풍경(297×48 기준)에서 눈 덮인 침엽수 세 그루의 꼭대기와 가지 폭에 맞춘다.
  var WINTER_FIRS = [
    { x: 7, y: 1.9, scale: 1.13, starY: 1.25 },
    { x: 58.2, y: 4.5, scale: .82, starY: -.6 },
    { x: 208.4, y: 8.8, scale: 1, starY: -.6 }
  ];
  var GARLANDS = [
    { span: 3.1, leftY: 6.5, rightY: 5.5, sag: 1.4, bulbs: 3 },
    { span: 5.9, leftY: 12.6, rightY: 11, sag: 2.1, bulbs: 4 },
    { span: 9, leftY: 19.3, rightY: 17.8, sag: 2.9, bulbs: 6 }
  ];

  // 앱이 정하는 값: 캔버스 해상도 배율(화면 배율 × 확대 배율), 장면 고정(풍경 선택·Debug 미리보기)
  var pixelRatio = null, force = {};
  function sceneAt(d) { return L.sceneAt(d, force); }

  // 그림은 크기와 상관없이 부드럽게 줄이고 늘린다(깍두기 없이). 원본은 기준 크기의 5~6배라 대부분 줄여 그린다.
  function smooth(g) {
    g.imageSmoothingEnabled = true;
    g.imageSmoothingQuality = "high";
  }

  function pick(list) { return list[Math.floor(Math.random() * list.length)]; }
  function between(range) { return range[0] + Math.random() * (range[1] - range[0]); }
  function hexRgb(hex) { var n = parseInt(hex.slice(1), 16); return [n >> 16, (n >> 8) & 255, n & 255]; }
  function rgba(rgb, a) { return "rgba(" + Math.round(rgb[0]) + "," + Math.round(rgb[1]) + "," + Math.round(rgb[2]) + "," + a + ")"; }

  var stageArt = (function () {
    var canvas = $("stage-art"), ctx = canvas.getContext("2d");
    var layer = document.createElement("canvas"), lctx = layer.getContext("2d");
    var W = 0, H = 0, dpr = 1, skies = {}, images = {}, clouds = [], stars = [], parts = [];
    var cur = null, prev = null, fadeAt = 0, lastDraw = -1e9;
    var motion = window.matchMedia ? matchMedia("(prefers-reduced-motion: reduce)") : null;

    // 풍경은 왼쪽 아래 기준 cover로 깐다. 마스코트의 땅 높이·모닥불 위치도 이 크기를 따른다.
    function bgSize() {
      var w = Math.max(canvas.clientWidth, canvas.clientHeight * MASCOT.bgAspect);
      return { w: w, h: w / MASCOT.bgAspect, y: canvas.clientHeight - w / MASCOT.bgAspect };
    }
    function still() { return !!(motion && motion.matches); }

    function resize() {
      var w = canvas.clientWidth, h = canvas.clientHeight, r = pixelRatio || window.devicePixelRatio || 1;
      if (w === W && h === H && r === dpr) return;
      W = w; H = h; dpr = r;
      canvas.width = layer.width = Math.round(W * dpr);
      canvas.height = layer.height = Math.round(H * dpr);
      skies = {};
      clouds = [];
      for (var i = 0; i < 4; i++) {
        clouds.push({ x: (i + Math.random() * .6) / 4 * W, y: 2 + Math.random() * H * .22, w: 12 + Math.random() * 10, sp: 1.2 + Math.random() * 1.5 });
      }
      stars = [];
      for (var j = 0; j < 26; j++) {
        stars.push({ x: Math.random() * W, y: Math.random() * H * .5, ph: Math.random() * 6.28, sp: 1 + Math.random() * 2 });
      }
    }

    // 덤불 자리는 계절마다 고정이다(다시 그려도 꽃이 옮겨 다니지 않는다)
    var flowerSpots = {};
    function seeded(seed) {
      return function () { seed = (seed * 16807) % 2147483647; return (seed - 1) / 2147483646; };
    }
    function flowerLayout(season) {
      var list = FLOWERS[season];
      if (!list || !list.length) return [];
      if (flowerSpots[season]) return flowerSpots[season];
      var rnd = seeded(season === "spring" ? 1103 : 2909), spots = [], x = FLOWER_FIELD.from;
      while (x < FLOWER_FIELD.to) {
        spots.push({ item: list[Math.floor(rnd() * list.length)], x: x, scale: 0.8 + rnd() * 0.35,
          back: rnd() < 0.35, flip: rnd() < 0.5 });
        x += 0.035 + rnd() * 0.045;
      }
      spots.sort(function (a, b) { return (b.back ? 1 : 0) - (a.back ? 1 : 0); });  // 뒷줄 먼저
      return (flowerSpots[season] = spots);
    }
    function drawFlowers(g, season, bg) {
      var k = bg.h / 48;
      flowerLayout(season).forEach(function (spot) {
        var im = image(spot.item.src);
        if (!im) return;
        var s = spot.scale * k * (spot.back ? FLOWER_FIELD.backScale : 1);
        var w = spot.item.w * s, h = spot.item.h * s;
        var x = spot.x * bg.w, y = bg.y + (spot.back ? FLOWER_FIELD.backGround : FLOWER_FIELD.ground) * bg.h;
        g.save();
        g.translate(x, y);
        if (spot.flip) g.scale(-1, 1);
        g.drawImage(im, -w / 2, -h, w, h);
        g.restore();
      });
    }

    function image(season) {
      var im = images[season];
      if (!im) {
        im = images[season] = new Image();
        im.onload = function () { draw(performance.now(), true); };
        im.src = SCENERY[season] || season;  // 계절 이름이면 풍경, 아니면 그림 경로(들꽃)
      }
      return im.complete && im.naturalWidth ? im : null;
    }

    // 하늘은 시간대마다 한 번 그려 두고 넘어갈 때 겹쳐 그린다
    function sky(time) {
      if (skies[time]) return skies[time];
      var c = skies[time] = document.createElement("canvas"), d = DAYPART[time], bg = bgSize();
      c.width = canvas.width; c.height = canvas.height;
      var g = c.getContext("2d");
      g.setTransform(dpr, 0, 0, dpr, 0, 0);
      var grad = g.createLinearGradient(0, 0, 0, H);
      grad.addColorStop(0, d.sky[0]); grad.addColorStop(.55, d.sky[1]); grad.addColorStop(1, d.sky[2]);
      g.fillStyle = grad;
      g.fillRect(0, 0, W, H);
      var b = d.sun || d.moon;
      if (b) {
        var bx = b.x * bg.w, by = Math.max(b.r + 1, bg.y + b.y * bg.h), rgb = hexRgb(b.c);
        var glow = g.createRadialGradient(bx, by, 0, bx, by, b.r * 4);
        glow.addColorStop(0, rgba(rgb, .45));
        glow.addColorStop(1, rgba(rgb, 0));
        g.fillStyle = glow;
        g.fillRect(bx - b.r * 4, by - b.r * 4, b.r * 8, b.r * 8);
        g.fillStyle = b.c;
        g.beginPath(); g.arc(bx, by, b.r, 0, Math.PI * 2); g.fill();
      }
      return c;
    }

    // 장면이 넘어가는 동안 각 시간대·계절의 비중. 넘어가지 않을 때는 지금 장면만 1이다.
    function weight(key, name, p) {
      return (prev && prev[key] === name ? 1 - p : 0) + (cur[key] === name ? (prev ? p : 1) : 0);
    }
    function mixDaypart(field, p) {
      var out = [0, 0, 0, 0];
      TIMES.forEach(function (t) {
        var w = weight("time", t, p), v = DAYPART[t][field];
        for (var i = 0; i < 4; i++) out[i] += w * v[i];
      });
      return out;
    }

    // --- 계절 효과
    function effectKind(s) {
      if (s.season === "summer") return s.time === "night" ? "firefly" : "breeze";
      return s.season === "spring" ? "petal" : s.season === "autumn" ? "leaf" : "snow";
    }
    function effectCount(kind) {
      var n = Math.max(10, Math.min(20, Math.round(W / 22)));
      return kind === "firefly" ? Math.round(n * .6) : n;
    }
    function spawn(kind, scattered) {
      var q = { base: kind, k: kind, ph: Math.random() * 6.28, fade: 1 };
      if (kind === "breeze") q.k = Math.random() < .4 ? "streak" : "gust";
      if (q.k === "streak") {
        q.len = 16 + Math.random() * 14; q.vx = 60 + Math.random() * 35; q.vy = 0;
        q.x = scattered ? Math.random() * W : -q.len - Math.random() * W * .6; q.y = 3 + Math.random() * H * .55;
      } else if (q.k === "gust") {
        q.vx = 26 + Math.random() * 18; q.vy = (Math.random() - .4) * 5; q.amp = 2 + Math.random() * 2;
        q.sp = 4 + Math.random() * 3; q.c = pick(GUST_LEAF); q.s = pick([2, 3]);
        q.x = scattered ? Math.random() * W : -4 - Math.random() * W * .4; q.y = 4 + Math.random() * H * .7;
      } else if (q.k === "firefly") {
        q.x = Math.random() * W; q.y = H * (.3 + Math.random() * .55);
        q.vx = (Math.random() - .5) * 8; q.vy = (Math.random() - .5) * 5; q.sp = 1.6 + Math.random() * 1.8;
        q.fade = scattered ? 1 : 0;
      } else {
        var f = FALL[q.k];
        q.vy = between(f.vy); q.vx = between(f.vx); q.amp = between(f.amp); q.sp = between(f.sp);
        q.c = pick(f.c); q.s = pick(f.s);
        q.x = Math.random() * (W + 20) - 20; q.y = scattered ? Math.random() * H : -3 - Math.random() * H * .6;
      }
      return q;
    }
    // 화면을 벗어난 것은 지금 계절의 것으로 다시 태어난다. 그래서 계절이 바뀌면 자연스럽게 섞여 넘어간다.
    function updateEffects(dt) {
      var kind = effectKind(cur), want = effectCount(kind), keep = [];
      parts.forEach(function (q) {
        var gone;
        if (q.k === "firefly") {
          q.vx = Math.max(-7, Math.min(7, q.vx + (Math.random() - .5) * 14 * dt));
          q.vy = Math.max(-4, Math.min(4, q.vy + (Math.random() - .5) * 10 * dt));
          q.x += q.vx * dt; q.y += q.vy * dt;
          // 가장자리에 닿으면 안쪽으로 돌린다 (부호만 뒤집으면 무작위 흔들림과 겹쳐 밖에 갇힐 수 있다)
          if (q.x < 0) q.vx = Math.abs(q.vx); else if (q.x > W) q.vx = -Math.abs(q.vx);
          if (q.y < H * .25) q.vy = Math.abs(q.vy); else if (q.y > H * .92) q.vy = -Math.abs(q.vy);
          q.fade = Math.max(0, Math.min(1, q.fade + (q.base === kind ? dt : -dt) / 1.2));
          gone = q.base !== kind && q.fade <= 0;
        } else {
          q.x += q.vx * dt; q.y += q.vy * dt;
          gone = q.y > H + 3 || q.x > W + 12 + (q.len || 0);
        }
        if (!gone) keep.push(q);
        else if (keep.length + 1 <= want) keep.push(spawn(kind, false));
      });
      while (keep.length < want) keep.push(spawn(kind, !parts.length));
      parts = keep;
    }
    // 계절 효과는 시간대 덮개를 절반만 받는다. 다 받으면 밤에는 눈·꽃잎이 풍경에 묻힌다.
    function effectTint(shade, light) {
      var cache = {};
      return function (hex) {
        if (cache[hex]) return cache[hex];
        var c = hexRgb(hex), s = shade[3] / 2, l = light[3] / 2;
        for (var i = 0; i < 3; i++) c[i] = (c[i] * (1 - s) + shade[i] * s) * (1 - l) + light[i] * l;
        return (cache[hex] = c);
      };
    }
    // 계절 효과·하늘·불은 모두 매끈한 곡선으로 그린다(깍두기 없이). 좌표를 픽셀에 맞춰 반올림하지 않는다.
    var TAU = Math.PI * 2;
    var treeStar = new Path2D("M0 -2.25 L.62 -.73 L2.22 -.63 L.98 .41 L1.36 2 L0 1.12 L-1.36 2 L-.98 .41 L-2.22 -.63 L-.62 -.73 Z");
    // 전구의 밝은 심과 색유리, 그 둘레의 빛 번짐을 한 번 만들어 돌려 쓴다.
    var bulbPaints = ["#ffbf46", "#ff625c", "#54dcc4", "#ffa64f"].map(function (color) {
      var rgb = hexRgb(color), paint = ctx.createRadialGradient(0, 0, 0, 0, 0, 2);
      paint.addColorStop(0, "#fff6ce");
      paint.addColorStop(.15, "#fff1c6");
      paint.addColorStop(.34, color);
      paint.addColorStop(.43, color);
      paint.addColorStop(.45, rgba(rgb, .45));
      paint.addColorStop(1, rgba(rgb, 0));
      return paint;
    });

    function drawTreeLights(t, opacity, bg) {
      var scale = bg.h / 48, calm = still();
      ctx.save();
      ctx.translate(0, bg.y);
      ctx.scale(scale, scale);
      WINTER_FIRS.forEach(function (tree, treeIndex) {
        ctx.save();
        ctx.translate(tree.x, tree.y);
        ctx.scale(tree.scale, tree.scale);
        GARLANDS.forEach(function (row, rowIndex) {
          var midY = (row.leftY + row.rightY) / 2;
          ctx.globalAlpha = opacity;
          ctx.strokeStyle = "rgba(104,78,41,.82)";
          ctx.lineWidth = .32;
          ctx.beginPath();
          ctx.moveTo(-row.span, row.leftY);
          ctx.quadraticCurveTo(0, midY + 2 * row.sag, row.span, row.rightY);
          ctx.stroke();
          for (var i = 0; i < row.bulbs; i++) {
            var u = (i + .25) / (row.bulbs - .5);
            var x = (2 * u - 1) * row.span;
            var y = row.leftY + (row.rightY - row.leftY) * u + 4 * row.sag * u * (1 - u);
            var index = i + 3 * rowIndex + treeIndex;
            var brightness = calm ? .87 : .73 + .27 * Math.sin(t * (1.7 + index % 3 * .3) + index * 2.4);
            ctx.save();
            ctx.translate(x, y + .25);
            ctx.globalAlpha = opacity * brightness;
            ctx.fillStyle = bulbPaints[index % bulbPaints.length];
            ctx.beginPath(); ctx.arc(0, 0, 2, 0, TAU); ctx.fill();
            ctx.restore();
          }
        });
        ctx.translate(0, tree.starY);
        ctx.globalAlpha = opacity;
        ctx.lineJoin = "round";
        ctx.lineWidth = .55;
        ctx.strokeStyle = "#996022";
        ctx.stroke(treeStar);
        ctx.fillStyle = "#ffd163";
        ctx.fill(treeStar);
        ctx.fillStyle = "#fff1ab";
        ctx.beginPath(); ctx.moveTo(0, -2.1); ctx.lineTo(.62, -.73); ctx.lineTo(0, .15); ctx.fill();
        ctx.restore();
      });
      ctx.restore();
    }

    function drawEffect(g, q, t, tint) {
      if (q.k === "streak") {  // 여름 낮 바람: 흐르는 가는 곡선
        var white = tint("#ffffff"), grad = g.createLinearGradient(q.x, 0, q.x + q.len, 0);
        grad.addColorStop(0, rgba(white, 0)); grad.addColorStop(.5, rgba(white, .7)); grad.addColorStop(1, rgba(white, 0));
        g.strokeStyle = grad; g.lineWidth = .8; g.lineCap = "round";
        g.beginPath();
        for (var i = 0; i <= q.len; i += 1.5) {
          var yy = q.y + Math.sin((q.x + i) * .22 + q.ph) * 1.3;
          if (i === 0) g.moveTo(q.x + i, yy); else g.lineTo(q.x + i, yy);
        }
        g.stroke();
        return;
      }
      var x = q.x + Math.sin(t * q.sp + q.ph) * q.amp;
      if (q.k === "gust") x = q.x;
      var y = q.k === "gust" ? q.y + Math.sin(t * q.sp + q.ph) * q.amp : q.y;
      g.fillStyle = rgba(tint(q.c), q.k === "snow" ? .92 : 1);
      g.beginPath();
      if (q.k === "snow") {
        g.arc(x, y, q.s * .55, 0, TAU);
      } else {
        // 꽃잎·잎은 돌면서 떨어지듯 기울며 납작해졌다 펴진다
        var turn = Math.sin(t * (q.sp || 1) * 2 + q.ph);
        g.ellipse(x, y, q.s * .6 * (.45 + .55 * Math.abs(turn)), q.s * .38, turn * 1.2 + q.ph, 0, TAU);
      }
      g.fill();
    }
    function drawFirefly(q, t) {
      var b = Math.sin(t * q.sp + q.ph), a = (b > 0 ? b * b : 0) * q.fade;
      if (a < .02) return;
      var glow = ctx.createRadialGradient(q.x, q.y, 0, q.x, q.y, 3);
      glow.addColorStop(0, "rgba(220,255,140," + (.55 * a).toFixed(3) + ")");
      glow.addColorStop(1, "rgba(205,255,120,0)");
      ctx.fillStyle = glow;
      ctx.beginPath(); ctx.arc(q.x, q.y, 3, 0, TAU); ctx.fill();
      ctx.fillStyle = "rgba(245,255,190," + a.toFixed(3) + ")";
      ctx.beginPath(); ctx.arc(q.x, q.y, .9, 0, TAU); ctx.fill();
    }

    // 구름: 납작한 타원 위에 둥근 뭉게 두 개
    function drawClouds(color, a, t) {
      if (!color || a <= 0) return;
      ctx.fillStyle = color;
      ctx.globalAlpha = .9 * a;
      clouds.forEach(function (c) {
        var x = still() ? c.x : (c.x + c.sp * t) % (W + c.w + 8) - c.w - 4, y = c.y, w = c.w;
        ctx.beginPath();
        ctx.ellipse(x + w / 2, y + 3.4, w / 2, 1.8, 0, 0, TAU);
        ctx.moveTo(x + w * .52, y + 2.6); ctx.arc(x + w * .34, y + 2.6, w * .18, 0, TAU);
        ctx.moveTo(x + w * .86, y + 2.4); ctx.arc(x + w * .64, y + 2.4, w * .22, 0, TAU);
        ctx.fill();
      });
      ctx.globalAlpha = 1;
    }

    function flame(cx, base, w, h, lean) {
      ctx.beginPath();
      ctx.moveTo(cx - w / 2, base);
      ctx.bezierCurveTo(cx - w * .62, base - h * .45, cx + lean - w * .18, base - h * .72, cx + lean, base - h);
      ctx.bezierCurveTo(cx + lean + w * .18, base - h * .72, cx + w * .62, base - h * .45, cx + w / 2, base);
      ctx.quadraticCurveTo(cx, base + w * .14, cx - w / 2, base);
      ctx.fill();
    }
    function drawFire(t, lit, bg) {
      var k = bg.h / 48;  // 무대 높이 48 기준 배율
      var cx = MASCOT.fireX * bg.w, base = bg.y + MASCOT.fireY * bg.h;
      var r = 24 * k, glow = ctx.createRadialGradient(cx, base - 4 * k, 0, cx, base - 4 * k, r);
      glow.addColorStop(0, "rgba(255,150,60," + (.32 * lit).toFixed(3) + ")");
      glow.addColorStop(1, "rgba(255,150,60,0)");
      ctx.globalCompositeOperation = "lighter";
      ctx.fillStyle = glow;
      ctx.beginPath(); ctx.arc(cx, base - 4 * k, r, 0, TAU); ctx.fill();
      ctx.globalCompositeOperation = "source-over";
      // 일렁임: 높이·기울기가 서로 다른 빠르기로 흔들린다
      var calm = still(), w = 10 * k, h = 12 * k;
      var stretch = calm ? 1 : 1 + .09 * Math.sin(t * 9.1) + .05 * Math.sin(t * 14.3 + 1);
      var lean = calm ? 0 : (Math.sin(t * 5.3) * .14 + Math.sin(t * 8.7 + 2) * .06) * w;
      ctx.globalAlpha = lit;
      FLAME.forEach(function (f, i) {
        ctx.fillStyle = f.c;
        flame(cx, base, w * f.w, h * f.h * (i ? stretch * (1 + i * .02) : stretch), lean * (1 - i * .18));
      });
      if (!calm) {
        for (var n = 0; n < 3; n++) {  // 위로 날아오르는 불티
          var ph = (t * .7 + n / 3) % 1;
          ctx.globalAlpha = lit * (1 - ph);
          ctx.fillStyle = "#ffcf5a";
          ctx.beginPath();
          ctx.arc(cx + Math.sin(ph * 6 + n * 2) * 3 * k, base - h - 2 * k - ph * 14 * k, (1 - ph * .5) * .7 * k, 0, TAU);
          ctx.fill();
        }
      }
      ctx.globalAlpha = 1;
    }

    function draw(now, force) {
      if (!force && now - lastDraw < 30) return;  // 무대 그림은 초당 30번이면 충분하다
      var dt = Math.min(.1, Math.max(0, now - lastDraw) / 1000);
      lastDraw = now;
      resize();
      if (!W || !H) return;
      var s = sceneAt(new Date());
      if (!cur) cur = s;
      else if (s.time !== cur.time || s.season !== cur.season) { prev = cur; cur = s; fadeAt = now; }
      var p = prev ? Math.min(1, (now - fadeAt) / SCENE_FADE_MS) : 1;
      if (p >= 1) prev = null;
      var from = prev || cur, t = now / 1000, bg = bgSize(), full = H >= 20;

      ctx.setTransform(1, 0, 0, 1, 0, 0);
      ctx.clearRect(0, 0, canvas.width, canvas.height);
      ctx.drawImage(sky(from.time), 0, 0);
      if (from.time !== cur.time) { ctx.globalAlpha = p; ctx.drawImage(sky(cur.time), 0, 0); ctx.globalAlpha = 1; }
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
      var night = weight("time", "night", p);
      if (night > 0) {
        ctx.fillStyle = "#fffbe8";
        stars.forEach(function (st) {
          ctx.globalAlpha = night * (still() ? .8 : .45 + .55 * (.5 + .5 * Math.sin(t * st.sp + st.ph)));
          ctx.beginPath(); ctx.arc(st.x, st.y, .55, 0, TAU); ctx.fill();
        });
        ctx.globalAlpha = 1;
      }
      TIMES.forEach(function (tm) { drawClouds(DAYPART[tm].cloud, weight("time", tm, p), t); });

      // 풍경을 따로 한 층에 그려 시간대 빛을 덮는다. 투명한 하늘 부분은 덮이지 않는다.
      lctx.setTransform(1, 0, 0, 1, 0, 0);
      lctx.clearRect(0, 0, layer.width, layer.height);
      lctx.setTransform(dpr, 0, 0, dpr, 0, 0);
      [from.season, cur.season].forEach(function (season, i) {
        if (i && season === from.season) return;
        var im = image(season);
        if (!im) return;
        smooth(lctx);
        lctx.globalAlpha = i ? p : 1;
        lctx.drawImage(im, 0, bg.y, bg.w, bg.h);
        drawFlowers(lctx, season, bg);
      });
      lctx.globalAlpha = 1;
      var shade = mixDaypart("shade", p), light = mixDaypart("light", p);
      lctx.globalCompositeOperation = "source-atop";
      if (shade[3] > 0) { lctx.fillStyle = rgba(shade, shade[3]); lctx.fillRect(0, 0, W, H); }
      if (light[3] > 0) { lctx.fillStyle = rgba(light, light[3]); lctx.fillRect(0, 0, W, H); }
      lctx.globalCompositeOperation = "source-over";
      ctx.drawImage(layer, 0, 0, W, H);

      var winter = weight("season", "winter", p);
      if (winter > 0 && image("winter")) drawTreeLights(t, winter, bg);
      if (full && !still()) updateEffects(dt);
      else parts = [];
      var tint = effectTint(shade, light);
      parts.forEach(function (q) { if (q.k !== "firefly") drawEffect(ctx, q, t, tint); });

      var lit = 0;
      TIMES.forEach(function (tm) { lit += weight("time", tm, p) * DAYPART[tm].lit; });
      if (full && lit > .01) drawFire(t, lit, bg);
      parts.forEach(function (q) { if (q.k === "firefly") drawFirefly(q, t); });
    }

    return {
      draw: draw,
      bgSize: bgSize,
      // 배율·장면이 바뀌면 하늘을 다시 그리고 바로 넘어가게 한다
      reset: function () { W = 0; cur = null; prev = null; },
      // 모닥불은 저녁과 밤에만 켜진다. 마스코트는 켜진 불에만 손을 쬔다.
      fireLit: function () { return DAYPART[(cur || sceneAt(new Date())).time].lit > 0; }
    };
  })();

  // --- 다솜은 무대를 걷고 쉬다가 저녁·밤에는 모닥불을 쬔다. 누르면 점프한다.
  var MASCOT_ANIM = {
    walk: { frames: [0, 1, 2, 3], ms: 150 }, idle: { frames: [4, 5], ms: 520 },
    sit: { frames: [6], ms: 1000 }, sleep: { frames: [7], ms: 1000 },
    jump: { frames: [10], ms: 1000 }, warm: { frames: [11, 12], ms: 420 }
  };

  var mascot = (function () {
    var stage = $("stage"), body = $("mascot");
    var x = null, dir = 1, mode = "idle", until = 0, target = 0, then = null;
    var jumpAt = -1e9, last = 0, raf = 0, paused = false;

    function bgWidth() { return stageArt.bgSize().w; }
    function maxX() { return Math.max(0, stage.clientWidth - MASCOT.cellW); }
    function set(m, ms) { mode = m; until = performance.now() + ms; }
    function walkTo(tx, next) { target = Math.min(maxX(), Math.max(0, tx)); then = next || null; mode = "walk"; }

    function onFire(px) { return Math.abs(px + MASCOT.cellW / 2 - MASCOT.fireX * bgWidth()) < 26; }
    // 모닥불 위에서는 쉬지 않는다. 불 위라면 비켜선 자리까지 걸어간 다음 쉰다.
    function rest(m, ms) {
      if (!onFire(x)) return set(m, ms);
      var tx = x, tries = 0;
      while (onFire(tx) && tries++ < 20) tx = Math.random() * maxX();
      walkTo(tx, { mode: m, ms: ms });
    }

    function choose() {
      var r = Math.random();
      if (r < 0.45) walkTo(Math.random() * maxX());
      else if (r < 0.65) rest("idle", 2000 + Math.random() * 2500);
      else if (r < 0.78) rest("sit", 3000 + Math.random() * 2500);
      else if (r < 0.88) rest("sleep", 6000 + Math.random() * 4000);
      // 불이 켜져 있으면(저녁·밤) 모닥불 왼쪽으로 걸어가 오른쪽을 보고 앞발을 쬔다
      else if (stageArt.fireLit()) walkTo(MASCOT.fireX * bgWidth() - MASCOT.cellW * 1.05, { mode: "warm", ms: 4000 + Math.random() * 3000 });
      else walkTo(Math.random() * maxX());
    }

    function step(now) {
      var dt = Math.min(0.05, (now - last) / 1000);
      last = now;
      if (x === null) x = Math.random() * maxX();
      x = Math.min(x, maxX());
      if (mode === "walk") {
        var d = target - x;
        if (Math.abs(d) < 0.5) {
          if (then) { set(then.mode, then.ms); then = null; } else choose();
        } else {
          dir = d > 0 ? 1 : -1;
          x += dir * Math.min(Math.abs(d), 15 * dt);
        }
      } else if (now > until || (mode === "warm" && !stageArt.fireLit())) choose();  // 아침이 와 불이 꺼지면 쬐기를 그만둔다
      var anim = MASCOT_ANIM[mode], jy = 0, jp = (now - jumpAt) / 500;
      if (jp < 1) { jy = -Math.sin(jp * Math.PI) * 13; anim = MASCOT_ANIM.jump; }
      // 잠들 때는 한 방향으로 웅크리고, 불을 쬘 때는 오른쪽 모닥불을 바라본다.
      var face = mode === "sleep" || mode === "warm" ? 1 : dir;
      var f = anim.frames[Math.floor(now / anim.ms) % anim.frames.length];
      body.style.bottom = (MASCOT.ground * bgWidth() / MASCOT.bgAspect).toFixed(2) + "px";
      body.style.backgroundPosition = (-f * MASCOT.cellW) + "px 0";
      // 크게 띄워도 한 칸씩 끊기지 않게 소수점 위치로 움직인다
      body.style.transform = "translate(" + x.toFixed(2) + "px," + jy.toFixed(2) + "px) scaleX(" + face + ")";
    }

    function loop(now) {
      raf = 0;
      if (paused || document.hidden || !stage.clientWidth) return;
      step(now);
      stageArt.draw(now);
      raf = requestAnimationFrame(loop);
    }

    function start() {
      if (raf || paused || document.hidden) return;
      last = performance.now();
      raf = requestAnimationFrame(loop);
    }

    function jump() {
      jumpAt = performance.now();
      if (mode === "sleep") set("idle", 1500);
    }

    document.addEventListener("visibilitychange", start);

    return {
      start: start,
      jump: jump,
      // 멈추면 마지막 장면을 그대로 둔다. 다시 시작할 때 바로 지금 시각의 장면을 한 번 그린다.
      pause: function (on) {
        paused = on;
        if (on) { if (raf) cancelAnimationFrame(raf); raf = 0; return; }
        stageArt.draw(performance.now(), true);
        start();
      },
      hit: function (px, py) {
        var r = body.getBoundingClientRect();
        return px >= r.left && px <= r.right && py >= r.top && py <= r.bottom;
      }
    };
  })();

  // --- 시계: 텐트 왼쪽 땅에 선 회중시계 또는 탁상시계(desk-clocks.js). 바늘·숫자는 이 Mac의 지금 시각이고,
  // 야광·백라이트는 무대의 시간대(밤)를 따른다. 잠자기에서 깨어난 뒤에도 금방 맞도록 몇 초마다 확인하고 분이 바뀔 때만 옮긴다.
  var clock = (function () {
    var pocket = $("stage-clock"), desk = $("desk-clock"), DESK = window.StageDeskClocks || {};
    var style = "pocket", shown = "";
    function current() { return style === "pocket" ? pocket : desk; }
    // 시계는 풍경 그림에 맞춰 자리와 땅 높이만 따라간다. 모양마다 폭이 달라도 같은 자리 가운데에 선다.
    function place() {
      var bg = stageArt.bgSize(), el = current(), w = style === "pocket" ? CLOCK.w : DESK[style].w;
      el.style.left = Math.round(CLOCK.x * bg.w - w / 2) + "px";
      el.style.bottom = Math.round(MASCOT.ground * bg.h) - 1 + "px";
    }
    function tick() {
      var d = new Date(), text = L.dateText(d), night = sceneAt(d).time === "night", el = current();
      if (style + text + night === shown) return;
      shown = style + text + night;
      if (style === "pocket") {
        var a = L.clockHands(d);
        $("clock-hour").setAttribute("transform", "rotate(" + a.hour + " 15 22)");
        $("clock-minute").setAttribute("transform", "rotate(" + a.minute + " 15 22)");
      } else {
        desk.querySelector("[data-digits]").innerHTML = DESK[style].digits(L.clockDigits(d));
      }
      el.setAttribute("aria-label", "지금 시각 " + text);
      el.classList.toggle("night", night);
    }
    // 모양 바꾸기. 탁상시계는 몸통을 한 번 그려 두고 숫자만 분마다 바꾼다.
    function setStyle(name) {
      name = L.clockStyleOf(name);
      if (name !== "pocket" && !DESK[name]) name = "pocket";
      if (name === style) return;
      style = name;
      pocket.hidden = style !== "pocket";
      desk.hidden = style === "pocket";
      if (style !== "pocket") {
        var s = DESK[style];
        desk.className = "desk-clock desk-" + style;
        desk.style.width = s.w + "px";
        desk.style.height = s.h + "px";
        desk.innerHTML = '<svg viewBox="0 0 ' + s.w + " " + s.h + '" aria-hidden="true">' + s.body + "</svg>";
      } else {
        desk.innerHTML = "";
      }
      place();
      shown = "";
      tick();
    }
    if (window.ResizeObserver) new ResizeObserver(place).observe($("stage"));
    window.addEventListener("resize", place);
    document.addEventListener("visibilitychange", tick);
    setInterval(tick, 5000);
    place();
    tick();
    return { tick: tick, setStyle: setStyle, refresh: function () { shown = ""; tick(); } };
  })();

  // --- 앱(Swift)이 evaluateJavaScript로 부르는 제어
  window.stage = {
    // 캔버스 해상도 배율 = 화면 배율 × 확대 배율. pageZoom만으로는 캔버스가 선명해지지 않을 수 있어 앱이 직접 알린다.
    setPixelRatio: function (r) {
      if (!(r > 0) || r === pixelRatio) return;
      pixelRatio = r;
      stageArt.draw(performance.now(), true);
    },
    setPaused: function (on) { mascot.pause(!!on); },
    // 잠자기에서 깨어나거나 시간대가 크게 바뀌었을 때 바로 지금 시각으로 다시 그린다
    refresh: function () { clock.refresh(); stageArt.draw(performance.now(), true); },
    // 짧은 클릭 위치(CSS px). 다솜 위면 점프하고 true를 돌려준다.
    tap: function (px, py) {
      if (!mascot.hit(px, py)) return false;
      mascot.jump();
      return true;
    },
    // 장면 고정. 빈 값은 지금 시각·날짜를 따른다(풍경 선택과 Debug 장면 미리보기).
    setScene: function (time, season) {
      force = { time: time || null, season: season || null };
      stageArt.reset();
      clock.refresh();
      stageArt.draw(performance.now(), true);
    },
    // 시계 모양: "pocket"(회중시계), "flip"·"radio"·"wood"(탁상시계). 모르는 값은 회중시계.
    setClockStyle: function (name) { clock.setStyle(name); },
    devicePixelRatio: function () { return window.devicePixelRatio; }
  };

  mascot.start();
})();
