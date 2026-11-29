// 탁상시계 세 가지(플립·라디오 LCD·나무 LED)의 SVG. 시계 모듈(stage.js)이 고른 모양을 회중시계 자리에 세운다.
// 크기는 기준 px이고, 숫자는 7세그먼트도 둥근 끝 선으로 그린다(픽셀 사각형 없이).
(function () {
  "use strict";
  var L = window.StageLogic;

  var GLOW = '<filter id="desk-glow" x="-50%" y="-50%" width="200%" height="200%">'
    + '<feGaussianBlur stdDeviation=".7" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>'
    + '<filter id="desk-soft" x="-50%" y="-50%" width="200%" height="200%">'
    + '<feGaussianBlur stdDeviation="1.4" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>'
    + '<linearGradient id="desk-body" x1="0" y1="0" x2="0" y2="1"><stop offset="0" class="b-hi"/><stop offset="1" class="b-lo"/></linearGradient>';

  function line(p, cls) {
    return '<line class="' + cls + '" x1="' + p[0] + '" y1="' + p[1] + '" x2="' + p[2] + '" y2="' + p[3] + '"/>';
  }

  // 한 칸의 획 좌표. g는 획 사이 틈
  function segmentLines(x, y, w, h, g) {
    var m = y + h / 2;
    return {
      a: [x + g, y, x + w - g, y], b: [x + w, y + g, x + w, m - g], c: [x + w, m + g, x + w, y + h - g],
      d: [x + g, y + h, x + w - g, y + h], e: [x, m + g, x, y + h - g], f: [x, y + g, x, m - g], g: [x + g, m, x + w - g, m]
    };
  }

  // "HHMM" 네 칸과 가운데 콜론. o: { x, y, w, h, g, pair(칸 사이), colon(콜론 자리), dot, ghost(꺼진 획 보임), skew(도) }
  function sevenSeg(digits, o) {
    var out = "", x = o.x;
    for (var i = 0; i < 4; i++) {
      // "1"은 오른쪽 획만 켜져 앞이 비어 보이므로 칸 가운데로 옮긴다
      var dx = digits[i] === "1" ? -o.w / 2 : 0;
      var lines = segmentLines(x + dx, o.y, o.w, o.h, o.g), on = L.sevenSegments(digits[i]);
      for (var k in lines) {
        if (on.indexOf(k) >= 0) out += line(lines[k], "seg on");
        else if (o.ghost) out += line(lines[k], "seg off");
      }
      x += o.w + (i === 1 ? o.colon : o.pair);
      if (i === 1) {
        var cx = x - o.colon / 2;
        out += '<circle class="dot" cx="' + cx + '" cy="' + (o.y + o.h * .3) + '" r="' + o.dot + '"/>'
          + '<circle class="dot" cx="' + cx + '" cy="' + (o.y + o.h * .72) + '" r="' + o.dot + '"/>';
      }
    }
    if (!o.skew) return out;
    // skewX는 y에 비례해 밀리므로 숫자 밑줄 높이만큼 되돌려 제자리에서 기울인다
    var t = Math.tan(o.skew * Math.PI / 180);
    return '<g transform="translate(' + (-t * (o.y + o.h)).toFixed(2) + ' 0) skewX(' + o.skew + ')">' + out + "</g>";
  }

  var STYLES = {
    // 플립: 크림색 몸통에 시·분 넘김 카드 두 장
    flip: {
      w: 36, h: 26,
      body: '<defs>' + GLOW
        + '<linearGradient id="desk-card" x1="0" y1="0" x2="0" y2="1"><stop offset="0" class="c-hi"/><stop offset=".5" class="c-mid"/>'
        + '<stop offset=".5" class="c-lo"/><stop offset="1" class="c-lo2"/></linearGradient></defs>'
        + '<ellipse class="ground" cx="18" cy="24.6" rx="15" ry="1.3"/>'
        + '<rect class="foot" x="5" y="20.5" width="5" height="3.6" rx="1.4"/><rect class="foot" x="26" y="20.5" width="5" height="3.6" rx="1.4"/>'
        + '<rect class="body" x="1" y="3" width="34" height="19" rx="5"/>'
        + '<path class="shine" d="M4.5 5.6Q5.2 4.4 7.5 4.3"/>'
        + '<rect class="card" x="3.6" y="6" width="13.6" height="13" rx="2.2"/><rect class="card" x="18.8" y="6" width="13.6" height="13" rx="2.2"/>'
        + '<g class="lit" data-digits></g>'
        + '<line class="split" x1="3.6" y1="12.5" x2="17.2" y2="12.5"/><line class="split" x1="18.8" y1="12.5" x2="32.4" y2="12.5"/>'
        + '<circle class="hinge" cx="3.6" cy="12.5" r=".8"/><circle class="hinge" cx="17.2" cy="12.5" r=".8"/>'
        + '<circle class="hinge" cx="18.8" cy="12.5" r=".8"/><circle class="hinge" cx="32.4" cy="12.5" r=".8"/>',
      digits: function (t) {
        return '<text class="num" x="10.4" y="16.1">' + t.hour + '</text><text class="num" x="25.6" y="16.1">' + t.minute + "</text>";
      }
    },
    // 라디오 LCD: 올리브색 몸통·손잡이·다이얼. 밤에는 LCD 백라이트가 회중시계 야광과 같은 민트로 켜진다
    radio: {
      w: 38, h: 27,
      body: '<defs>' + GLOW
        + '<radialGradient id="desk-knob" cx=".35" cy=".35" r=".8"><stop offset="0" class="k-hi"/><stop offset="1" class="k-lo"/></radialGradient></defs>'
        + '<ellipse class="ground" cx="19" cy="25.7" rx="16" ry="1.3"/>'
        + '<path class="handle-edge" d="M8.5 9.5C8.5 2.2 29.5 2.2 29.5 9.5"/><path class="handle" d="M8.5 9.5C8.5 2.2 29.5 2.2 29.5 9.5"/>'
        + '<rect class="foot" x="4" y="22" width="5" height="3" rx="1.2"/><rect class="foot" x="29" y="22" width="5" height="3" rx="1.2"/>'
        + '<rect class="body" x="1" y="8" width="36" height="16" rx="4"/>'
        + '<path class="shine" d="M3.6 10.6Q4.3 9.4 6.6 9.3"/>'
        + '<rect class="lcd" x="3.8" y="10.6" width="23.6" height="10.8" rx="1.8"/>'
        + '<g class="lit" data-digits></g>'
        + '<circle class="knob" cx="32.4" cy="14" r="2.7"/><line class="knob-mark" x1="32.4" y1="14" x2="32.4" y2="11.9"/>'
        + '<circle class="hole" cx="30.8" cy="19.6" r=".55"/><circle class="hole" cx="32.4" cy="19.6" r=".55"/><circle class="hole" cx="34" cy="19.6" r=".55"/>',
      digits: function (t) {
        return sevenSeg(t.hour + t.minute, { x: 6.3, y: 12.3, w: 3.4, h: 7.4, g: .8, pair: 1.7, colon: 2.8, dot: .6, ghost: true, skew: -6 });
      }
    },
    // 나무 LED: 호두나무 토막 속에서 숫자가 비친다. 밤에는 모닥불 같은 주황으로 빛난다
    wood: {
      w: 38, h: 19,
      body: '<defs>' + GLOW + '</defs>'
        + '<ellipse class="ground" cx="19" cy="17.6" rx="17" ry="1.3"/>'
        + '<rect class="body" x="1" y="2.5" width="36" height="15" rx="3.2"/>'
        + '<path class="grain" d="M2.5 6.5C9 5 14 8 21 6.3S31 5 35.5 6"/><path class="grain" d="M2.5 14.2C8 15.4 15 12.8 22 14.4S31 15.6 35.5 14"/>'
        + '<path class="top" d="M3.6 3.4H34.4"/>'
        + '<g class="lit led" data-digits></g>',
      digits: function (t) {
        return sevenSeg(t.hour + t.minute, { x: 5.7, y: 6, w: 4.6, h: 8, g: .9, pair: 2.4, colon: 3.4, dot: .65 });
      }
    }
  };

  window.StageDeskClocks = STYLES;
})();
