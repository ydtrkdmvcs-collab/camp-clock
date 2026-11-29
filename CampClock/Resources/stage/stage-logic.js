// 무대의 시간 계산. 브라우저에서는 window.StageLogic, node 테스트에서는 module.exports로 쓴다.
(function (root) {
  var TIMES = ["morning", "afternoon", "dusk", "night"];
  var SEASONS = ["spring", "summer", "autumn", "winter"];
  // 시계 모양: 회중시계, 탁상시계(플립·라디오 LCD·나무 LED)
  var CLOCK_STYLES = ["pocket", "flip", "radio", "wood"];
  // 7세그먼트 획: a 위, b 오른쪽 위, c 오른쪽 아래, d 아래, e 왼쪽 아래, f 왼쪽 위, g 가운데
  var SEGMENTS = ["abcdef", "bc", "abdeg", "abcdg", "bcfg", "acdfg", "acdefg", "abc", "abcdefg", "abcdfg"];

  // 시간대: 아침 06–11시, 오후 11–17시, 저녁 17–19시, 밤 19–06시 (이 Mac의 시계)
  function timeOfDay(d) {
    var h = d.getHours();
    return h >= 6 && h < 11 ? "morning" : h >= 11 && h < 17 ? "afternoon" : h >= 17 && h < 19 ? "dusk" : "night";
  }

  // 계절: 봄 3–5월, 여름 6–8월, 가을 9–11월, 겨울 12–2월
  function seasonOf(d) { return SEASONS[Math.floor(((d.getMonth() + 10) % 12) / 3)]; }

  // force: { time, season } 중 올바른 값만 장면을 고정한다 (Debug 장면 미리보기)
  function sceneAt(d, force) {
    var f = force || {};
    return {
      time: TIMES.indexOf(f.time) >= 0 ? f.time : timeOfDay(d),
      season: SEASONS.indexOf(f.season) >= 0 ? f.season : seasonOf(d)
    };
  }

  // 시계 바늘 각도: 12시 방향이 0도, 시계 방향. 시침은 분에 따라 조금씩 움직이고 초침은 없다.
  function clockHands(d) {
    var m = d.getMinutes();
    return { hour: (d.getHours() % 12) * 30 + m / 2, minute: m * 6 };
  }

  function clockStyleOf(name) { return CLOCK_STYLES.indexOf(name) >= 0 ? name : "pocket"; }

  // 탁상시계 숫자: 24시간 두 자리 시·분
  function clockDigits(d) {
    return { hour: String(d.getHours()).padStart(2, "0"), minute: String(d.getMinutes()).padStart(2, "0") };
  }

  function sevenSegments(digit) { return /^[0-9]$/.test(digit) ? SEGMENTS[+digit] : ""; }

  function dateText(d) {
    return (d.getMonth() + 1) + "월 " + d.getDate() + "일 (" + "일월화수목금토".charAt(d.getDay()) + ") "
      + String(d.getHours()).padStart(2, "0") + ":" + String(d.getMinutes()).padStart(2, "0");
  }

  var api = { TIMES: TIMES, SEASONS: SEASONS, CLOCK_STYLES: CLOCK_STYLES, timeOfDay: timeOfDay, seasonOf: seasonOf,
    sceneAt: sceneAt, clockHands: clockHands, clockStyleOf: clockStyleOf, clockDigits: clockDigits,
    sevenSegments: sevenSegments, dateText: dateText };
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.StageLogic = api;
})(this);
