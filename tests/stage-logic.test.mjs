// 무대의 시간대·계절 판정과 시계 바늘 계산을 경계값으로 확인한다.
import { test } from "node:test";
import assert from "node:assert/strict";
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const logic = require("../CampClock/Resources/stage/stage-logic.js");

test("시간대: 아침 06–11시, 오후 11–17시, 저녁 17–19시, 밤 19–06시", () => {
  const hours = [0, 5, 6, 10, 11, 16, 17, 18, 19, 23];
  assert.deepEqual(
    hours.map((h) => logic.timeOfDay(new Date(2026, 0, 1, h, 59))),
    ["night", "night", "morning", "morning", "afternoon", "afternoon", "dusk", "dusk", "night", "night"]
  );
});

test("계절: 봄 3–5월, 여름 6–8월, 가을 9–11월, 겨울 12–2월", () => {
  assert.deepEqual(
    Array.from({ length: 12 }, (_, m) => logic.seasonOf(new Date(2026, m, 15))),
    ["winter", "winter", "spring", "spring", "spring", "summer",
     "summer", "summer", "autumn", "autumn", "autumn", "winter"]
  );
});

test("시계 바늘: 12시 방향 0도, 시침은 분을 따라 움직이고 초는 보지 않는다", () => {
  const times = [[0, 0, 0], [3, 0, 0], [12, 15, 0], [14, 30, 59], [23, 59, 59]];
  assert.deepEqual(
    times.map(([h, m, s]) => logic.clockHands(new Date(2026, 0, 1, h, m, s))),
    [{ hour: 0, minute: 0 }, { hour: 90, minute: 0 }, { hour: 7.5, minute: 90 },
     { hour: 75, minute: 180 }, { hour: 359.5, minute: 354 }]
  );
});

test("장면 고정: 올바른 값만 받아들인다", () => {
  const d = new Date(2026, 6, 1, 8, 0);
  assert.deepEqual(logic.sceneAt(d, {}), { time: "morning", season: "summer" });
  assert.deepEqual(logic.sceneAt(d, { time: "dusk", season: "winter" }), { time: "dusk", season: "winter" });
  assert.deepEqual(logic.sceneAt(d, { time: "noon", season: "monsoon" }), { time: "morning", season: "summer" });
});

test("시계 툴팁 날짜: 월 일 (요일) 시:분", () => {
  assert.equal(logic.dateText(new Date(2026, 10, 29, 7, 5)), "11월 29일 (일) 07:05");
});

test("시계 모양: 회중시계와 탁상시계 셋(플립·라디오·나무), 모르는 값은 회중시계", () => {
  assert.deepEqual(logic.CLOCK_STYLES, ["pocket", "flip", "radio", "wood"]);
  assert.deepEqual(logic.CLOCK_STYLES.map(logic.clockStyleOf), logic.CLOCK_STYLES);
  assert.equal(logic.clockStyleOf("cuckoo"), "pocket");
  assert.equal(logic.clockStyleOf(null), "pocket");
});

test("탁상시계 숫자: 24시간 두 자리 시·분, 초는 보지 않는다", () => {
  const times = [[0, 0, 0], [7, 5, 59], [12, 30, 0], [23, 59, 59]];
  assert.deepEqual(
    times.map(([h, m, s]) => logic.clockDigits(new Date(2026, 0, 1, h, m, s))),
    [{ hour: "00", minute: "00" }, { hour: "07", minute: "05" }, { hour: "12", minute: "30" }, { hour: "23", minute: "59" }]
  );
});

test("7세그먼트: 숫자마다 켜지는 획(a 위·b 오른쪽 위·c 오른쪽 아래·d 아래·e 왼쪽 아래·f 왼쪽 위·g 가운데)", () => {
  assert.deepEqual(
    "0123456789".split("").map(logic.sevenSegments),
    ["abcdef", "bc", "abdeg", "abcdg", "bcfg", "acdfg", "acdefg", "abc", "abcdefg", "abcdfg"]
  );
  assert.equal(logic.sevenSegments("x"), "");
});
