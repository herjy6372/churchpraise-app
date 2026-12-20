# churchpraise

**성경&찬양** — 교회 예배·찬양팀을 위한 성경 · 새찬송가 & CCM 악보 뷰어 앱 (Flutter, Android / iOS).

- 현재 버전 1.7.1 (빌드 25) · Google Play 프로덕션 출시(2026.12.14, 대한민국) · 1.7.2 검토 제출(12/26 게시 예정) · 비공개 테스트 운영 중 · 스토어 카테고리: 도서/참고자료

## 최근 업데이트

| 버전 | 날짜 | 내용 | 상태 |
|---|---|---|---|
| 1.7.2 (빌드 26) | 2026.12.20 | 새해 인사 기간을 12/26~1/9로 조정하고 문구를 'Happy New Year!'로 변경, 새해 앱 아이콘(성경책 둘레에 불꽃놀이·반짝이) — 12/26 게시 예정, 1/10에 원래 아이콘으로 되돌린 1.7.3 출시 예정 | 검토 제출 |
| 1.7.1 (빌드 25) | 2026.12.14 | 출시 빌드에서 앱이 시작하자마자 종료되던 문제 수정(R8 코드 축소가 광고 SDK가 쓰는 WorkManager의 Room DB 생성자를 지움 → `android/app/proguard-rules.pro` keep 규칙 추가) | 출시 |
| 1.7.0 (빌드 24) | 2026.12.13 | 영어 성경 WEB(World English Bible)·ASV(American Standard Version) 추가(eBible.org 퍼블릭 도메인 본문, 비교 보기·영어 장절 검색 지원), 앱을 시작할 때만 나오는 Google AdMob 앱 오프닝 광고(설치 첫날 없음·4시간에 한 번·4초 안에 못 받으면 건너뜀, 다른 앱에서 돌아올 때는 없음), 홈 화면에 닫을 수 있는 정식 출시 안내 배너 | 출시 |
| 1.6.8 (빌드 23) | 2026.12.09 | 오류 수정: 악보를 빠르게 넘길 때 필기가 다음 곡의 필기를 덮어쓰던 문제, 휴대폰에서 필기 도구 버튼이 잘리던 문제, 악보 형광펜이 펜처럼 그려지던 문제, 저장 데이터가 손상되면 앱이 시작되지 않던 문제, 서버 백업·복원의 오프라인 처리와 안내 | 출시 |
| 1.6.7 (빌드 22) | 2026.12.06 | 홈 화면 제목 옆에 시즌 인사 배지 추가: 12/1~25에는 밤하늘에서 베들레헴 별이 날아와 구유의 아기 예수를 비추는 성탄 애니메이션('Merry Christmas'·'기쁘다 구주 오셨네'), 12/26~1/15에는 불꽃놀이와 'Happy New Year 2027' 인사, 누르면 말씀(누가복음 2:11·민수기 6:24) 표시 | 출시 |
| 1.6.6 (빌드 21) | 2026.12.06 | 안정성·보안 개선: 서버 복원 데이터 검증(정해진 항목만 반영, 읽을 수 없는 형식이면 원래 값 유지), 큰 파일을 추가·백업·복원할 때 화면이 멈추지 않도록 파일 복사를 백그라운드로, 내 악보 확장자 검사, 네트워크 오류에도 로그아웃이 확실히 되도록 수정 | 출시 |
| 1.6.5 (빌드 20) | 2026.12.02 | 크리스마스 앱 아이콘(눈 덮인 성경: 책 윗면 눈·빨간 책갈피·호랑가시나무 열매·눈송이, 원본은 `docs/icons/original`에 보관), 설정 → 앱 정보에 출처·제작 안내 추가(찬양 악보·음원·성경 출처) | 출시 |
| 1.6.4 (빌드 19) | 2026.11.29 | 설정에 계정 삭제 기능 추가(Google 재인증 후 서버 백업 문서와 로그인 계정 삭제, 기기 데이터는 유지), Android 빌드 도구 업데이트(Gradle 9.5·AGP 9.3.1·Kotlin 2.4.20) | 출시 |
| 1.6.3 (빌드 18) | 2026.11.29 | Firebase 라이브러리 메이저 업데이트(firebase_core 5.2·firebase_auth 7.1·cloud_firestore 7.2), 로그인 취소 시 오류 문구 숨김, 출시 파일 328.5MB → 304MB(찬송가 악보 흑백 재인코딩)·악보 보기 메모리 약 56% 절감, 서버 저장 규칙·외부 링크 보안 강화, 악보 넘기기 오류 수정, 성경 형광펜 수정(불러오기 전 칠하면 기존 형광펜이 지워질 수 있던 위험 제거, 검색 결과 화면에 형광펜 표시) | 출시 |
| 1.6.2 (빌드 17) | 2026.11.28 | 서버 백업이 1MB 한도를 넘으면 미리 알리고 '파일로 백업'으로 안내 | 출시 |
| 1.6.1 (빌드 16) | 2026.11.28 | 앱 재설치·기기 이동으로 앱 폴더 경로가 바뀌어도 내 악보 파일을 다시 찾도록 수정 | 출시 |
| 1.6.0 (빌드 15) | 2026.11.28 | 파일로 백업/복원 (로그인 없이 내 악보 파일까지 .zip 하나로 저장) | 출시 |
| 1.5.0 (빌드 14) | 2026.11.22 | 성경 두 역본 비교 보기, 읽기표 분량 "창 1장~3장" 표기 | 출시 |
| 1.4.0 (빌드 13) | 2026.11.15 | 색상 권 선택·절 선택, 여러 절 복사·형광펜, 2027 성경읽기표 | 출시 |

자세한 작업 과정은 [PORTFOLIO.md](PORTFOLIO.md)에 있습니다.

자세한 소개는 [PORTFOLIO.md](PORTFOLIO.md)를 참고하세요.

- 포트폴리오 사이트: [herjy6372.github.io/portfolio](https://herjy6372.github.io/portfolio/)

## 스크린샷

| 성경 비교 보기 · 형광펜 | 성경 선택 (구약) | 성경 선택 (신약) | 여러 절 선택 |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/compare-20261122.jpg" width="190" alt="성경 비교 보기 (개역개정 + KJV)와 형광펜"> | <img src="docs/screenshots/books-ot-20261115.jpg" width="190" alt="구약 권 선택 (파란색)"> | <img src="docs/screenshots/books-nt-20261115.jpg" width="190" alt="신약 권 선택 (빨간색)"> | <img src="docs/screenshots/select-20261115.jpg" width="190" alt="여러 절 선택과 복사·형광펜"> |
| **2027 성경읽기표** | **새찬송가** | **예배문** | **파일로 백업** |
| <img src="docs/screenshots/reading-plan-20261115.jpg" width="190" alt="2027 성경읽기표"> | <img src="docs/screenshots/hymns-20261115.jpg" width="190" alt="새찬송가 탭"> | <img src="docs/screenshots/liturgy-20261115.jpg" width="190" alt="예배문 탭"> | <img src="docs/screenshots/file-backup-20261128.jpg" width="190" alt="설정의 파일로 백업·파일에서 복원"> |

**태블릿 가로 · 비교 보기** (왼쪽 개역개정, 오른쪽 개역한글)

<img src="docs/screenshots/compare-tablet-20261122.jpg" width="780" alt="태블릿 가로 화면에서 개역개정과 개역한글을 좌우로 비교">

## Google Play 스토어 이미지

Play Console 스토어 등록정보에 올린 이미지는 [`docs/play-store/`](docs/play-store)에 보관합니다 (v1.5.0에서 교체, 스크린샷·그래픽 이미지는 v1.7.1까지 그대로 사용).

> 🎄 **크리스마스 시즌 (2026.12~):** 앱 아이콘은 [`docs/icons/store_icon_512_christmas.png`](docs/icons/store_icon_512_christmas.png)(눈 덮인 성경)로 교체해 게시했습니다. 시즌이 끝나면 아래 `store_icon_512.png`로 되돌립니다 (Play Console 애셋 목록에도 남아 있음).
>
> 🎆 **새해 시즌 (2026.12.26 ~ 2027.1.9):** 스토어 아이콘을 [`docs/icons/store_icon_512_newyear.png`](docs/icons/store_icon_512_newyear.png)(불꽃놀이)로 바꾸고, 1/10에 `store_icon_512.png`로 되돌립니다. 앱 아이콘 원본은 [`docs/icons/newyear/`](docs/icons/newyear)·[`docs/icons/christmas/`](docs/icons/christmas)에, 새해 아이콘 생성 스크립트는 [`tool/newyear_icon.py`](tool/newyear_icon.py)에 있습니다.

| 폴더 | 파일 | 크기 | Play Console 항목 |
|---|---|---|---|
| [`graphics/`](docs/play-store/graphics) | `store_icon_512.png` | 512×512 | 앱 아이콘 (평상시, 크리스마스 시즌에는 위 아이콘 사용) |
| | `feature_graphic_1024x500.png` | 1024×500 | 그래픽 이미지 |
| [`phone/`](docs/play-store/phone) | `01_compare.jpg` ~ `06_liturgy.jpg` | 1080×1920 (9:16) | 휴대전화 스크린샷 |
| [`tablet/`](docs/play-store/tablet) | `tablet_01_compare.jpg` ~ `tablet_06_liturgy.jpg` | 1920×1080 (16:9) | 7인치·10인치 태블릿 스크린샷 |

스크린샷은 번호 순서(성경 비교 보기 → 색상 권 선택 → 여러 절 선택 → 2027 성경읽기표 → 새찬송가 → 예배문)대로 올립니다. 이미지를 바꿀 때는 이 폴더의 파일도 함께 교체하세요.

## 구조

```
lib/
├── main.dart                 앱 시작, Firebase 초기화
├── data/                     새찬송가 645곡·교독문·태그 정적 데이터
├── models/                   찬송가·악보·콘티 모델
├── screens/                  화면 (성경, 성경읽기표, 새찬송가·악보, 예배문, 콘티, 악보 뷰어, 설정)
├── services/                 성경 로드·검색, 형광펜, 2027 읽기표, 즐겨찾기, 콘티, 태그, 서버 백업·복원, 파일 백업(zip)
└── widgets/                  필터·태그 편집 시트
assets/
├── app_icon.png, app_icon_fg.png   앱 아이콘 원본 (flutter_launcher_icons)
├── bible/                    성경 역본 JSON (저장소에 없음)
└── hymns_pdf/                새찬송가 악보 PDF (저장소에 없음)
android/, ios/                플랫폼 설정 (Firebase 설정 포함, 서명 키 제외)
firestore.rules               Firestore 보안 규칙 (본인 users/{uid} 문서만 읽기·쓰기, 콘솔에 게시된 내용과 동일)
docs/
├── screenshots/              README·PORTFOLIO.md용 앱 스크린샷
└── play-store/               Google Play 스토어 이미지
    ├── graphics/             앱 아이콘 512×512, 그래픽 이미지 1024×500
    ├── phone/                휴대전화 스크린샷 1080×1920
    └── tablet/               7인치·10인치 태블릿 스크린샷 1920×1080
tool/convert_bible.py         성경 역본 원본 JSON → 앱 형식 변환
test/                         성경 역본별 검색, 읽기표, 형광펜, 파일 백업 등 단위 테스트
church_website/               김천침례교회 홈페이지 (정적 HTML)
PORTFOLIO.md                  프로젝트 상세 소개·작업 과정
```

## 저장소에 포함되지 않은 파일

저작권 문제로 다음 콘텐츠는 이 저장소에 포함하지 않습니다.

- `assets/hymns_pdf/` — 새찬송가 악보 PDF
- `assets/bible/` — 성경 본문 데이터

빌드하려면 위 경로에 해당 파일을 직접 준비해야 합니다.

성경 역본 파일은 다음과 같습니다.

| 파일 | 역본 | 비고 |
|---|---|---|
| `assets/bible/ko_rev.json` | 개역개정 (기본) | 대한성서공회 저작권 |
| `assets/bible/ko_krv.json` | 개역한글 | [thiagobodruk/bible](https://github.com/thiagobodruk/bible)의 `ko_krv.json`을 변환 |
| `assets/bible/en_kjv.json` | KJV | 같은 저장소의 `en_kjv.json`을 변환 |
| `assets/bible/en_web.json` | WEB | [eBible.org](https://ebible.org/find/details.php?id=engwebp)의 VPL 텍스트(`eng-web_vpl.txt`)를 변환, 퍼블릭 도메인 |
| `assets/bible/en_asv.json` | ASV | eBible.org의 `eng-asv_vpl.txt`를 변환, 퍼블릭 도메인 |

```bash
python3 tool/convert_bible.py <원본.json> assets/bible/ko_krv.json
python3 tool/convert_bible.py eng-web_vpl.txt assets/bible/en_web.json   # .txt는 eBible VPL 형식으로 읽음
```

릴리스 서명 파일(`android/key.properties`, `android/app/upload-keystore.jks`)도 포함되지 않습니다.

## 백업과 복원

설정 화면에서 두 가지 방식으로 데이터를 옮길 수 있습니다.

| 방식 | 필요한 것 | 담기는 내용 | 저장 위치 |
|---|---|---|---|
| 서버 백업 (계정 및 동기화) | Google 로그인, 인터넷 | 즐겨찾기·콘티·태그·필기·형광펜·읽기표 진도 | Firestore `users/{uid}` 문서 (최대 1MB) |
| 파일로 백업 (v1.6.0~) | 없음 | 위 내용 + **내 악보 원본 파일(PDF·이미지)** | 사용자가 고른 위치 (iOS 파일 앱, Android 다운로드·드라이브 등) |

- 파일 백업은 `성경찬양_백업_날짜_시각.zip` 하나로 저장되며, 안에 `backup.json`(데이터와 내 악보 목록)과 `scores/`(악보 파일)가 들어 있습니다. 구현은 [`lib/services/local_backup_service.dart`](lib/services/local_backup_service.dart), 파일 저장·선택은 Android SAF와 iOS 문서 선택기를 MethodChannel로 연결했습니다.
- 파일에서 복원하면 데이터는 덮어쓰고, 내 악보는 기존 것을 그대로 두고 백업에만 있는 것을 더합니다.
- 다른 앱의 파일이나 손상된 파일은 거부하고, 앱이 쓰는 데이터 항목만 되살리며, 악보 파일은 앱이 정한 이름으로 악보 폴더 안에만 저장합니다. 데이터 형식이 맞지 않으면 원래 값으로 되돌립니다.

## 테스터 모집 (교회 홈페이지)

비공개 테스트 참여자는 김천침례교회 홈페이지의 신청 페이지(`app-beta.html`, 메인 배너에서 새 창으로 열림)로 모집합니다.

- 신청서로 Google 계정·이름·휴대폰 번호를 받아 Firestore `testerRequests`에 저장합니다. 관리자 운영 절차는 다음과 같습니다.
  1. 관리자 페이지의 신청 목록에서 **대기 이메일 복사** → Play Console 비공개 테스트의 테스터 목록에 붙여넣기
  2. 등록한 신청은 **등록 완료**로 표시하고, 개인 휴대폰으로 참여 안내 문자 발송 (사이트에는 Play 설치 링크를 노출하지 않음)
  3. 테스트가 끝나면 신청 정보 **삭제**
- 앱 업데이트에 맞춰 신청 페이지의 기능 소개를 함께 갱신합니다.
  - 2026.11.22 (v1.5.0) — "두 역본 비교 보기" 항목과 비교 보기 화면 스크린샷 추가
  - 2026.11.28 (v1.6.0) — "파일로 백업 — 로그인 없이 내 악보까지 기기에 저장" 항목과 파일로 백업 화면 스크린샷(비교 보기 화면 옆에 나란히) 추가
- 2026.11.28 보안 점검에서 신청 데이터는 누구나 형식에 맞는 생성만, 열람·처리·삭제는 관리자만 가능하도록 규칙을 확인하고, 함께 발견한 홈페이지 문제(승인 전 회원의 게시판 열람, 구글 첫 가입 실패, 성별·휴대폰 변경)를 수정했습니다. 이어서 2차로 로그인 없이 휴대폰 번호 가입 여부를 확인하던 것을 로그인 사용자로 제한하고, 글 수정 시 게시판·작성자 변경 금지, 남의 글·교회소식 수정·삭제는 관리자·목사 또는 작성자 본인만 하도록 바꿨습니다(에뮬레이터 25가지 경우 통과 후 Firebase CLI로 게시).
- 이 저장소의 `church_website/`는 초기 정적 버전이며, 현재 홈페이지(회원 시스템·신청 페이지 포함)는 별도 저장소에서 관리합니다.

## 보안

- **백업 데이터**: Google 로그인 후 Firestore `users/{uid}` 문서 하나에 즐겨찾기·콘티·태그·필기·형광펜·읽기표 진도를 저장합니다. [`firestore.rules`](firestore.rules)는 로그인한 본인만 자기 문서를 읽고 쓸 수 있게 하고, 그 밖의 경로는 모두 거부합니다. 규칙을 바꾸면 Firebase 콘솔(Firestore Database → 규칙)에 게시해야 적용됩니다. 2026.11.29부터는 앱이 쓰는 8개 필드만, 문자열·서버 시각 형식으로만 저장할 수 있습니다(Firebase CLI로 게시: `firebase deploy --only firestore:rules --project churchpraise-2b830`).
- **Firebase 설정 파일**: `google-services.json`, `GoogleService-Info.plist`, `lib/firebase_options.dart`의 API 키는 앱에 포함되는 식별용 값이라 공개되어도 되며, 데이터 보호는 보안 규칙이 담당합니다.
- **서명 키**: 릴리스 서명 파일은 `.gitignore`로 제외합니다.
- **외부 링크**: YouTube·Play 스토어·개인정보처리방침 링크는 [`lib/utils/safe_link.dart`](lib/utils/safe_link.dart)를 거쳐 https와 허용된 도메인일 때만 엽니다.
- **코드 난독화**: 출시 빌드는 `--obfuscate --split-debug-info`로 만들고 기호 파일은 `/symbols/`에 버전별로 보관합니다(아래 빌드 참고).

### 점검 기록
- 2026.11.28 — `flutter analyze` 문제 0건, 단위 테스트 20개 통과. 커밋 기록 전체에서 비밀번호·개인키·토큰이 올라간 적이 없음을 확인. Firestore 규칙을 Firebase 에뮬레이터에서 6가지 경우(본인 문서 읽기·쓰기 허용, 남의 문서 읽기·쓰기·비로그인 읽기·다른 경로 쓰기 거부)로 시험해 통과하고, 콘솔에만 있던 규칙을 `firestore.rules`로 저장소에 추가
- 2026.11.29 — 추가 린트 규칙(`unawaited_futures`, `avoid_dynamic_calls` 등)으로 점검해 악보 불러오기 경합·닫힌 화면 setState 문제를 고침, 단위 테스트 34개 통과. Firestore 규칙에 필드·형식 제한을 넣고 에뮬레이터 12가지 경우(예전 버전 저장 형식 포함) 통과 후 게시, 비로그인 접근 403 확인. 찬송가 악보를 흑백으로 다시 인코딩해 출시 파일 328.5MB → 304MB.
- 2026.12.09 — 전체 코드를 다시 점검해 필기 덮어쓰기 등 오류 5가지를 고침(v1.6.8), 테스트 60개 통과. 패키지 92개를 OSV 취약점 데이터베이스와 대조해 알려진 취약점 0건, 비로그인 Firestore 접근 403, 커밋 기록에 서명 키·비밀번호 없음 확인.

## 빌드

```bash
flutter pub get
flutter run
```

출시용 빌드는 Dart 코드를 난독화하고 디버그 기호를 앱 밖으로 분리합니다 (앱 크기 감소, 코드 분석 어렵게). 기호 파일은 오류 기록을 해석할 때 필요하므로 버전별로 보관합니다 (`/symbols/`는 저장소에 올리지 않음).

```bash
flutter build appbundle --release --obfuscate --split-debug-info=symbols/android-$(grep '^version:' pubspec.yaml | cut -d' ' -f2)
flutter build ipa --release --obfuscate --split-debug-info=symbols/ios-$(grep '^version:' pubspec.yaml | cut -d' ' -f2)
```

난독화된 오류 기록은 `flutter symbolize -i <기록 파일> -d symbols/<플랫폼-버전>/app.android-arm64.symbols`로 원래 함수 이름을 볼 수 있습니다.
