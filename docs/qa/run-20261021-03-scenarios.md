# run-20261021-03 시나리오 로그 (Run 3)

```
실행 ID: run-20261021-03
대상 릴리스/범위: precheck §2-2 표. 사용자 그룹 ④ U16~U20 · ⑤ U21~U25 + F21 디자인 + F22 개인정보. 필수 M·AI·교차 X는 다른 run 담당(연관 ID만 표기)
커밋: 754db21 (브랜치 docs/project-status-review-20261013) + Codex 미커밋 작업 트리 변경 포함 상태의 .next 프로덕션 빌드
환경: 로컬 프로덕션 서버 http://localhost:3303 (npx next start). 공개 데모 경로(정적 샘플) + 서비스 계층. DB: 임시 Docker PostgreSQL 17(aismall-qa-run03, 0001~0024 적용). 서울 개발 DB(ref ivqvqmdeqgupqezbycqu)는 READ ONLY 트랜잭션 1회만(쓰기 0건)
실행 수단: 헤드리스 Chrome 스크린샷 · Chrome 확장 MCP(로그인 없음) · 서비스 계층 직접 호출(node --conditions=react-server --import tsx) · 로컬 DB 조회 · 정적 코드 검토(grep) · Figma MCP 읽기
기기 구분: 데스크톱 Chrome(1440) · 데스크톱 Chrome 헤드리스 모바일 폭(500×900, 가운데 430px) · 태블릿 폭(820) · API/DB(서비스 계층). 실기기 없음
기준 시각/시계 방식: 실제 시계 2026-10-21 16:18~ KST. 고정 시계 없음 → 회차는 '지금 + N시간' 상대 시각으로 생성(서비스 계층). 데모 화면은 자체 기준일 2026-10-14 13:00
수행 주체: Claude(자동, 독립 QA 세션)
시작/종료: 16:18 / (아래 마지막 항목 참고)
```

판정 집계와 측정은 이 파일 맨 끝 '집계'에 있어요. 증거는 `docs/qa/evidence/run-20261021-03/`. 스크린샷 파일명의 `-light`/`-dark`는 실제 렌더링 결과 기준이에요(헤드리스 Chrome의 `preferredColorScheme`는 **0=다크, 1=라이트**로 동작했어요. PROJECT_STATUS 7장의 예시 명령 `=1`은 라이트가 찍혀요).

---

## 그룹 ④ 문의·소통 (U16~U20)

### U16-01 — 비회원이 공개 문의로 "몇 시간 걸려요?" 질문
- 태그: 권장 · 영역: F06 · 요구사항 근거: D-11(공개 문의 AI 처리 고지, 거부 시 사람만 처리), PROJECT_STATUS 2장 '공개 문의'는 1차 데모, §2-2 범위표
- 사용 데이터: 데모 샘플(재진필라테스 강남점)
- 전제: 로그인 없음, `/ask` 데모
- 페르소나 실행: 문의 폼에 소요 시간 질문 작성 → 기대: 접수 후 응답 시간·출처(AI/사람) 표시 → 실제: 데모는 접수 완료 화면까지만 보여 주고 질문이 저장·응답되지 않아요(정적 샘플). 실제 문의 저장·AI 응답 기능은 미구현
- QA 관찰: 서버에 문의 저장 경로 없음(`src/app/ask`는 화면 상태만, `src/app/api`에는 webhook만). 서비스 계층에 inquiry 관련 함수 없음
- 판정: **Blocked-범위 밖/미구현** (출시 차단 N — 이번 릴리스 범위가 '회차 정원형 예약·조직·회원·알림 outbox'라서)
- 증거: `F21-ask-mobile-light.png`, `U23-02-ask-demo-submitted-masked-phone.jpg`
- 연관 이슈 ID: — · 복원 결과: 변경 없음
- 페르소나 코멘트: "문의는 보내졌다는데 답을 어디서 보는지는 문자 링크 예시뿐이네요."

### U16-02 — 데모 화면의 AI 처리 고지와 출처 표시 (데모 화면 확인, 기능 아님)
- 태그: 권장 · 영역: F06/F22 · 요구사항 근거: D-11 "공개 문의 AI 처리는 고지(필수 체크 아님), 거부 의사 시 사람만 처리", 문의 상태 페이지 '이 시간으로 요청' 버튼 1개
- 사용 데이터: 데모 `/ask`, `/ask/status?state=answered`
- 페르소나 실행: 폼의 고지 읽기 → 기대: AI 고지가 별도 필수 체크가 아니고 사람 응대 요청 방법이 보임 → 실제: 폼에 "AI가 답변 초안을 만들고 강남점 담당자가 확인해 보내요. 사람만 답하길 원하면 문의 내용에 적어 주세요" 안내(체크 아님), 개인정보 동의만 필수 체크. 답변 화면에 "AI가 초안을 쓰고 강남점 담당자가 확인해 보냈어요" 출처 표시, '10/16(금) 19:00으로 요청할게요' 버튼 1개 + '다른 시간 물어보기'
- QA 관찰: 데모 텍스트 추출(curl)로 확인. 실제 AI 처리 없음
- 판정: **Pass(데모 화면 한정)** — 기능 Pass가 아니라 D-11 문구·구조가 데모에 반영됐다는 뜻이에요. 기능은 U16-01처럼 Blocked
- 증거: `F21-ask-mobile-light.png`, `F21-ask-status-pending-light.png`
- 페르소나 코멘트: "AI가 쓴 건지 사람이 쓴 건지 적혀 있어서 안심돼요."

### U16-03 — 문의 확인 링크로 답변 보기(비회원 조회)
- 태그: 권장 · 영역: F06 · 근거: PROJECT_STATUS 10/5 결정(확인 링크 30일 유효, 다시 받기 10분에 한 번, 문의 존재 여부 비노출)
- 페르소나 실행: 접수 완료 후 '문자로 받은 링크 열어 보기(예시)' → 기대: 답변·상태 표시 → 실제: 데모 상태 페이지가 열려요(`?state=`로 상태 전환). 실제 토큰 발급·문자 발송 없음
- 판정: **Blocked-범위 밖/미구현** (출시 차단 N)
- 증거: `F21-ask-status-pending-light.png`, `F21-ask-status-expired-light.png`

### U17-01 — 전화 통화(콜백) 요청
- 태그: 권장 · 영역: F13 · 근거: §2-2(태스크·콜백 미구현). 기획서 v4.0은 manyfast 503으로 확인 불가
- 페르소나 실행: 문의 폼에서 "전화 주세요" 요청 → 기대: 관리자 태스크 생성·담당자·기한 → 실제: 콜백 전용 입력이 없고, 데모 '할 일'/태스크 화면도 전화 요청 생성 경로가 없어요
- 판정: **Blocked-범위 밖/미구현** (출시 차단 N)
- 페르소나 코멘트: "전화번호는 적었는데 '전화 주세요'라고 쓸 칸이 따로 없네요."

### U17-02 — 디지털 비선호 사용자의 최소 입력 경로
- 태그: 권장 · 영역: F06/F19 · 근거: 설정 화면 데모 '문의 폼 항목(이름·휴대폰·문의 내용 필수)'(screens.md `/admin/settings/member-app`)
- 페르소나 실행(데모): 희망 프로그램·일시를 고르지 않고 이름·전화·내용만 적어 보내기 → 기대: 필수 3개만으로 접수 → 실제: 희망 일시는 '선택 안 함'이 기본이고 "선택이에요" 안내가 있어요. 이름·휴대폰·내용·동의가 있으면 버튼이 활성화돼요(U23-02에서 확인)
- 판정: **Pass(데모 화면 한정)**
- 증거: `U23-02-ask-demo-submitted-masked-phone.jpg`

### U17-03 — 콜백 태스크의 담당자·기한 관찰
- 영역: F13 · 판정: **Blocked-범위 밖/미구현** (U17-01과 같은 원인, 출시 차단 N)

### U18-01 — AI 가격 오답 정정 요구
- 태그: 권장 · 영역: F06/F08 · 근거: §2-2(AI 응답 미구현). D-13 표기·D-06 승인 정책은 데모에만
- 페르소나 실행: 회원 AI 도우미(`/member/assistant`)에서 가격 질문 → 기대: 오답 시 사람 전환 경로·관리자 플래그 → 실제: 데모는 정해진 시나리오 버튼 4개만 있고 자유 입력·실제 AI 없음. 사람 전환('담당자 연결') 데모 경로는 있으나 플래그 기록 없음
- 판정: **Blocked-범위 밖/미구현** (출시 차단 N). 참고: PROJECT_STATUS 10/5 결정 '회원 AI 도우미는 유료 플랜' — 데모 고지와 일치
- 증거: curl 텍스트(`/member/assistant`: "AI가 응대해요 · 예약·변경·취소는 회원님이 확인해야 진행돼요")

### U18-02 — AI 오답 플래그 기록(관리자 관찰)
- 영역: F08 · 판정: **Blocked-범위 밖/미구현** (출시 차단 N). 연관: 다른 run의 AI-06·M-15

### U18-03 — AI 응답이 서비스 데이터와 일치하는지(근거 표시)
- 영역: F06 · 데모 `/admin/inbox` AI 초안은 샘플 문자열. 판정: **Blocked-범위 밖/미구현**

### U19-01 — 지각 응대 민원 접수
- 태그: 권장 · 영역: F06/F13 · 근거: §2-2(민원 미구현)
- 페르소나 실행: 로그인 회원이 민원 접수 → 기대: 접수 확인·상태 추적 → 실제: `/workspace/member`에 민원·문의 입력이 없음(예약·대기·수신 설정만, `docs/MEMBER_BOOKINGS.md` 구현 범위). 데모 `/member/notifications`는 샘플
- 판정: **Blocked-범위 밖/미구현** (출시 차단 N)
- 페르소나 코멘트: "화가 나서 뭐라도 남기고 싶은데 남길 데가 없어요."

### U19-02 — 민원 상태 변경 알림
- 영역: F10 · 판정: **Blocked-범위 밖/미구현**. 알림 outbox는 예약 이벤트(booking.*)와 대기 안내(waitlist.seat_opened)만 적재(`docs/NOTIFICATION_OUTBOX.md`)

### U19-03 — 민원 이력 조회
- 영역: F06 · 판정: **Blocked-범위 밖/미구현**

### U20-01 — 영어 사용자의 예약 시도 (브라우저 en)
- 태그: 권장 · 영역: F19 · 근거: 영어 지원 없음(실행 지시·README). D-13은 한국어 표시명만 규정
- 페르소나 실행: 영어 브라우저로 `/ask`, `/member/schedule`, `/login` 열기 → 기대(원래 플로우): 영어 UI → 실제: `<html lang="ko">`, 전부 한국어. 언어 전환 없음. 번역기 사용은 성공으로 치지 않아요(절대 규칙 5)
- 판정: **Blocked-범위 밖/미구현** (출시 차단 N — v1 업종·용어 결정이 한국어 브랜드 단위)
- 증거: DOM 점검 결과 `lang:"ko"`(U21-01 로그)

### U20-02 — 영어로 문의 내용 작성
- 영역: F06 · 판정: **Blocked-범위 밖/미구현** (문의 저장 자체가 미구현, U16-01)

### U20-03 — 영어 사용자가 보는 오류·검증 문구
- 영역: F19 · 판정: **Blocked-범위 밖/미구현**. 제안: `run-20261021-03-product-proposals.md` D-TBD(다국어 범위)

## 그룹 ⑤ 엣지·보안·접근성 (U21~U25)

### U21-01 — 스크린리더로 공개 문의 폼 작성 (iOS VoiceOver)
- 태그: 권장 · 영역: F19 · 근거: 페르소나 성공 기준(폼 라벨·포커스 순서·에러 읽힘). 접근성 결정 문서 없음
- 기기: 실기기 iOS VoiceOver 없음
- 판정: **Blocked-환경** (출시 차단 N). 수동 체크리스트 등록
- 연관: U21-02(DOM 대체 점검)

### U21-02 — DOM 기반 접근성 점검 (`/ask`, `/login`, `/member/schedule`) — 실기기 대체, 별도 기록
- 태그: 권장 · 영역: F19 · 기기: 데스크톱 Chrome(확장 MCP, JS로 DOM 조회). **axe 미설치 → 수동 DOM 질의로 대체**(라벨 연결·헤딩·lang·aria-live·장식 SVG·nav 라벨)
- 실제:
  - `/ask`: `lang="ko"`, 제목 "문의하기 · 재진필라테스 강남점", H1→H2 순서 정상, `<main>` 있음. 입력 6개 모두 `<label>`로 감싸져 이름이 읽혀요(이름·휴대폰 번호·희망 프로그램·희망 일시·문의 내용·동의). `required` 속성 없음, `aria-invalid`/`aria-describedby` 없음, **`aria-live`/`role=status` 0개** → 버튼이 비활성화되는 이유(필수 미입력)가 보조기기에 안내되지 않아요. 장식 SVG 2개에 `aria-hidden` 없음. 건너뛰기 링크 없음
  - `/login`: 이메일(`autocomplete=username`, required)·비밀번호(`current-password`, required) 라벨 연결 정상, H1 1개, `<main>` 있음, live region 0개
  - `/member/schedule`: `<nav aria-label="회원 메뉴">`, 보기(주/월)·필터 칩은 `aria-pressed` 있음, **요일 버튼(월12…일18)은 `aria-pressed`/`aria-current` 없음**(선택된 요일을 보조기기가 알 수 없음). 신청 시트 `role=dialog` 여부는 열기 전 0개
- 판정: **Pass(DOM 정적 점검 한정)** — 라벨·헤딩·랜드마크 기본은 충족. 오류 안내 live region 부재와 요일 선택 상태 미노출은 P3 개선 제안으로 기록(접근성 요구사항 미정이라 Fail로 집계하지 않음) → `product-proposals` A11y-1·A11y-2
- 증거: 본 로그의 JSON 결과(스크립트 출력 인라인), `F21-ask-mobile-light.png`
- 페르소나 코멘트: "라벨은 읽히는데, 왜 보내기 버튼이 안 눌리는지는 안 알려줘요."

### U21-03 — 키보드만으로 로그인 폼 조작
- 영역: F19 · 기기: 데스크톱 Chrome · 실제: 포커스 가능한 순서 이메일→비밀번호→로그인하기→'프로젝트 소개 보기'. `workspace-theme.module.css`에 `:focus-visible` 3px 윤곽선 정의(정적). 실제 로그인은 계정 없음
- 판정: **Pass(DOM/정적 한정)**. 로그인 뒤 화면 키보드 탐색은 **Blocked-환경**

### U22-01 — 느린 3G에서 예약(회원 신청) 완료
- 태그: 권장 · 영역: F18 · 기기: Android Chrome 3G 스로틀 에뮬레이션 필요 → Chrome 확장 MCP에 스로틀 기능 없음, `/workspace/member`는 로그인 필요
- 판정: **Blocked-환경** (출시 차단 N). LCP ≤ 2.5s 측정도 미수행(F18 임계값 미측정)
- 대체 관찰: `src/app/workspace/loading.tsx`가 `role="status" aria-label="화면을 불러오는 중"` + 스켈레톤(motion-safe)으로 로딩을 표시하고, `error.tsx`→`LoadFailure`가 '다시 시도'를 제공(정적). 비로그인 `/workspace` 요청은 로딩 문구 후 `/login`으로 이동(`U24-02` 스크린샷)

### U22-02 — 타임아웃 뒤 재시도 시 중복 없음 (API/DB 서비스 계층)
- 태그: 권장 · 영역: F18/F04 · 근거: `docs/MEMBER_BOOKINGS.md` "같은 요청 키는 같은 결과를 반환", "예약 취소 후 재전송해도 되살리지 않음"; `docs/NOTIFICATION_OUTBOX.md` 유일 키(조직·지점·예약·버전)
- 사용 데이터: 로컬 Docker DB, QA-U25A(회원 링크 l25a), 자동 확정 프로그램 'U22 자동', 회차 s22(정원 3, +72h)
- 기기: **API/DB(서비스 계층)** — 브라우저 Pass로 바꾸지 않음
- 실행 → 실제: 같은 요청 키로 `requestMemberBooking` 2회 순차 → 같은 ID. 같은 키 2개 동시 → 둘 다 fulfilled, 회원 예약 1건, outbox 1행. 다른 키로 같은 회차 재신청 → 22023 'Cannot request'(중복 거절). 회원 취소 후 원래 키 재전송 → 응답은 OK(원래 요청 ID 반환)지만 예약은 `cancelled v2` 유지, 회차 확정 0 → 되살리지 않음. 직원 `confirmBooking` 같은 requestId 2회 → 같은 예약, outbox 1행
- QA 관찰: `app.bookings` 1건, `app_private.booking_outbox` 1행(알림 수 1)
- 판정: **Pass**
- 증거: `service-layer-U22-U25-F22.log` 'U22' 절
- 복원: 로컬 임시 DB(컨테이너 종료로 폐기)
- 메모: 취소 뒤 같은 키 재전송이 '성공' 응답(원래 ID)을 돌려줘요. 사용자 화면에선 내 예약이 '취소'로 보이므로 혼동 가능 → 제안 P-04

### U22-03 — 로딩 표시와 재시도 UI (정적)
- 영역: F18/F21 · 실제: `loading.tsx`·`error.tsx`·`not-found.tsx`(workspace 공통) 존재, 예약 페이지 '불러오지 못했어요 … 다시 시도' 문구, 알림 현황 '다시 시도' 버튼. 실제 장애 주입·브라우저 확인은 로그인 불가
- 판정: **Pass(정적 한정)**, 실제 동작은 **Blocked-환경**

### U23-01 — 악성 입력 저장 (`<script>`, SQL, 초장문, 이모지, 제로폭, NUL, 개행) — 서비스 계층
- 태그: 권장 · 영역: F17 · 근거: 페르소나 기준(이스케이프·길이 제한·500 없음), `db/migrations/0004` 이름 1~120자 CHECK, 사유 1~200자(`0007`·`0008`)
- 사용 데이터: 로컬 Docker DB, QA-OWNER, 지점 '강남점'
- 기기: **API/DB(서비스 계층)**
- 실행 → 실제:
  - `<script>…<img onerror>` / `'; DROP TABLE app.customers; --` / 이모지 / 제로폭 문자(`김​하‍늘﻿`) / 개행 포함 이름 → **그대로 텍스트로 저장**(테이블 무사, 파라미터 바인딩). 10,000자·121자·공백만 → '1~120자로 입력해 주세요'로 거절, 120자 → 저장
  - **NUL(`a\u0000b`) → 검증 메시지가 아니라 PostgreSQL 오류 22P05 'unsupported Unicode escape sequence'가 그대로 throw**. 서버 액션 `failed()`는 알 수 없는 오류를 "처리하지 못했어요. 계정·권한·마감·중복 여부를 확인해 주세요."로 바꿔 500은 아니지만 원인 안내가 틀려요
  - 거절 사유·취소 사유 201자/10,000자 → '1~200자' 거절. 회원 거절 사유에 `<script>` → 회원 스냅샷 `decision_reason`에 원문 그대로(문자열) 반환
- QA 관찰(재표시 경로): `getBookings`·`searchBookingChoices`·알림 현황 `getNotificationMonitor`가 고객명 원문을 문자열로 반환(이스케이프는 렌더 계층 책임). 코드 전역에 `dangerouslySetInnerHTML`/`innerHTML` **0건** → React 기본 이스케이프. outbox payload·이메일 본문에는 이름 자체가 없음(F22-01)
- 판정: **Pass** (저장·재조회·길이 제한·테이블 무사). NUL 처리와 제로폭/개행 허용은 요구사항이 없어 Fail로 집계하지 않고 제안 P-01·P-02로 기록
- 증거: `service-layer-U22-U25-F22.log` 'U23' 절
- 연관: M-16(다른 run) · 브라우저 재표시(관리자 화면)는 로그인 불가로 **Blocked-환경**(U23-03)

### U23-02 — 공개 문의 데모 폼에 악성 입력 (데모 화면)
- 영역: F17 · 기기: 데스크톱 Chrome(확장 MCP) · 데모 `/ask`
- 실행 → 실제: 이름 `<img src=x onerror=alert(1)>테스트`, 내용 `<script>…</script> '; DROP TABLE … 🧘‍♀️`+3,000자 → 접수 완료 화면에 `img[src=x]` 0개, 주입 script 0개, 본문에 태그 리터럴 미노출, 전화번호 `010-****-5678`로 가림. 데모라 내용 길이 제한 없음(3,062자 수락)
- 판정: **Pass(데모 화면 한정)** — 저장·관리자 재표시는 미구현(U16-01)
- 증거: `U23-01-ask-demo-form-filled.jpg`, `U23-02-ask-demo-submitted-masked-phone.jpg`

### U23-03 — 저장된 악성 이름이 관리자 예약 목록·알림 현황·회원 화면에서 무해하게 재표시
- 영역: F17 · 기기: 데스크톱 Chrome 로그인 필요 → **Blocked-환경** (출시 차단 N; 정적 근거: innerHTML 0건, React 이스케이프). 수동 체크리스트 등록

### U24-01 — 남의 예약·신청·대기·링크로 접근 (IDOR) — 서비스 계층
- 태그: 권장 · 영역: F17/F20 · 근거: `docs/MEMBER_BOOKINGS.md` 신뢰 경계(서버 검증 사용자 ID, 본인 활성 연결만), `docs/MULTITENANT_ARCHITECTURE.md` RLS
- 사용 데이터: 로컬 Docker DB. QA-U24A(피해자, 연결 linkA, 예약 bA, 신청 rA, 대기 wA), QA-U24B(사칭자, linkB), QA-STAFF(branch_staff), OUTSIDER(다른 조직 오너)
- 기기: **API/DB(서비스 계층)**
- 실행 → 실제(전부 차단):
  - B가 A의 연결 코드를 B 이메일로 수락 → 42501. 사용된 A 코드 재사용 → 42501
  - B 스냅샷에 A의 예약·신청·대기 ID·이름 없음
  - A 링크로 신청 / A 예약 취소(자기 링크·A 링크) / A 예약 변경 → 42501. A 신청 철회·A 대기 취소·A 대기 동의 변경 → 40001 'Version conflict'(차단되지만 코드가 '권한 없음'이 아니라 '버전 충돌')
  - 회원이 직원용 `getBookings`·대기 목록·회원 관리 호출 → AccessDenied. 다른 조직 오너가 이 지점 조회 / 자기 조직 ID + 이 지점 ID 혼합 → AccessDenied. 일반 직원이 대기 목록 → 42501. 미등록 사용자 ID → 42501
  - runtime 역할 raw `SELECT app.bookings`(테넌트 컨텍스트 없음) → 0행(RLS). `app_private.customer_links`·`booking_outbox` → 42501
  - `customer_links`에 코드 원문 없음(`token_hash`만). A 예약은 `confirmed v1` 그대로
- 판정: **Pass**
- 증거: `service-layer-U22-U25-F22.log` 'U24' 절
- 연관: M-17·M-08·M-09(다른 run)
- 메모: 타인 자원에 대한 40001 응답은 화면에서 "이미 처리됐거나 변경됐어요. 새로고침 후 확인해 주세요"로 보여 공격자에게 '해당 ID가 존재함'을 간접 암시할 수 있어요(존재 여부 추측). 제안 P-03

### U24-02 — 로그인 없이 운영 URL 직접 접근
- 영역: F17/F09 · 기기: 데스크톱 Chrome(확장 MCP) · 실제: `/workspace`, `/workspace/{임의 tenant}/branches/{임의 branch}/bookings`, `/workspace/member` 모두 초기 HTML에 데이터 없이 셸·로딩 문구만 있고, 클라이언트에서 `/login`으로 이동. curl 본문에 조직·지점·고객 데이터 없음
- 판정: **Pass**
- 증거: `U24-02-workspace-unauth-redirect-login.jpg`, `U24-03-workspace-deep-url-unauth-redirect-login.jpg`
- 메모: 초기 HTML에 '예약 관리'·'운영 지점' 등 셸 메뉴 라벨이 서버 렌더돼요(데이터 아님). 리다이렉트는 클라이언트 측이라 JS 미실행 환경에선 로딩 화면이 남아요 → 제안 P-05(서버 측 redirect)

### U24-03 — 연결 코드 무차별 대입·레이트 리밋
- 영역: F17 · 실제: 임의 코드 30회 연속 시도 → 30회 모두 즉시 42501, 지연·잠금·감사 기록 없음. 코드는 해시 저장·7일 만료·재발급 시 이전 무효(`docs/MEMBER_BOOKINGS.md`)
- 판정: **Blocked-요구사항 미정** (출시 차단 N — 코드 엔트로피가 충분하면 위험 낮음, 정책 부재). D-TBD 초안 `product-proposals.md` D-TBD-A
- 연관: 공개 문의 확인 링크의 레이트 리밋(10분 1회)은 데모만(U24-05)

### U24-04 — 조회 링크 만료·재사용(비회원 토큰)
- 영역: F17 · 실제: `/ask/status?state=expired` 데모 화면만 있음. 실제 토큰 발급·만료 로직 미구현
- 판정: **Blocked-범위 밖/미구현** (출시 차단 N)
- 증거: `F21-ask-status-expired-light.png`

### U24-05 — 확인 링크 다시 받기 반복 요청 (데모 화면)
- 영역: F17 · 근거: PROJECT_STATUS 10/5 결정(10분에 한 번, 문의 존재 비노출)
- 실행 → 실제: 번호 입력 후 '링크 보내기' → "요청을 받았어요 … 내역이 있으면 … 도착해요"(존재 비노출). '번호 다시 입력' 뒤 같은 번호로 다시 보내기 → "조금 뒤에 다시 받아 주세요 · 10분에 한 번만"
- 판정: **Pass(데모 화면 한정)**
- 증거: `U24-04-ask-resend-first.jpg`, `U24-05-ask-resend-second-rate-limited.jpg`

### U25-01 — 마지막 1자리에 회원 2명 동시 신청 (자동 확정) — 서비스 계층
- 태그: 권장 · 영역: F18/F04 · 근거: `docs/MEMBER_BOOKINGS.md` "마지막 자리 동시 신청 … 원자적", 6장 '정원은 1~N'
- 사용 데이터: 로컬 Docker DB, QA-U25A/QA-U25B, 프로그램 'U25 자동 확정'(automatic, 24h), 회차 s25(정원 1, +72h)
- 기기: **API/DB(서비스 계층)**, 요청 시각: 동시 `Promise.allSettled`, A 응답 +3ms
- 실제: 성공 응답 1(A) / 실패 1(B: P0002 'Session full' → 화면 문구 "정원이 찼어요. 다른 회차를 확인해 주세요."). DB 확정 예약 1, 좌석 점유 1/1, outbox(알림) 1행, 신청 상태 approved 1(B는 신청 행 미생성)
- 추가: 관리자 확인형에서 둘 다 pending(자리 미점유) → 오너가 동시에 둘 승인 → 1건만 성공, 나머지 P0002, 확정 1
- 추가: 꽉 찬 회차에 B 대기 신청 → 성공(waiting), 이미 예약한 A는 22023 'Cannot join'(중복 차단)
- 판정: **Pass**
- 증거: `service-layer-U22-U25-F22.log` 'U25' 절
- 연관: M-05·X-05(다른 run)
- 복원: 임시 DB 폐기

### U25-02 — 경합 뒤 관리자 목록 중복 표시 여부
- 영역: F03 · 실제: `getBookings` 회차 집계 confirmed 1/capacity 1, 예약 행 1 → 중복 없음(서비스 계층 데이터). 브라우저 목록 표시는 로그인 불가
- 판정: **Pass(API/DB 한정)**, 화면은 **Blocked-환경**

### U25-03 — 실패한 사람의 안내 문구
- 영역: F03/F21 · 실제: 서버 액션 매핑 P0002 → "정원이 찼어요. 다른 회차를 확인해 주세요.", 40001 → "이미 처리됐거나 변경됐어요. 새로고침 후 확인해 주세요."(`src/app/workspace/member-actions.ts` `failed()`, 정적). 화면 표시는 로그인 불가
- 판정: **Pass(정적 한정)**

## F21 디자인

### F21-01 — 토큰 하드코딩 점검 (`src/` 전수 grep, 정적)
- 태그: 권장 · 영역: F21 · 근거: PROJECT_STATUS 7장(색은 토큰 유틸리티만, 글자는 `text-h1` 등 Figma 텍스트 스타일 1:1), `docs/WORKSPACE_DESIGN.md` 'Figma 원본 색상 복원(최종 우선 기준)'
- 방법: `grep -rnoE "#[0-9a-fA-F]{6}"`, 임의값 `-[…px]`, 팔레트 클래스, `rgba(`, 인라인 style, `innerHTML`
- 실제:
  | 위반 유형 | 위치 | 내용 |
  |---|---|---|
  | 색 하드코딩 | `src/app/mobile/push/page.tsx:13,16,32` | `bg-[#09090b]`, `bg-white`×2, `text-white` (잠금화면 데모, 의도적 고정 다크이나 토큰 `bg-canvas`/`text-fg-inverse` 미사용) |
  | 색 하드코딩(그림자) | `workspace-theme.module.css:28,29`, `member-booking-view.module.css:4,13` | `#19243b03`, `#19243b0a`, `#233a6908`, `#19243b05` — 토큰 `--shadow-*` 대신 임의 알파 색 |
  | 타이포 스케일 이탈 | `member-booking-view.tsx:50 text-[26px]`, `notification-monitor.tsx:42 text-[28px]`, `member-booking-view.module.css` 30px/48px, `workspace-theme.module.css` h1 `clamp(28px,2.8vw,36px)` | Figma 텍스트 스타일(display 32 · h1 24 · h2 20 …)에 없는 크기. `WORKSPACE_DESIGN.md`가 10/19 사용자 피드백으로 의도했다고 기록했지만 Figma에는 미반영 |
  | 임의 폭(px) | 87건(대부분 `max-w-[430px]`·`max-w-[760px]`·`w-[440px]` 등 레이아웃 폭, 1차 데모 컴포넌트) | 색·간격 토큰이 아니라 레이아웃 폭이라 위반으로 세지 않음(메모) |
  | 팔레트 클래스 | 없음(`bg-neutral-bg` 등 토큰 이름만 매칭) | — |
  | `rgba(`/인라인 색/innerHTML | 0건 | — |
- 판정: **디자인불일치**(P3 상당) — 색 7건(푸시 3 + 그림자 4), 타이포 5건. `src/app/globals.css` 토큰 체계 자체는 Figma 변수와 1:1(다크 값 포함)
- 증거: 본 로그 표 + grep 출력(`precheck` 작성 시 실행)
- 연관 이슈: DS-01(푸시 데모 색), DS-02(그림자 색), DS-03(워크스페이스 타이포 Figma 미반영)

### F21-02 — 다크 모드 (시스템 설정 추종)
- 기기: 데스크톱 Chrome 헤드리스(1440·500) · 근거: 7장 "다크 모드는 시스템을 따르고 `data-theme`로 고정 가능", globals.css 다크 토큰
- 실제: `/ask`, `/member/bookings`, `/member/schedule`, `/admin/bookings`, `/login`, `/` 라이트·다크 모두 토큰 색으로 전환(배경 #09090b/#18181b, 성공 #052e16 등). 대비 문제 눈에 띄지 않음. `/mobile/push`는 의도적 고정 다크. 워크스페이스 모듈 CSS는 `prefers-color-scheme` 재정의 없이 globals 토큰을 상속(정적) — 로그인 화면은 로그인 필요 → 실화면 미확인
- 판정: **Pass**(공개 화면) + 워크스페이스 **Blocked-환경**
- 증거: `F21-*-light.png` / `F21-*-dark.png` 쌍(ask·member-bookings·member-schedule·admin-bookings·login·home)

### F21-03 — 브레이크포인트 (430 · 820 · 1440)
- 실제: 회원 화면(430) 하단 탭·카드 정상. `/ask` 430 폼 폭 정상. `/admin/bookings`는 820(태블릿)·430에서 표가 가로로 잘려 스크롤 필요(열 숨김·재배치 없음, 사이드바는 숨김). 관리자 모바일은 별도 `/mobile/*`이고 Figma에 태블릿 프레임이 없음. 워크스페이스 예약 행은 768px 미만 세로 배치(`WORKSPACE_DESIGN.md`, 정적)
- 판정: **Blocked-요구사항 미정**(태블릿 레이아웃 정책 부재, 출시 차단 N) — D-TBD-B. 430/1440은 **Pass**
- 증거: `F21-admin-bookings-tablet-light.png`, `F21-admin-bookings-mobile-dark.png`, `F21-admin-today-tablet-light.png`

### F21-04 — Figma 대비 (읽기 전용 `get_screenshot`)
| 화면 | Figma | 결과 |
|---|---|---|
| `/ask` | 155:1022 | 구성·문구·버튼 일치. Figma 프레임은 동의 체크 상태, 코드 기본은 미체크(비활성 버튼) → 의도적 | 
| `/admin/bookings` | 182:2 | 사이드바·필터·탭·열 구성 일치 |
| `/member/bookings` | 21:220 | 다가오는 예약 카드·지난 이용·하단 탭 일치. 코드는 기준 데이터(10/14 17:05 시나리오)대로 '대기 중 1' 카드·참석 확인 문구가 추가됨(7장 규칙 "Figma가 옛 데이터면 코드는 기준 데이터") |
| `/member/schedule` | 21:3 | 코드에 '듀엣' 필터 칩 추가, 19:00 대기 회차가 Figma는 오른쪽 '대기 2번' 버튼, 코드는 왼쪽 인라인 텍스트 '대기 2번 · 자리 나면 알려 드려요'(행동 요소 없음) |
| `/workspace/*`, `/login` | 없음 | Figma 미반영(PROJECT_STATUS 2장, Codex 담당) → 대비 불가 |
- 판정: **디자인불일치**(P3) — `/member/schedule` 대기 행 구성(DS-04). 나머지 공개 화면 **Pass**. 2차 화면은 **Blocked-환경(Figma 프레임 없음)**
- 증거: `figma-155-1022-ask.png`↔`F21-ask-mobile-light.png`, `figma-182-2-admin-bookings.png`↔`F21-admin-bookings-light.png`, `figma-21-220-member-bookings.png`↔`F21-member-bookings-light.png`, `figma-21-3-member-schedule.png`↔`F21-member-schedule-light.png`, `figma-120-3-push.png`(참고 보관)

### F21-05 — 화면별 4상태 매트릭스 (빈·로딩·에러·성공)
| 화면 | 빈 | 로딩 | 에러 | 성공 | 확인 방법 |
|---|---|---|---|---|---|
| `/workspace`(조직 선택) | ○ `workspace-directory.tsx` '없어요' 안내·검색 없음 | ○ `loading.tsx`(role=status, 스켈레톤) | ○ `error.tsx`→`LoadFailure`(role=alert, 다시 시도) | ○ | 정적 + 비로그인 로딩 문구 확인 |
| `/workspace/[t]/branches/[b]/bookings` | ○ '…없어요' 3곳 | ○ 공통 loading | ○ '불러오지 못했어요 … 다시 시도' | ○ | 정적 |
| 알림 현황 탭 | ○ '없어요' | ○ pending/role=status | ○ role=alert + 다시 시도 | ○ | 정적 |
| `/workspace/member` | ○ 예약 없음→수업 탐색, 연결 없음→연결 폼 | ○ 공통 loading + 버튼 pending | ○ 공통 error | ○ role=status 성공 안내 | 정적 |
| 대기 시트 `member-waitlist.tsx` | ○ | ○ | ○(role=status 메시지) | ○ | 정적 |
| `/login` | — | 버튼 진행 상태(screens.md) | 오류 문구(screens.md) | → 이동 | 비로그인 화면만 |
| `/ask` 데모 | — | — | 검증 실패 = 버튼 비활성(문구 없음) | ○ 접수 완료 | 브라우저 |
| `/ask/status` 데모 | — | — | `?state=expired` | pending/answered/requested | 브라우저·curl |
| `/member/*`, `/admin/*`, `/mobile/*` 데모 | 정적 샘플이라 빈·로딩·에러 상태 없음(일부 `?state=`) | — | — | ○ | — |
- 판정: 워크스페이스 **Pass(정적 한정)** — 4상태 코드 존재. 실제 장애·빈 데이터 렌더는 **Blocked-환경**. `/ask` 데모의 '에러' 상태는 안내 문구 없이 버튼만 비활성 → U21-02 A11y-1과 같은 제안
- 메모: 워크스페이스 `loading/error/not-found`는 작업 트리 **미커밋**(Codex) 파일이에요. 커밋 전 코드가 기준이면 P1 결손(`SCREEN_COMPLETENESS_REVIEW.md`)이 그대로예요

### F21-06 — 한국어 표시명 (D-13)
- 실제: 워크스페이스·예약·회원 컴포넌트에서 영어 UI 라벨(Approve/Cancel/Pending/Save…) 0건. 데모 화면도 한국어. 브랜드명 'AI Small Business OS'·'Automation·Analytics' 모듈명은 고유명사
- 판정: **Pass**

## F22 개인정보

### F22-01 — 알림 outbox payload·이메일 본문·알림 현황에 개인정보 없음 (서비스 계층·DB)
- 근거: `docs/NOTIFICATION_OUTBOX.md` "payload에 이름·연락처·사유 없음", "주소를 outbox나 관리자 현황에 넣지 않음", 본문에 고객명·연락처·사유 없음
- 실제: payload 키 = `ends_at,starts_at,program_id,session_id,customer_id,schema_version,previous_session_id`. 고객명(`<script>…`, 이모지 이름 포함) 어느 payload에도 없음. `bookingEmail()` 본문: 일정·안내 문구만, 이름·`<script>` 없음. `getNotificationMonitor`: payload·lease_token·이메일 주소 없음(고객명·프로그램명은 운영자 화면 목적상 포함)
- 판정: **Pass**
- 증거: `service-layer-U22-U25-F22.log` 'U23'·'F22' 절

### F22-02 — 감사 기록 최소화
- 실제: 62건 감사 이벤트(organization.created … waitlist.joined)에 고객명·이메일·연결 코드 원문·사유 문자열 없음. `customer_links`는 `token_hash`만(코드 원문 없음), 이메일은 평문(연결 매칭용, 설계상 필요). `app` 스키마에 phone/address/memo 열 없음(고객은 이름만)
- 판정: **Pass**
- 메모: 감사에 취소·거절 사유가 없어 추적성과 최소화 사이 정책 확인 필요(제안 P-06)

### F22-03 — 민감 메모(알러지 등) 접근 로그
- 실제: 실제 스키마에 메모 열 없음. 데모 `/admin/members/[id]` '내부 메모'는 샘플
- 판정: **Blocked-범위 밖/미구현** (출시 차단 N)

### F22-04 — 고객 데이터 내보내기
- 실제: 데모 `/admin/settings/audit` '내보내기(위험 매우 높음, 재인증)' 화면만. 실제 기능 없음
- 판정: **Blocked-범위 밖/미구현** (출시 차단 N)

### F22-05 — 삭제·탈퇴 요청 처리
- 실제: 데모 `/member/me` '탈퇴 안내'만. D-12(Workspace 삭제 유예 30일)는 '2차 전·전문가 검토 후'. 회원 연결 회수는 있으나 데이터 삭제 아님
- 판정: **Blocked-범위 밖/미구현** (출시 차단 N) — D-TBD-C(보관·삭제 기간)
- 증거: `F21-member-me-light.png`

### F22-06 — 잠금화면 알림 미리보기 노출 (데모)
- 근거: 페르소나 A1/X-08 관찰 항목(고객 이름·시술명 노출 여부). 확정 정책 없음
- 실제: `/mobile/push?hidden=1` → "승인 요청 1건이 있어요 · 잠금을 풀면 볼 수 있어요"(내용 숨김). 기본 `/mobile/push` → 알림 본문에 회원 이름·회차 정보가 보임(데모 디자인상 '내용 보이기 예시'). 실제 푸시 미구현
- 판정: **Blocked-범위 밖/미구현**(실제 푸시 없음) + 데모 화면 확인. 기본값(숨김/표시) 정책은 D-TBD-D
- 증거: `F21-push-hidden-dark.png`, `F21-push-shown-dark.png`
- 연관: X-08(다른 run)

### F22-07 — 비회원 문의 접수 화면 전화번호 가림 (데모)
- 실제: `010-****-5678`로 가림. 판정: **Pass(데모 화면 한정)**. 증거: `U23-02-ask-demo-submitted-masked-phone.jpg`

### F22-08 — 비로그인 응답·오류에 내부 정보 없음
- 실제: 비로그인 `/workspace/*` 초기 HTML에 데이터 없음(U24-02). `not-found.tsx`는 "주소가 변경됐거나 현재 계정으로 이용할 수 없는 화면이에요"로 존재 여부 비노출. webhook `/api/webhooks/resend` GET 405, POST(서명 없음) 503(기본 비활성)
- 판정: **Pass**

---

## 집계 (run-20261021-03)

| 구분 | 수 | ID |
|---|---|---|
| 계획 시나리오 | 45 | U16×3, U17×3, U18×3, U19×3, U20×3, U21×3, U22×3, U23×3, U24×5, U25×3, F21×6, F22×8 |
| Pass | 23 | U16-02(데모), U17-02(데모), U21-02(DOM), U21-03(정적), U22-02, U22-03(정적), U23-01, U23-02(데모), U24-01, U24-02, U24-05(데모), U25-01, U25-02, U25-03(정적), F21-02, F21-05(정적), F21-06, F22-01, F22-02, F22-07(데모), F22-08 + F21-03(430/1440 부분)·F21-04(공개 화면 부분)는 아래 불일치로 집계 |
| Fail | 0 | — |
| 기획불일치 | 0 | — |
| 디자인불일치 | 2 | F21-01(DS-01~03), F21-04(DS-04) |
| Blocked-요구사항 미정 | 2 | U24-03(코드 대입 레이트 리밋), F21-03(태블릿 레이아웃) |
| Blocked-범위 밖/미구현 | 19 | U16-01, U16-03, U17-01, U17-03, U18-01~03, U19-01~03, U20-01~03, U24-04, F22-03, F22-04, F22-05, F22-06 |
| Blocked-환경 | 4 | U21-01(VoiceOver), U22-01(3G 스로틀·로그인), U23-03(관리자 재표시 브라우저), (F21-02/F21-05의 워크스페이스 실화면 부분은 각 항목에 병기) |
| 미실행 | 0 | — |

- 검증 통과율 = 23 ÷ (23 + 0) = **100%** (Fail 0). 판정 완료율 = 23 ÷ 45 = **51%**. 필수 통과율: 이 run은 필수 M 미담당(해당 없음)
- 출시 차단 Blocked: **0건**(모두 N)
- 성능(F18): 미측정(로그인·스로틀 불가)
- 회귀 기준선: 없음(첫 run)
- 종료: 2026-10-21 16:50 KST. 서울 DB 쓰기 0건, 제품 코드 변경 0건

### 이슈 목록
| 이슈ID | 심각도/유형 | 영역 | 제목 | 재현 경로 | 영향 시나리오 | 증거 | 상태 |
|---|---|---|---|---|---|---|---|
| DS-01 | 디자인불일치 P3 | F21 | 잠금화면 데모가 토큰 대신 `bg-[#09090b]`·`bg-white`·`text-white` 사용 | `src/app/mobile/push/page.tsx:13,16,32` | F21-01 | grep | 신규 |
| DS-02 | 디자인불일치 P3 | F21 | 워크스페이스 모듈 CSS 그림자 색 하드코딩 4건(`#19243b03` 등) | `workspace-theme.module.css:28,29`, `member-booking-view.module.css:4,13` | F21-01 | grep | 신규(미커밋 파일) |
| DS-03 | 디자인불일치 P3 | F21 | 워크스페이스 타이포(26/28/30/48px, clamp 28~36)가 Figma 텍스트 스타일 밖 | 같은 파일 + `notification-monitor.tsx:42` | F21-01 | grep | 신규 — Codex Figma 반영 시 결정 필요 |
| DS-04 | 디자인불일치 P3 | F21 | `/member/schedule` 대기 회차 행이 Figma 21:3(버튼)과 다름(인라인 텍스트) | `/member/schedule` 10/14 19:00 행 | F21-04 | `figma-21-3-member-schedule.png`↔`F21-member-schedule-light.png` | 신규 |
| P-01 | 제안(P3 상당) | F17 | 이름에 NUL 문자 입력 시 DB 오류(22P05)가 검증 메시지 대신 일반 실패 문구로 | `createCustomer('a\u0000b')` | U23-01 | 로그 | 제안 |
| P-02 | 제안 | F17/F05 | 제로폭 문자·개행이 이름에 그대로 저장돼 동명이인 혼동·사칭 가능 | `createCustomer('김​하늘')` | U23-01 | 로그 | 제안 |
| P-03 | 제안 | F17 | 타인 신청/대기 ID 조작 시 42501 대신 40001(버전 충돌) 응답 → 존재 여부 암시 | `withdrawMemberRequest(B, linkB, rA)` | U24-01 | 로그 | 제안 |
| P-04 | 제안 | F04 | 취소 뒤 같은 요청 키 재전송이 성공 응답(원래 ID) — 상태 설명 필요 | U22-02 | U22-02 | 로그 | 제안 |
| P-05 | 제안 | F17/F19 | 비로그인 `/workspace/*`가 클라이언트 리다이렉트라 JS 미실행 시 로딩 화면 잔류 | curl `/workspace` | U24-02 | curl | 제안 |
| P-06 | 제안 | F22 | 감사 기록에 취소·거절 사유 미포함(추적성 vs 최소화 정책 확인) | DB `app.audit_events` | F22-02 | 로그 | 제안 |
| A11y-1 | 제안 | F19 | `/ask` 등 폼 오류·비활성 사유가 live region으로 안내되지 않음 | `/ask` DOM | U21-02, F21-05 | DOM JSON | 제안 |
| A11y-2 | 제안 | F19 | `/member/schedule` 요일 버튼 선택 상태(`aria-pressed`) 없음 | `/member/schedule` DOM | U21-02 | DOM JSON | 제안 |
