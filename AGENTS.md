# Camp Clock

바탕화면 캠핑장 시계(macOS 메뉴 막대 앱). 용어는 `GLOSSARY.md`, 구조 결정은 `docs/adr/`.
플랜은 planbase의 `camp-clock` 프로젝트에 있다(개요 `Camp Clock 구현 플랜`). planbase 도구(`pb_*`)로 읽는다. 도구가 없으면 찾지 않고 저장소의 코드와 문서로 일한다.

## Privacy
- 개인 식별 정보 금지: 운영자의 실명, 개인 GitHub 계정명, Mac 사용자 이름, 개인 이메일을 코드·문서·테스트 예시·커밋 작성자에 쓰지 않는다. 경로는 `~/…`, `{VAULT}/…`, `{CODE_ROOT}/…`로 쓰고, 예시 계정은 `demo-user`처럼 중립 이름을 쓴다. Git 작성자는 이 저장소에 설정된 `ydtrkdmvcs-collab`(noreply 이메일)을 그대로 쓴다.

## Build
- `project.yml`이 원본이다. `.xcodeproj`는 `xcodegen generate`로 만들고 커밋하지 않는다
- 테스트: `xcodebuild test -project CampClock.xcodeproj -scheme CampClock -destination 'platform=macOS' -derivedDataPath build/DerivedData`, `node --test tests/*.test.mjs`
- 무대 코드는 `CampClock/Resources/stage/`. 시간 계산은 `stage-logic.js`에 두고 node로 테스트한다
- Debug 메뉴 `장면 미리보기`로 시간대·계절 16조합을 확인한다. Debug 실행 인자 `-debugPreviewTime afternoon`으로 시간대를 고정할 수 있다
- 무대는 매끈한 일러스트 그림체다(픽셀 아트·깍두기 금지). 코드로 그리는 효과도 픽셀 사각형 대신 곡선·원으로 그린다
- 무대 그림(풍경·다솜·들꽃)은 `design/` 원본에서 `.venv/bin/python tools/build_stage_art.py`로 만든다(`.venv`에 pillow·numpy·scipy). 결과 PNG를 손으로 고치지 않는다

## Deploy
- Developer ID 배포는 `scripts/release.sh`(공증·appcast·GitHub Release까지)를 쓴다. 새 버전은 `project.yml`의 `MARKETING_VERSION`·`CURRENT_PROJECT_VERSION`을 올리고 `release-notes/<버전>.md`를 쓴 뒤 커밋·push하고 실행한다. 절차 원본은 planbase의 프로젝트 `binbuzz`에 있는 출시 가이드 `Developer ID 직접 배포 가이드`다
- Team ID `D64SJ7SD3Z`, identity `Developer ID Application: YoungWon Studio (D64SJ7SD3Z)`, Keychain profile `notchbox-notary`. Apple ID나 profile 이름을 추정하지 않는다
- macOS 13+, `ENABLE_HARDENED_RUNTIME=YES`, App Sandbox 켬(+ `network.client`, WebKit 필요). Release에 `get-task-allow=true`가 있으면 배포하지 않는다
- 공증 `Accepted`, staple 검증, Gatekeeper `Notarized Developer ID`, SHA-256까지 확인한 DMG만 배포한다

## Updates
- Sparkle 2(SPM). `SUFeedURL`은 `https://github.com/ydtrkdmvcs-collab/camp-clock/releases/latest/download/appcast.xml`, 하루 한 번 확인·자동 설치
- EdDSA 개인 키는 이 Mac 로그인 Keychain(Sparkle 기본 계정)에만 있다. 잃으면 기존 설치본에 업데이트를 보낼 수 없으니 `generate_keys -x`로 백업한다. 키를 Git에 넣지 않는다
- Sparkle 내부 실행 파일은 임시 서명으로 들어오므로 `release.sh`가 Developer ID로 다시 서명한다. 쓰지 않는 Downloader.xpc는 뺀다
