# run-20261021-02 시나리오 로그 (Run 2 · 사용자 그룹 ①~③ U01~U15)

```
실행 ID: run-20261021-02
대상 릴리스/범위: precheck §2-2 (회차 정원형 예약·회원 연결/신청/변경/취소/대기열·알림 outbox 적재). 미구현 영역은 Blocked-범위 밖
커밋: 754db21 + 미커밋 작업 트리(Codex UI 변경, precheck G1)
환경: 로컬. 서비스 계층 = Docker PostgreSQL 17 `aismall-qa-run02`(0001~0024 적용), 공개 화면 = npx next start -p 3302(기존 .next). 서울 개발 DB ivqvqmdeqgupqezbycqu는 읽기 전용 접속 확인만
실행 수단: 서비스 계층 직접 호출(node --conditions=react-server --import tsx) + DB 조회 + 헤드리스 Chrome(공개 화면)
기기 구분: API/DB(서비스 계층) · 데스크톱 Chrome 헤드리스(모바일 500×900 폭). 실기기 없음
기준 시각/시계 방식: 실제 시계(2026-10-21 16:xx KST) + 상대 시각 데이터(now()+N시간). 고정 시계 없음
수행 주체: Claude(자동)
시작/종료: 2026-10-21 16:18 KST / (아래 끝에 기록)
```

판정 약어: Pass / Fail(P0~P3) / 기획불일치 / 디자인불일치 / Blocked-요구사항 미정 / Blocked-범위 밖/미구현 / Blocked-환경 (Blocked는 출시차단 Y/N 병기).
서비스 계층 결과의 "오류 코드"는 PostgreSQL SQLSTATE(42501 권한 거부, 22023 입력/정책 위반, P0002 대상 없음, 40001 충돌 등)예요. 스크립트와 원시 결과(JSON)는 `evidence/run-20261021-02/`에 있어요.

---
## 그룹 ① 신규 고객 (U01~U05) — 조직 `QA-R2-G1`, 스크립트 `evidence/run-20261021-02/scripts/group1.ts`, 원시 결과 `group1-results.json`

```
시나리오 ID: U01-1
태그: 권장
영역: F03
요구사항 근거: PROJECT_STATUS 2·3장(구현 범위: 회원 연결/신청), 6장 '회원은 직접 신청, 고객은 가입 없이 공개 문의'. 비회원 즉시 예약 기능 없음
사용 데이터: —
전제(Given): 한지우는 회원 연결이 없는 신규 고객
페르소나 실행: 회원가입 없이 바로 예약 → 기대: (요구사항상) 비회원은 공개 문의만 가능 → 실제: 미실행. 실제 구현에는 비회원 예약·공개 문의 접수 백엔드가 없고 `/ask`는 정적 데모
QA 관찰: `/ask` 데모 200 응답 확인(접수 저장 없음)
판정: Blocked-범위 밖/미구현 (출시차단 N — 6장 결정상 비회원 예약은 범위가 아님)
증거: evidence/run-20261021-02/env-ask-mobile.png
재현 경로: http://127.0.0.1:3302/ask
연관 이슈 ID: —
복원 결과: 변경 없음
페르소나 코멘트: "예약 버튼이 없고 문의만 남기라네요. 바로 예약하고 싶었는데."
```

```
시나리오 ID: U01-2
태그: 권장
영역: F19
요구사항 근거: qa-personas U01(Instagram 인앱 실기기 없으면 Blocked)
사용 데이터: —
전제(Given): 실기기 없음
페르소나 실행: 인스타 링크 → 인앱 브라우저로 첫 유입 → 미실행
QA 관찰: —
판정: Blocked-환경 (출시차단 N) → 수동 체크리스트
증거: —
재현 경로: —
연관 이슈 ID: —
복원 결과: —
페르소나 코멘트: —
```

```
시나리오 ID: U01-3
태그: 권장
영역: F01
요구사항 근거: MEMBER_BOOKINGS '사용 순서' 1~2(일회용 코드, 7일, 로그인 이메일 일치), '데이터와 신뢰 경계'(코드 해시만 저장·조회 API 미반환)
사용 데이터: G1 고객 '한지우', 회원 U01(u01@example.test), 타 이메일 세션
전제(Given): 관리자가 고객 한지우에게 u01@example.test용 연결 코드 발급
페르소나 실행(API/DB 서비스 계층): ① 다른 이메일(someone-else@)로 코드 수락 → 기대 거절 → 실제 42501 Access denied ② 본인 이메일로 수락 → 기대 연결 성공 → 실제 성공(연결 ID 발급, 지점 'QA-R2-G1 본점') ③ 같은 코드 재수락 → 기대 거절(일회용) → 실제 42501
QA 관찰: 관리자 연결 목록에 status=active, expires_at=+7일 → 일치. 관리자 스냅샷 JSON에 코드 원문 미포함(true). 첫 연결 직후 회차 0·예약 0(빈 상태)
판정: Pass
증거: evidence/run-20261021-02/group1-results.json#U01-3
재현 경로: inviteCustomer → acceptCustomer(wrong) → acceptCustomer(right) → acceptCustomer(again)
연관 이슈 ID: —
복원 결과: 전용 조직 데이터, 컨테이너 폐기로 복원
페르소나 코멘트: "코드만 넣으니 바로 연결됐어요. 그런데 수업이 하나도 안 보여서 뭘 해야 할지 모르겠어요(신청 열린 프로그램 없음)."
```

```
시나리오 ID: U02-1
태그: 권장
영역: F03
요구사항 근거: MEMBER_BOOKINGS '사용 순서' 4('관리자 확인형 신청은 자리를 확보하지 않아요'), '실제 데이터 화면'(시간·프로그램·잔여석·확정 방식 표시)
사용 데이터: 회원 U02 오세진, 회차 s1(관리자 확인형, +72h, 정원 3), s2(자동 확정, +80h, 정원 2)
전제(Given): 두 프로그램 모두 회원 신청 열림
페르소나 실행(API/DB): 회차 목록을 보고 s1 선택 → 신청 → 기대: 선택한 회차로 승인 대기 생성, 자리 미점유 → 실제: 회원 목록에 프로그램명·시작 시각·정원·확정 수·확정 방식(manual/automatic)·대기 수 노출. 저장된 신청 session_id == s1(true), status=pending, booking_id=null
QA 관찰: 관리자 getBookings의 s1 confirmed=0(자리 미점유) → 일치
판정: Pass
증거: group1-results.json#U02-1
재현 경로: getMemberBookings → requestMemberBooking(link, s1, key, 'manual') → member_requests 조회
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: "회차 이름과 시간, 남은 자리, '관리자 확인'이라는 건 보여요. 다만 이게 뭐가 다른지 설명은 없네요."
```

```
시나리오 ID: U02-2
태그: 권장
영역: F02
요구사항 근거: precheck §2-2(서비스 메뉴·가격·소요시간 미구현)
사용 데이터: U02 회차 목록
전제(Given): —
페르소나 실행: 가격·소요시간 확인 후 선택 → 미실행
QA 관찰: 회원 회차 객체 키 = capacity·confirmation_mode·confirmed·id·name·program_id·starts_at·waiting·waitlist_auto_confirm. 가격 필드 없음, 종료 시각/소요시간 필드 없음(hasPrice=false, hasEnd=false)
판정: Blocked-범위 밖/미구현 (출시차단 N). 제안: 회원 목록에 종료 시각(소요시간)은 회차 데이터에 이미 있으니 노출 검토 → product-proposals
증거: group1-results.json#U02-2
재현 경로: —
연관 이슈 ID: —
복원 결과: —
페르소나 코멘트: "몇 분짜리 수업인지 모르고 신청해야 해요."
```

```
시나리오 ID: U02-3
태그: 권장
영역: F03
요구사항 근거: MEMBER_BOOKINGS '프로그램별 자동 확정'(클라이언트가 본 확정 방식과 현재 설정이 다르면 거절·새로고침 요구, 자동 확정은 신청·예약·승인·감사 원자 저장), NOTIFICATION_OUTBOX(확정 시 알림 요청 같은 트랜잭션)
사용 데이터: U02, 자동 확정 회차 s2
전제(Given): s2 프로그램은 자동 확정
페르소나 실행(API/DB): ① 화면은 '관리자 확인'으로 본 상태로 신청(mode=manual) → 기대 거절 → 실제 40001 "Policy changed" ② 올바른 mode=automatic으로 신청 → 기대 즉시 확정 → 실제 request approved(사유 '프로그램 설정에 따라 자동 확정'), 예약 confirmed v1
QA 관찰: outbox `booking.confirmed` 1건(pending), 관리자 confirmed=1
판정: Pass
증거: group1-results.json#U02-3
재현 경로: requestMemberBooking(mode 불일치) → requestMemberBooking(mode 일치)
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: "바로 확정됐다고 나와서 안심이에요."
```

```
시나리오 ID: U03-1
태그: 권장
영역: F03
요구사항 근거: MEMBER_BOOKINGS '사용 순서' 3(마감은 시작 24시간 전 또는 2시간 전), 6장 '변경·취소 마감은 수업 24시간 전'
사용 데이터: U03 윤보라, 회차 +23h50m / +24h10m (24h 마감 프로그램)
전제(Given): 24h 마감
페르소나 실행(API/DB): ① 23시간 50분 뒤 회차 신청 → 기대 거절 → 실제 22023 "Cannot request", 해당 회차는 회원 목록에서도 제외(late24Listed=false) ② 24시간 10분 뒤 회차 → 기대 가능 → 실제 pending 생성
QA 관찰: 경계 ±10분에서 올바르게 분기
판정: Pass
증거: group1-results.json#U03-1
재현 경로: createSession(+23h50) / (+24h10) → requestMemberBooking
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: "마감된 건 아예 목록에 없네요. 왜 없는지는 말을 안 해줘서 짜증나요(UI 문구는 미검증)."
```

```
시나리오 ID: U03-2
태그: 권장
영역: F03
요구사항 근거: 동일(2시간 마감)
사용 데이터: 2h 마감 프로그램, 회차 +1h50m / +2h10m
전제(Given): —
페르소나 실행(API/DB): 1시간 50분 뒤 → 거절 22023 / 2시간 10분 뒤 → 가능
QA 관찰: —
판정: Pass
증거: group1-results.json#U03-2
재현 경로: 위와 같음
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: —
```

```
시나리오 ID: U03-3
태그: 권장
영역: F03
요구사항 근거: MANUAL_BOOKINGS(입력·표시 한국 시간, 저장 timestamptz), qa-personas U03(자정 넘김 23:30+90분)
사용 데이터: 관리자 확인형 회차 KST 2026-10-23 23:30~10-24 01:00
전제(Given): —
페르소나 실행(API/DB): 자정 넘김 회차를 목록에서 보고 신청 → 기대 생성·노출·신청 가능 → 실제 생성 성공, 회원 목록 노출, DB KST 23:30→01:00 보존, 신청 pending
QA 관찰: starts_at UTC 14:30 = KST 23:30 일치
판정: Pass (서비스 계층. 화면의 날짜 표기(23일/24일)는 미검증)
증거: group1-results.json#U03-3
재현 경로: createSession(KST 23:30, 90분) → getMemberBookings → requestMemberBooking
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: —
```

```
시나리오 ID: U03-4
태그: 권장
영역: F02
요구사항 근거: precheck §2-2(영업시간·일요일 휴무·점심 차단 미구현)
사용 데이터: —
전제(Given): —
페르소나 실행: 일요일·점심 시간 예약 시도 → 미실행(회차는 관리자가 만든 시간만 존재, 영업시간 개념 없음)
QA 관찰: —
판정: Blocked-범위 밖/미구현 (출시차단 N)
증거: —
재현 경로: —
연관 이슈 ID: —
복원 결과: —
페르소나 코멘트: —
```

```
시나리오 ID: U03-5
태그: 권장
영역: F03
요구사항 근거: MEMBER_BOOKINGS '회원 대기열'(꽉 찬 회차만 대기, 자리 있으면 신청하라고 거절), D-04(대기는 예약 아님, 동의 기본 꺼짐)
사용 데이터: 정원 1 회차(다른 고객이 확정), U03
전제(Given): 회차 만석
페르소나 실행(API/DB): ① 만석 회차 신청 → 기대 거절 → 실제 P0002 "Session full" ② 대기 신청(동의 안 함) → 기대 대기 1번, 예약 없음 → 실제 waiting / position 1 / auto_confirm=false, 예약 0건
QA 관찰: 회원 목록에 capacity 1·confirmed 1·waiting 0→1 노출(대안 제시 = 대기)
판정: Pass
증거: group1-results.json#U03-5
재현 경로: confirmBooking(타 고객) → requestMemberBooking → joinWaitlist(consent=false)
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: "꽉 찼다고 하면서 대기는 받아주네요. 자리 나면 알려준다는데 진짜 오는지는 모르겠어요(실발송 없음)."
```

```
시나리오 ID: U04-1
태그: 권장
영역: F05
요구사항 근거: precheck §2-2(전화번호 기반 고객·정규화 매칭 미구현. 고객은 이름만 등록, 회원 식별은 로그인 이메일)
사용 데이터: —
전제(Given): —
페르소나 실행: 전화번호 `010-`, `+82`, 공백 혼합 입력 → 미실행(전화번호 입력 필드 자체가 없음)
QA 관찰: `app.customers`에 전화번호 열 없음(이름·지점만)
판정: Blocked-범위 밖/미구현 (출시차단 N). 연관 M-06
증거: —
재현 경로: —
연관 이슈 ID: M-06
복원 결과: —
페르소나 코멘트: —
```

```
시나리오 ID: U04-2
태그: 권장
영역: F05
요구사항 근거: MANUAL_BOOKINGS '코드와 데이터 구조'(bookings.ts 입력 검증), qa-personas U04(유효성 메시지 이해 가능)
사용 데이터: 고객 이름 '  임도현  ', '   '
전제(Given): 관리자 등록 경로
페르소나 실행(API/DB, 관리자 대행): ① 앞뒤 공백 이름 → 기대 저장(형식 일관) → 실제 저장값 '임도현'(길이 3, 공백 제거) ② 공백만 → 기대 거절·이해 가능한 메시지 → 실제 거절 "1~120자로 입력해 주세요."
QA 관찰: 저장 형식 일관(trim)
판정: Pass
증거: group1-results.json#U04-2
재현 경로: createCustomer('  임도현  ') / createCustomer('   ')
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: "메시지는 알아듣겠어요."
```

```
시나리오 ID: U04-3
태그: 권장
영역: F01
요구사항 근거: MEMBER_BOOKINGS(해당 이메일의 확인된 계정으로 코드 수락). 대소문자 정규화 규칙은 문서에 명시 없음
사용 데이터: 초대 이메일 'U04@Example.test', 로그인 검증 이메일 'u04@example.test'
전제(Given): —
페르소나 실행(API/DB): 대소문자가 다른 이메일로 코드 수락 → 기대(문서 미명시; 사용자 관점에선 같은 주소) → 실제 수락 성공(정규화됨)
QA 관찰: 같은 고객에 두 번째 초대 시 "Already linked or revoked"(42501) — 연결 후 재초대 차단은 문서('재연결 미지원')와 일치
판정: Pass (정규화 동작 확인. 규칙 명문화는 product-proposals에 제안)
증거: group1-results.json#U04-3
재현 경로: inviteCustomer('U04@Example.test') → acceptCustomer(session email 'u04@example.test')
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: "대문자로 적었는데도 됐어요."
```

```
시나리오 ID: U04-4
태그: 권장
영역: F04
요구사항 근거: MANUAL_BOOKINGS '등록 재시도·선택 검색'(같은 키·같은 입력 → 기존 ID, 다른 내용 → 충돌)
사용 데이터: 고객 '임도현 재시도', 요청 키 1개
전제(Given): 자동완성/더블 제출로 같은 요청이 두 번 감
페르소나 실행(API/DB): 같은 키로 두 번 등록 → 기대 같은 ID·1건 → 실제 sameId=true, count=1 / 같은 키 다른 이름 → 기대 충돌 → 실제 P0003 "Registration request conflict"
QA 관찰: —
판정: Pass
증거: group1-results.json#U04-4
재현 경로: createCustomer(name,key) ×2 → createCustomer(other,key)
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: —
```

```
시나리오 ID: U05-1
태그: 권장
영역: F03
요구사항 근거: MEMBER_BOOKINGS(계정 연결은 기존 예약 내역도 보여 주는 권한), '내 예약' 화면 정의
사용 데이터: U05 강민재(수신 동의 없음), 관리자가 확정한 예약 1건
전제(Given): 알림 수신 동의를 하지 않아 확인 메일을 받지 못함
페르소나 실행(API/DB): 로그인(검증된 세션) 후 내 예약 조회 → 기대 알림 없이도 본인 예약 보임 → 실제 confirmed 예약·프로그램명·시작 시각·취소 가능 여부 노출
QA 관찰: notification.enabled=false(기본 꺼짐)인데도 조회 가능
판정: Pass
증거: group1-results.json#U05-1
재현 경로: confirmBooking(관리자) → getMemberBookings(U05)
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: "메일은 안 왔지만 들어가 보니 예약이 있네요. 다행."
```

```
시나리오 ID: U05-2
태그: 권장
영역: F17/F20
요구사항 근거: MEMBER_BOOKINGS '데이터와 신뢰 경계'(본인 활성 연결만), MANUAL_BOOKINGS 역할표(비소속 불가), D-16(조직 간 분리)
사용 데이터: U05 예약, 다른 회원 U05b, 비연결 사용자, 타 조직 QA-R2-X 오너
전제(Given): —
페르소나 실행(API/DB): ① 다른 회원이 내 예약을 보는가 → 기대 불가 → 실제 미노출 ② 연결 없는 로그인 사용자 → 연결 0건 ③ 타 조직 오너가 이 지점 예약 조회 → 기대 거부 → 실제 AccessDenied "접근할 수 없는 조직 또는 지점이에요." ④ runtime 역할로 컨텍스트 없이 `SELECT app.bookings` → 0행(RLS)
QA 관찰: 전부 차단
판정: Pass
증거: group1-results.json#U05-2
재현 경로: 스크립트 U05-2 블록
연관 이슈 ID: M-17(연관)
복원 결과: 폐기
페르소나 코멘트: —
```

```
시나리오 ID: U05-3
태그: 권장
영역: F10
요구사항 근거: NOTIFICATION_OUTBOX(확정 시 outbox 적재, 발송 직전 수신 동의 검사), PROJECT_STATUS 2장(회원 수신 선택·발송 판정)
사용 데이터: U05 예약의 outbox 행
전제(Given): 수신 동의 기본 꺼짐
페르소나 실행: (회원 행동 없음)
QA 관찰: outbox `booking.confirmed` 1건 적재 → 워커 점유 성공 → prepare 결과 `{allowed:false, reason:'consent_missing'}` → 발송 안 함. 예약 조회에는 영향 없음(U05-1)
판정: Pass
증거: group1-results.json#U05-3
재현 경로: claimScopedBookingNotifications(worker) → prepareBookingNotification
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: —
```

```
시나리오 ID: U05-4
태그: 권장
영역: F10
요구사항 근거: precheck §2-2(재알림 요청 미구현. `/ask/resend`는 공개 문의 데모 전용)
사용 데이터: —
전제(Given): —
페르소나 실행: 예약 확인 알림 다시 받기 → 미실행(기능 없음; 회원은 수신 동의를 켜도 과거 이벤트는 소급 발송되지 않음 — NOTIFICATION_OUTBOX '과거 이벤트 소급 생성 안 함')
QA 관찰: —
판정: Blocked-범위 밖/미구현 (출시차단 N)
증거: —
재현 경로: —
연관 이슈 ID: —
복원 결과: —
페르소나 코멘트: "다시 보내 달라고 할 데가 없어요."
```

## 그룹 ② 단골 고객 (U06~U10) — 조직 `QA-R2-G2`, 스크립트 `scripts/group2.ts`, 원시 결과 `group2-results.json`

```
시나리오 ID: U06-1
태그: 권장
영역: F03
요구사항 근거: MEMBER_BOOKINGS '프로그램별 자동 확정'(신청 즉시 확정·원자 저장), NOTIFICATION_OUTBOX(확정 1건)
사용 데이터: U06 서예린, 자동 확정 프로그램 회차 s1(+72h)·s2(+96h)
전제(Given): s1을 이미 신청해 확정됨(월 2회 같은 수업)
페르소나 실행(API/DB): 같은 프로그램의 다음 회차 s2를 신청 → 기대 즉시 확정, 기존 예약 유지 → 실제 두 신청 모두 approved, 예약 2건 confirmed(같은 program_id), 서비스 호출 2ms
QA 관찰: s2 예약 outbox `booking.confirmed` 1건. '지난 예약 그대로' 복사 기능은 없고 회차를 다시 골라야 함(1분 이내 여부는 UI 미검증)
판정: Pass
증거: group2-results.json#U06-1
재현 경로: requestMemberBooking(s1,'automatic') → requestMemberBooking(s2,'automatic')
연관 이슈 ID: M-02(연관, 담당자 부분 제외)
복원 결과: 폐기
페르소나 코멘트: "매번 회차를 다시 골라야 하네요. '지난번처럼' 버튼이 있으면 좋겠어요."
```

```
시나리오 ID: U06-2
태그: 권장
영역: F07
요구사항 근거: precheck §2-2(담당자 배정·충돌 미구현)
사용 데이터: —
전제(Given): —
페르소나 실행: 같은 담당자 유지 → 미실행(담당자 개념 없음)
QA 관찰: 회차·예약 데이터에 담당자 필드 없음
판정: Blocked-범위 밖/미구현 (출시차단 N)
증거: —
재현 경로: —
연관 이슈 ID: M-02
복원 결과: —
페르소나 코멘트: —
```

```
시나리오 ID: U06-3
태그: 권장
영역: F04
요구사항 근거: MANUAL_BOOKINGS(같은 고객의 동일 회차 활성 예약은 한 건), MEMBER_BOOKINGS(중복 예약 거절)
사용 데이터: U06, 이미 확정한 s2
전제(Given): s2 확정 예약 보유
페르소나 실행(API/DB): s2를 다시 신청(새 요청 키) → 기대 거절 → 실제 22023 "Cannot request", s2 예약 1건·확정 1
QA 관찰: —
판정: Pass
증거: group2-results.json#U06-3
재현 경로: requestMemberBooking(s2, 새 키)
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: —
```

```
시나리오 ID: U07-1
태그: 권장
영역: F03
요구사항 근거: D-05(노쇼 반복 제한은 v1에 없음, 기록만), 6장
사용 데이터: U07 조현우, 종료된 회차 2개에 노쇼 기록(회차 시각은 admin UPDATE로 과거 이동 — 픽스처 조작), 새 회차 +72h
전제(Given): 노쇼 2회 이력
페르소나 실행(API/DB): 다시 신청 → 기대 제한 없이 접수(D-05) → 실제 pending 생성
QA 관찰: 회원 스냅샷에 플래그·패널티 필드 없음(flagFieldPresent=false). 자동화 규칙 없음
판정: Pass (D-05 기준). 노쇼 정책 자체는 미정 → product-proposals D-TBD
증거: group2-results.json#U07-1
재현 경로: recordAttendance(no_show)×2 → requestMemberBooking
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: "눈치 봤는데 그냥 신청되네요."
```

```
시나리오 ID: U07-2
태그: 권장
영역: F03
요구사항 근거: 6장 '이용 결과는 예약 상태와 따로 기록', MANUAL_BOOKINGS 7
사용 데이터: 위 노쇼 2건
전제(Given): —
페르소나 실행(API/DB): 내 예약에서 지난 수업 확인 → 기대 예약은 confirmed 유지, 이용 결과 no_show → 실제 [confirmed, no_show]×2, 회원 본인에게도 attendance=no_show 노출
QA 관찰: 버전 2(출석 기록으로 증가)
판정: Pass
증거: group2-results.json#U07-2
재현 경로: bookingRow / getMemberBookings
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: "지난 노쇼가 그대로 보여요. 좀 민망하지만 정확하긴 해요."
```

```
시나리오 ID: U07-3
태그: 권장
영역: F11
요구사항 근거: D-05(노쇼 반복 제한 없음), precheck §2-2(자동화 미구현)
사용 데이터: —
전제(Given): —
페르소나 실행: 노쇼 2회 플래그 자동화 발동 확인 → 미실행(기능 없음)
QA 관찰: —
판정: Blocked-범위 밖/미구현 (출시차단 N)
증거: —
재현 경로: —
연관 이슈 ID: —
복원 결과: —
페르소나 코멘트: —
```

```
시나리오 ID: U07-4
태그: 권장
영역: F04
요구사항 근거: MANUAL_BOOKINGS 7(시작 후 출석, 종료 후 노쇼, 시간이 지나도 자동 출석 없음)
사용 데이터: 진행 중 회차(시작 -30m, 종료 +30m), 종료된 회차(-200m~-140m)
전제(Given): —
페르소나 실행(관리자 대행, API/DB): ① 진행 중 회차에 노쇼 기록 → 기대 거절 → 실제 22023 "Invalid attendance" ② 진행 중 출석 기록 → 가능 ③ 종료된 회차 미기록 예약 → 기대 unrecorded 유지 → 실제 unrecorded
QA 관찰: —
판정: Pass
증거: group2-results.json#U07-4
재현 경로: recordAttendance(no_show, 종료 전) / recordAttendance(attended) / bookingRow
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: —
```

```
시나리오 ID: U08-1
태그: 권장
영역: F05/F22
요구사항 근거: precheck §2-2(고객 내부 메모 미구현. `/admin/members/[id]` 내부 메모는 정적 데모)
사용 데이터: —
전제(Given): —
페르소나 실행: 알러지 정보 등록·예약 시 반영 확인 → 미실행
QA 관찰: `app.customers`에 메모 열 없음
판정: Blocked-범위 밖/미구현 (출시차단 N)
증거: —
재현 경로: —
연관 이슈 ID: —
복원 결과: —
페르소나 코멘트: "알러지를 적을 데가 없어요. 신청 사유 칸도 없고요."
```

```
시나리오 ID: U08-2
태그: 권장
영역: F22
요구사항 근거: MEMBER_BOOKINGS(거절 사유는 해당 회원에게 보임, 스냅샷은 본인 기록만)
사용 데이터: U08 문가영, 다른 회원 U08b, 같은 회차 신청 2건, U08 신청 거절 사유 '알러지 확인 필요해요'
전제(Given): 관리자가 U08 신청을 사유와 함께 거절
페르소나 실행(API/DB): 내 신청 결과 보기 → 기대 내 거절 사유 보임 → 실제 보임. 다른 회원 화면에 내 사유·내 이름 미노출(false/false). 내 화면에 다른 회원 이름·신청 ID 미노출(false/false)
QA 관찰: 스냅샷 최상위 키 bookings·branch·id·notification·organization·requests·sessions·waitlists — 직원용 필드 없음
판정: Pass
증거: group2-results.json#U08-2
재현 경로: decideMemberRequest(reject, reason) → getMemberBookings(둘 다)
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: —
```

```
시나리오 ID: U08-3
태그: 권장
영역: F09
요구사항 근거: D-09(직원은 관리 레벨 아님), MEMBER_BOOKINGS(직원 초대 불가·승인 권한은 운영자)
사용 데이터: G2 직원 계정(branch_staff, 지점 배정)
전제(Given): —
QA 관찰(페르소나 행동 없음): 직원 세션으로 회원 연결 목록·승인 대기 조회 → 42501 Access denied / 승인 시도 → 42501
판정: Pass (직원에게 회원 이메일·대기 목록 비노출. 직원의 '조회' 허용 범위는 문서에 명시가 없어 product-proposals에 기록)
증거: group2-results.json#U08-3
재현 경로: getMemberAdministration(staff) / decideMemberRequest(staff)
연관 이슈 ID: M-11(연관)
복원 결과: 폐기
페르소나 코멘트: —
```

```
시나리오 ID: U09-1
태그: 권장
영역: F13
요구사항 근거: precheck §2-2(후기 미구현)
사용 데이터: —
전제(Given): —
페르소나 실행: 지난 방문 후기 작성 → 미실행
QA 관찰: —
판정: Blocked-범위 밖/미구현 (출시차단 N)
증거: —
재현 경로: —
연관 이슈 ID: —
복원 결과: —
페르소나 코멘트: "후기 남길 데가 없네요."
```

```
시나리오 ID: U09-2
태그: 권장
영역: F03
요구사항 근거: MEMBER_BOOKINGS '내 예약'(지난 이용·취소 구분), 6장(이용 결과 별도 기록)
사용 데이터: U09 배성민, 종료된 회차 출석 기록
전제(Given): —
페르소나 실행(API/DB): 지난 방문 확인 → 기대 지난 예약·출석 결과 노출, 변경·취소 불가 → 실제 confirmed/attended, cancellable=false, reschedulable=false. 종료 회차는 신청 목록에서 제외
QA 관찰: —
판정: Pass
증거: group2-results.json#U09-2
재현 경로: recordAttendance(attended) → getMemberBookings
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: —
```

```
시나리오 ID: U09-3
태그: 권장
영역: F03
요구사항 근거: MEMBER_BOOKINGS(미래 회차만 제공)
사용 데이터: 시작 30분 지난 회차
전제(Given): —
페르소나 실행(API/DB): 이미 시작한 회차 신청 → 기대 목록 제외·거절 → 실제 미노출, 22023
QA 관찰: —
판정: Pass
증거: group2-results.json#U09-3
재현 경로: requestMemberBooking(시작된 회차)
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: —
```

```
시나리오 ID: U10-1
태그: 권장
영역: F05
요구사항 근거: MANUAL_BOOKINGS '등록 재시도'(이름 유일 제한 없음), MEMBER_BOOKINGS(지점당 한 계정은 한 고객, 본인 기록만)
사용 데이터: 동명이인 '신하은' 고객 2명(각각 다른 이메일 u10a/u10b), 서로 다른 회차 예약
전제(Given): —
페르소나 실행(API/DB): 각자 내 예약 조회 → 기대 본인 것만 → 실제 aSeesB=false, bSeesA=false, 고객 ID 분리
QA 관찰: —
판정: Pass
증거: group2-results.json#U10-1
재현 경로: member×2(같은 이름) → confirmBooking 각각 → getMemberBookings
연관 이슈 ID: M-07(연관)
복원 결과: 폐기
페르소나 코멘트: "내 것만 보여서 안심이에요."
```

```
시나리오 ID: U10-2
태그: 권장
영역: F15
요구사항 근거: MANUAL_BOOKINGS '등록 재시도·선택 검색'(이름/짧은 ID 검색), MEMBER_BOOKINGS(동명이인과 이메일 확인 뒤 연결)
사용 데이터: 관리자 검색 '신하은'
전제(Given): —
QA 관찰(관리자 대행): 검색 결과 2건, 라벨 '신하은 · f658dcda' / '신하은 · fc6b25ae'(짧은 ID로 구분, 중복 없음). 회원 연결 목록은 이메일로 구분
판정: Pass (구분 수단이 ID 8자뿐이라 운영자가 사람을 식별하기엔 약함 → product-proposals)
증거: group2-results.json#U10-2
재현 경로: searchBookingChoices('customer','신하은')
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: —
```

```
시나리오 ID: U10-3
태그: 권장
영역: F03
요구사항 근거: MANUAL_BOOKINGS(동일 고객·동일 회차만 1건 제한, 고객이 다르면 허용)
사용 데이터: 정원 2 회차에 동명이인 둘
전제(Given): —
QA 관찰: 두 고객 모두 확정(confirmed=2)
판정: Pass
증거: group2-results.json#U10-3
재현 경로: confirmBooking(a,s2) → confirmBooking(b,s2)
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: —
```

```
시나리오 ID: U10-4
태그: 권장
영역: F17
요구사항 근거: MEMBER_BOOKINGS '데이터와 신뢰 경계'(함수가 본인의 활성 연결 확인)
사용 데이터: A 세션으로 B의 연결 ID 사용
전제(Given): —
페르소나 실행(API/DB): B의 연결 ID로 신청 / A의 연결로 B의 예약 취소 → 기대 모두 거절 → 실제 42501×2, B 예약 변동 없음
QA 관찰: —
판정: Pass
증거: group2-results.json#U10-4
재현 경로: requestMemberBooking(b.link, A 세션) / cancelMemberBooking(a.link, bb)
연관 이슈 ID: M-17(연관)
복원 결과: 폐기
페르소나 코멘트: —
```

## 그룹 ③ 변경·취소 (U11~U15) — 조직 `QA-R2-G3`, 스크립트 `scripts/group3.ts`, 원시 결과 `group3-results.json`

```
시나리오 ID: U11-1
태그: 권장
영역: F04
요구사항 근거: 6장 '변경·취소 마감은 수업 24시간 전'(예외는 참석 확인 응답뿐), D-05(패널티 없음), MEMBER_BOOKINGS '회원 직접 취소'
사용 데이터: U11 홍지훈, 확정 예약(회차를 admin UPDATE로 시작 2시간 전으로 이동 — 고정 시계 대체)
전제(Given): 수업 2시간 전
페르소나 실행(API/DB): 취소 시도 → 기대 거절(마감 지남), 사전 고지(cancellable=false) → 실제 내 예약 cancellable=false, 취소 호출 22023 "Cancellation closed"
QA 관찰: ① 예약 상태 confirmed v1 유지 ② 슬롯 1/1 유지 ③ 관리자 알림: 생성 없음(관리자 알림 자체 미구현 → U11-4) ④ 패널티: 필드·기록 없음(D-05와 일치)
판정: Pass (서비스 계층. '취소 정책 사전 고지' 문구는 UI 미검증)
증거: group3-results.json#U11-1
재현 경로: confirmBooking → UPDATE sessions(+120분) → getMemberBookings → cancelMemberBooking
연관 이슈 ID: M-03(연관)
복원 결과: 폐기
페르소나 코멘트: "미안해서 취소하려 했는데 안 된대요. 그럼 못 간다고 말할 데라도 있어야 하는데(참석 확인 응답 미구현)."
```

```
시나리오 ID: U11-2
태그: 권장
영역: F04
요구사항 근거: D-04·D-18(동의+프로그램 설정일 때 3시간 전까지 자동 확정, 확정 후 1시간 안 취소 허용), MEMBER_BOOKINGS '회원 대기열'(감사 grace=true)
사용 데이터: 대기 자동 확정 프로그램, 정원 1 회차(+30h, 다른 고객 확정), U11 대기(동의 켬)
전제(Given): 관리자가 기존 예약 취소 → 자리 해제
페르소나 실행(API/DB): ① 자리 나면 자동 확정 → 기대 예약 confirmed(from_waitlist) → 실제 confirmed, 대기 상태 confirmed·사유 '자리가 나서 자동 확정' ② 회차를 2시간 전으로 이동(24h 마감 안)해도 확정 후 1시간 안 → 기대 취소 가능 → 실제 cancellable=true, 취소 성공, 감사 grace=true, 자리 0
QA 관찰: 자동 확정 예약은 사용자 행위 없이 생겼고 1시간 예외가 적용됨
판정: Pass
증거: group3-results.json#U11-2
재현 경로: joinWaitlist(consent=true) → cancelBooking(관리자) → UPDATE sessions(+120분) → cancelMemberBooking
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: "자동으로 잡혀서 놀랐는데 바로 취소할 수 있어 다행이에요."
```

```
시나리오 ID: U11-3
태그: 권장
영역: F04
요구사항 근거: 6장 예외('못 가요' 응답 시 마감 지나도 취소, 사유 '참석 확인 응답'), precheck §2-2(참석 확인 응답 미구현. `/member/notices/attendance`는 데모)
사용 데이터: —
전제(Given): —
페르소나 실행: 참석 확인에 '못 가요' 응답 → 미실행
QA 관찰: 취소 사유 예외 경로 없음
판정: Blocked-범위 밖/미구현 (출시차단 **Y 검토 필요** — 6장 확정 규칙의 유일한 마감 예외가 없어 당일 취소 경로가 전혀 없음. 파일럿 범위 결정 필요)
증거: —
재현 경로: —
연관 이슈 ID: —
복원 결과: —
페르소나 코멘트: —
```

```
시나리오 ID: U11-4
태그: 권장
영역: F10
요구사항 근거: precheck §2-2(관리자 알림 미구현. outbox는 회원 수신자 전용)
사용 데이터: —
전제(Given): —
페르소나 실행: (없음)
QA 관찰: 취소 시 관리자 대상 알림 행 없음
판정: Blocked-범위 밖/미구현 (출시차단 N)
증거: group3-results.json#U11-1(adminNotificationRows=0)
재현 경로: —
연관 이슈 ID: M-03
복원 결과: —
페르소나 코멘트: —
```

```
시나리오 ID: U11-5
태그: 권장
영역: F04
요구사항 근거: MEMBER_BOOKINGS '회원 직접 취소'(24h 전, 사유 1~200자, 감사 원자 저장, 잔여석 반환), NOTIFICATION_OUTBOX(취소 알림 1건)
사용 데이터: U11, +72h 예약
전제(Given): —
페르소나 실행(API/DB): 사유와 함께 취소 → 기대 성공 → 실제 cancelled v2, 사유 저장
QA 관찰: 자리 0, 감사 `booking.cancelled` 1건(actor=회원, source=member), outbox confirmed v1 + cancelled v2 각 1건
판정: Pass
증거: group3-results.json#U11-5
재현 경로: cancelMemberBooking(+72h)
연관 이슈 ID: M-03(연관)
복원 결과: 폐기
페르소나 코멘트: —
```

```
시나리오 ID: U12-1
태그: 권장
영역: F04
요구사항 근거: **D-02(a)** "관리자 확인 프로그램에서 회차 이동 시 다시 승인 대기, 기존 예약은 승인될 때까지 유지" ↔ **MEMBER_BOOKINGS '회원 직접 회차 변경'** "이미 확정된 예약을 같은 프로그램 안에서 옮길 때는 다시 승인받지 않아요" (PROJECT_STATUS 3장도 같은 구현을 완료로 기록)
사용 데이터: U12 권나래, 관리자 확인형 프로그램 s1(+72h) 확정 예약, s2(+73h)
전제(Given): 관리자 확인형 프로그램
페르소나 실행(API/DB): 1시간 뒤 회차로 변경 → 기대(D-02) 승인 대기 생성·기존 예약 유지 / 기대(구현 문서) 즉시 이동 → 실제 즉시 confirmed로 s2 이동(같은 예약 ID, v2), 승인 대기 0건, s1 자리 0·s2 자리 1
QA 관찰: 중복 예약 없음(s1 0/s2 1), 회원 화면 s2 confirmed
판정: 기획불일치 — 결정 질문: "관리자 확인형 프로그램에서 회원이 직접 회차를 옮길 때 재승인이 필요한가(D-02 유지) 아니면 확정 유지 이동을 허용하는가(현 구현)?" → product-proposals D-TBD
증거: group3-results.json#U12-1
재현 경로: rescheduleMemberBooking(manual 프로그램, s1→s2)
연관 이슈 ID: R2-I02
복원 결과: 폐기
페르소나 코멘트: "바로 옮겨져서 편했어요. 그런데 처음엔 관리자 확인을 받았는데 옮길 땐 안 받네요?"
```

```
시나리오 ID: U12-2
태그: 권장
영역: F10
요구사항 근거: NOTIFICATION_OUTBOX(회차 변경 시 알림 요청 1건, 유일 키 = 예약 ID·버전)
사용 데이터: U12 예약
전제(Given): —
QA 관찰: outbox `booking.confirmed`(v1) 1건 + `booking.rescheduled`(v2) 1건. v2 행 수 = 1(알림 1회)
판정: Pass (실제 발송은 없음 — 적재 기준)
증거: group3-results.json#U12-2
재현 경로: outboxFor(booking)
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: —
```

```
시나리오 ID: U12-3
태그: 권장
영역: F04
요구사항 근거: MEMBER_BOOKINGS '회원 직접 회차 변경'(원래·새 회차 모두 24h 초과, 같은 지점·프로그램만)
사용 데이터: +20h 회차, 다른 프로그램 회차
전제(Given): —
페르소나 실행(API/DB): ① 24h 안 회차로 이동 → 거절 22023 ② 24h 안 예약을 밖으로 이동 → 거절 ③ 다른 프로그램 회차로 → 거절. 예약 불변
QA 관찰: —
판정: Pass
증거: group3-results.json#U12-3
재현 경로: rescheduleMemberBooking ×3
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: —
```

```
시나리오 ID: U13-1
태그: 권장
영역: F04
요구사항 근거: precheck §2-2(비회원 예약 미구현)
사용 데이터: —
전제(Given): U13은 비회원
페르소나 실행: 비회원 예약 폼 더블클릭 → 미실행. 멱등성은 회원 자동 확정 신청으로 대체 검증(U13-2~5, 원래 환경 Pass로 바꾸지 않음)
QA 관찰: —
판정: Blocked-범위 밖/미구현 (출시차단 N)
증거: —
재현 경로: —
연관 이슈 ID: M-04
복원 결과: —
페르소나 코멘트: —
```

```
시나리오 ID: U13-2
태그: 권장
영역: F04
요구사항 근거: MEMBER_BOOKINGS(신청 키 재시도는 같은 신청 반환, 자동 확정은 같은 요청 키 → 같은 결과), NOTIFICATION_OUTBOX(재시도는 중복 이벤트 없음)
사용 데이터: U13 류태양, 자동 확정 회차(정원 3), 요청 키 1개
전제(Given): 더블클릭(동시 2회) + 응답 유실 후 재전송(순차 1회)
페르소나 실행(API/DB): 같은 키 동시 2회 → 둘 다 같은 신청 ID 반환 / 재전송 → 같은 ID
QA 관찰: 신청 1건, 예약 1건, outbox 1건, 자리 1
판정: Pass
증거: group3-results.json#U13-2
재현 경로: Promise.all(requestMemberBooking×2, 같은 키) → requestMemberBooking(같은 키)
연관 이슈 ID: M-04(연관)
복원 결과: 폐기
페르소나 코멘트: "여러 번 눌렀는데 하나만 잡혔어요. 좋아요."
```

```
시나리오 ID: U13-4
태그: 권장
영역: F04
요구사항 근거: MEMBER_BOOKINGS(중복 예약·기존 대기 있으면 새 신청 거절)
사용 데이터: 새로고침 후 새 요청 키
전제(Given): 이미 확정 보유
페르소나 실행(API/DB): 새 키로 같은 회차 재신청 → 기대 거절 → 실제 22023, 확정 예약 1건 유지
QA 관찰: —
판정: Pass
증거: group3-results.json#U13-4
재현 경로: requestMemberBooking(새 키)
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: —
```

```
시나리오 ID: U13-5
태그: 권장
영역: F04
요구사항 근거: MEMBER_BOOKINGS '프로그램별 자동 확정'(예약 취소 후 재전송해도 되살리지 않음), MANUAL_BOOKINGS(취소된 예약의 원래 요청 재전송은 부활 없음)
사용 데이터: 취소한 예약 + 원래 요청 키
전제(Given): 예약 취소 완료
페르소나 실행(API/DB): 뒤로가기로 원래 요청 재전송 → 기대 부활 없음 → 실제 같은 신청 ID 반환, 예약 status=cancelled 유지, 확정 0건
QA 관찰: 취소 예약 재활성화 없음(불변 조건)
판정: Pass
증거: group3-results.json#U13-5
재현 경로: cancelMemberBooking → requestMemberBooking(원래 키)
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: —
```

```
시나리오 ID: U14-1
태그: 권장
영역: F04
요구사항 근거: MANUAL_BOOKINGS(취소 시 정원 즉시 복구), MEMBER_BOOKINGS(취소 후 잔여석 반환), 6장 '기본은 알림 후 선착순'
사용 데이터: U14 전소율, 경쟁 회원, 정원 1 자동 확정 회차
전제(Given): U14 확정 후 취소
페르소나 실행(API/DB): 취소 → 자리 0/1 즉시 → 경쟁 회원 신청 성공 → U14 재시도 → P0002 "Session full"
QA 관찰: 옛 예약 cancelled v2 유지
판정: Pass (슬롯 즉시 해제·선착순)
증거: group3-results.json#U14-1
재현 경로: requestMemberBooking → cancelMemberBooking → requestMemberBooking(경쟁) → requestMemberBooking(본인)
연관 이슈 ID: M-03(연관)
복원 결과: 폐기
페르소나 코멘트: "취소하자마자 남이 가져갔어요. 그건 제 잘못이죠."
```

```
시나리오 ID: U14-2
태그: 권장
영역: F04
요구사항 근거: MANUAL_BOOKINGS(취소 후 새 예약은 새 요청 UUID, 취소 예약 부활 없음)
사용 데이터: 정원 1 회차, 같은 회원 취소→재신청
전제(Given): —
페르소나 실행(API/DB): 취소 후 같은 회차 재신청(새 키) → 기대 새 예약 confirmed, 옛 예약 cancelled 유지 → 실제 새 ID 생성(옛 ID와 다름), 옛 행 cancelled, 자리 1/1
QA 관찰: 부분 유일 인덱스(확정만)로 재예약 허용 확인
판정: Pass
증거: group3-results.json#U14-2
재현 경로: cancelMemberBooking → requestMemberBooking(새 키)
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: —
```

```
시나리오 ID: U14-3
태그: 권장
영역: F04/F10
요구사항 근거: D-19(자동 확정 안 된 대기 회원에게 선착순 안내, 예약 생성 없음), D-04(동의 기본 꺼짐)
사용 데이터: 관리자 확인형 정원 1 회차, U14 확정, 경쟁 회원 대기(동의 안 함)
전제(Given): U14 취소로 자리 해제
QA 관찰: 대기 상태 waiting 유지(자동 확정 없음), 대기 회원 예약 0, outbox `waitlist.seat_opened` 1건(pending), 감사 `waitlist.seat_opened` 1건, 자리 0/1
판정: Pass (적재까지. 실발송 없음)
증거: group3-results.json#U14-3
재현 경로: joinWaitlist(consent=false) → cancelMemberBooking(U14)
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: —
```

```
시나리오 ID: U15-1
태그: 권장
영역: F04
요구사항 근거: precheck §2-2(결제 미구현), 6장('이용권' 문구 없음, v1 결제 없음)
사용 데이터: —
전제(Given): —
페르소나 실행: 선결제 후 취소 → 미실행
QA 관찰: —
판정: Blocked-범위 밖/미구현 (출시차단 N)
증거: —
재현 경로: —
연관 이슈 ID: —
복원 결과: —
페르소나 코멘트: —
```

```
시나리오 ID: U15-2
태그: 권장
영역: F06
요구사항 근거: 환불 기준·문의 접수 정책이 Decisions·PROJECT_STATUS 어디에도 없음. 문의 접수 백엔드 미구현(`/ask`는 데모)
사용 데이터: —
전제(Given): —
페르소나 실행: 환불 기준 안내 보기·문의 접수 → 미실행
QA 관찰: 취소 사유 칸에 환불 문의를 적는 것 외 경로 없음(U15-3)
판정: Blocked-요구사항 미정 (출시차단 N) → D-TBD(환불·결제 안내 정책)
증거: —
재현 경로: —
연관 이슈 ID: —
복원 결과: —
페르소나 코멘트: "환불 얘기를 어디에 해야 하는지 모르겠어요."
```

```
시나리오 ID: U15-3
태그: 권장
영역: F04
요구사항 근거: MEMBER_BOOKINGS '회원 직접 취소'(사유 1~200자 필수, 잘못된 사유 거절), MANUAL_BOOKINGS(사유 저장)
사용 데이터: U15 고준혁, 확정 예약 3건
전제(Given): —
페르소나 실행(API/DB): ① 공백 사유 → 거절 "취소 사유를 1~200자로 입력해 주세요." ② 201자 → 거절(같은 메시지) ③ 정상 사유 '환불 문의드려요…' → 성공, 저장
QA 관찰: 관리자 취소 목록에 cancellation_reason으로 노출(운영자가 문의를 볼 수는 있음)
판정: Pass
증거: group3-results.json#U15-3
재현 경로: cancelMemberBooking ×3
연관 이슈 ID: —
복원 결과: 폐기
페르소나 코멘트: —
```

---

```
종료: 2026-10-21 16:36 KST (서비스 계층 54건 기록 완료). 서버(3302)·컨테이너(aismall-qa-run02) 종료.
```

## 집계 (Run 2)

| 구분 | 수 |
|---|---|
| 계획 시나리오 | 54 (U01~U15, 페르소나당 3~5) |
| Pass | 38 |
| Fail | 0 |
| 기획불일치 | 1 (U12-1) |
| 디자인불일치 | 0 (F21은 Run 3 범위) |
| Blocked-요구사항 미정 | 1 (U15-2) |
| Blocked-범위 밖/미구현 | 13 (U01-1, U02-2, U03-4, U04-1, U05-4, U06-2, U07-3, U08-1, U09-1, U11-3, U11-4, U13-1, U15-1) |
| Blocked-환경 | 1 (U01-2) |
| 검증 통과율 | 38 ÷ (38+0) = 100% |
| 판정 완료율 | 38 ÷ 54 = 70.4% |
| 필수 M | 이 run 미담당(연관만 표기: M-02·M-03·M-04·M-06·M-07·M-11·M-17) |
| 회귀 기준선 | 없음(첫 run) |

**출시 차단 검토 항목**: U11-3(참석 확인 '못 가요' 예외 미구현 — 6장 확정 규칙의 유일한 당일 취소 경로가 없음). 나머지 Blocked는 N.

## 이슈 목록

| 이슈ID | 심각도/유형 | 영역 | 제목 | 재현 경로 | 영향 시나리오 | 증거 | 상태 |
|---|---|---|---|---|---|---|---|
| R2-I02 | 기획불일치 | F04 | 관리자 확인형 프로그램의 회원 회차 변경이 재승인 없이 즉시 확정됨(D-02 ↔ MEMBER_BOOKINGS) | rescheduleMemberBooking(manual 프로그램) | U12-1 | group3-results.json#U12-1 | 결정 대기(D-TBD) |
| R2-I03 | Blocked-범위(출시차단 검토) | F04 | 참석 확인 응답('못 가요') 예외 취소 경로 없음 | — | U11-3 | — | 범위 결정 대기 |
| R2-E01 | 환경 | — | 포트 3302에 금요일부터 남아 있던 오래된 `next-server`(PID 55065, 이전 빌드)가 요청을 받아 CSS 404·데모 2경로 500 발생. 형제 인스턴스(3301/3303)·공개 배포는 정상 → 제품 이슈 아님. 공개 화면 증거는 3301에서 캡처. 종료 시 두 프로세스 모두 정리 | precheck 참고 | — | evidence/env-*.png | 환경 메모 |
