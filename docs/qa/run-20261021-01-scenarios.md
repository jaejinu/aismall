# run-20261021-01 시나리오 로그

> 시나리오 1건이 끝날 때마다 러너가 즉시 append해요. 판정 기준은 `qa-verification-prompt.md` §3, 사전 점검·범위·상태 머신은 `run-20261021-01-precheck.md`.

```
실행 ID: run-20261021-01
대상 릴리스/범위: precheck §2-2 표 (회차 정원형 예약·조직/지점/직원·회원 연결/신청/대기열·알림 outbox). AI·비회원·결제·푸시·임포트·매출은 범위 밖
커밋: 754db21 + 미커밋 작업 트리(Codex UI 변경, precheck G1)
환경: 로컬 프로덕션 빌드 next start -p 3301 + 임시 Docker PostgreSQL 17(127.0.0.1:60762). 서울 개발 DB(ref ivqvqmdeqgupqezbycqu)는 읽기 전용 확인만
실행 수단: 서비스 계층 직접 호출(API/DB) · 공개 경로 헤드리스 Chrome · curl
기기 구분: API/DB(서비스 계층) 기본, 공개 화면은 데스크톱 Chrome(헤드리스) / 모바일 에뮬레이션(500×900)
기준 시각/시계 방식: 실제 시계(KST) + 상대 시각 데이터(now+2h·now+72h 등). 고정 시계 없음
수행 주체: Claude(자동, 독립 QA 세션)
시작: 2026-10-21T16:39:34+09:00
```

**사전 데이터 구성(시나리오 아님)**: 테넌트 A·B·C는 각각 A1-01·A2-01·A4-02 시나리오 안에서 만들고, B의 회원 연결(U06·U10a·U10b·U11·U12·U13·U14·U23·U24·U25a·U25b)은 A2-01 뒤 fixture 단계에서 연결 코드 수락으로 만들어요. 모든 이메일은 `*.example.test` 합성 주소예요.

## 시나리오

### A1-01 — A1 김서연 — 첫 조직·지점 만들기

```
시나리오 ID: A1-01
태그: 권장
영역: F01
요구사항 근거: docs/AUTH_ONBOARDING.md "직접 확인할 흐름" 3·"구현과 보안 경계"(create_first_organization 원자성·동시 제출 같은 조직), D-16
사용 데이터: 테넌트 A, A1
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): 확인된 계정 A1, 소속 없음
페르소나 실행(When → 기대 → 실제):
  1. When: 로그인 뒤 /workspace에서 조직 이름 "QA A 네일샵"·첫 지점 "본점" 입력
     기대: 조직·최고관리자 소속·첫 지점이 한 번에 생성되고 지점이 보임(AUTH_ONBOARDING)
     실제: tenant aaec1f4d… 생성, 지점 1개(본점)
  2. When: 같은 화면에서 생성 버튼을 한 번 더 제출(재시도)
     기대: 같은 조직을 반환하고 중복 생성 없음
     실제: 같은 조직 ID 반환
QA 관찰(확인 항목 → 실제):
  - my_organizations가 A1에게 A만 반환 → 1개: QA A 네일샵/tenant_admin
  - 감사 이벤트 → organization.created
판정: Pass
증거: docs/qa/evidence/run-20261021-01/A1-01-01.json
재현 경로: createFirstOrganization(A1,"QA A 네일샵","본점") ×2 → listOrganizations(A1)
연관 이슈 ID: -
복원 결과: 테넌트 A는 이후 시나리오가 공유(임시 DB)
페르소나 코멘트: "가게 이름 하나 넣으니 바로 지점까지 생겼네요. 두 번 눌러도 두 개가 안 생겨서 다행이에요."
```

### A2-01 — A2 박준호 — 직원 5명 초대·수락

```
시나리오 ID: A2-01
태그: 권장
영역: F09·F01
요구사항 근거: docs/TEAM_MANAGEMENT.md 사용 방법 1~4·"현재 범위와 결정"(이메일 비교·일회용·7일)
사용 데이터: B, A2, A5, A3, S1, S2, S3
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): B 조직·본점 존재, 직원 계정은 이메일 확인된 상태
페르소나 실행(When → 기대 → 실제):
  1. When: A2가 조직 "QA B 헤어살롱"·지점 "본점" 생성
     기대: 생성
     실제: tenant d332b8b3…
  2. When: 다른 이메일(other@example.test) 계정이 S1 초대 코드 입력
     기대: 거부(TEAM_MANAGEMENT: Auth 확인 이메일로 비교)
     실제: error[42501]: Invitation unavailable
  3. When: A5(오너)·A3(매니저)·S1·S2·S3(직원) 초대 코드 발급 → 각자 로그인 후 코드 입력
     기대: 초대 수락, 배정 지점·역할 반영
     실제: 5명 수락
  4. When: 직원 목록 확인
     기대: 구성원 6명(A2 포함)과 지점·역할
     실제: tenant_admin:-, branch_staff:branch_owner, branch_staff:manager, branch_staff:staff, branch_staff:staff, branch_staff:staff
QA 관찰(확인 항목 → 실제):
  - 이미 소속된 이메일 재초대 → 허용됨(소속 덮어쓰기 가능성)
  - 감사 이벤트 → organization.created, staff.invited, invitation.accepted
  - 초대 코드 원문 저장 여부 → DB에는 token_hash만 있음(스키마 확인, precheck)
판정: Pass
증거: docs/qa/evidence/run-20261021-01/A2-01-01.json
재현 경로: createFirstOrganization(A2) → inviteStaff×5 → acceptStaffInvitation(각 계정) → getTeam
연관 이슈 ID: -
복원 결과: B 조직은 이후 시나리오가 공유
페르소나 코멘트: "코드를 카톡으로 직접 보내야 하는 건 번거롭지만, 다른 사람이 코드를 주워도 이메일이 다르면 못 쓰는 건 안심이에요."
```

### A1-02 — A1 김서연 — 손님 예약을 직접 확정

```
시나리오 ID: A1-02
태그: 권장
영역: F03·F10
요구사항 근거: docs/MANUAL_BOOKINGS.md 사용법 1~3·"변경의 안전성", docs/NOTIFICATION_OUTBOX.md 구현 범위(확정 시 알림 요청 1건, payload에 이름 없음)
사용 데이터: A, A1, 고객 손님 하나, 젤네일 now+72h 정원1
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): A 조직·본점 존재(A1-01)
페르소나 실행(When → 기대 → 실제):
  1. When: 고객 "손님 하나"·프로그램 "젤네일" 등록, 3일 뒤 회차(정원 1) 생성
     기대: 각각 생성됨
     실제: 고객·프로그램·회차 ID 발급
  2. When: 고객·회차 선택 후 확인 체크 → 예약 확정
     기대: 예약 confirmed, 정원 1/1(MANUAL_BOOKINGS 3)
     실제: booking 006ce0c0… 확정, 확정 수 1/1
  3. When: 예약 내역(일정) 확인
     기대: 방금 예약이 고객·프로그램·시작 시각과 함께 보임
     실제: 손님 하나 · 젤네일 · confirmed · 2026-10-24T07:39:34.622Z
QA 관찰(확인 항목 → 실제):
  - outbox 이벤트 수·상태 → 1건 booking.confirmed/pending/v1
  - payload에 고객 이름 복제 여부 → 이름 없음(ID·일정만)
  - 감사 이벤트 → booking.confirmed
판정: Pass · 부분 실행: M-01의 "확정→고객 알림 1회→관리자 목록 반영" 부분을 관리자 수동 예약으로 대체 확인. 비회원 자가 예약은 미구현
증거: docs/qa/evidence/run-20261021-01/A1-02-01.json
재현 경로: createCustomer/createProgram/createSession → confirmBooking → getBookings → app_private.booking_outbox 조회
연관 이슈 ID: -
복원 결과: 예약 유지(임시 DB)
페르소나 코멘트: "손님 이름만 넣고 바로 잡히는 건 편해요. 그런데 전화번호 칸이 없어서 나중에 누가 누군지 헷갈릴 것 같아요."
```

### A1-03 — A1 김서연 — 회원 신청을 승인 대기에서 처리

```
시나리오 ID: A1-03
태그: 권장
영역: F04·F08(대체)
요구사항 근거: D-01(승인 대기 탭·승인함 분리), docs/MEMBER_BOOKINGS.md 사용 순서 4~5
사용 데이터: A, A1, 회원 UA1, 케어 now+72h 정원1
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): 케어 프로그램 회원 신청 열림(관리자 확인형·24h)
페르소나 실행(When → 기대 → 실제):
  1. When: (회원 UA1) 케어 3일 뒤 회차 신청
     기대: 승인 대기(pending), 자리 미점유(D-01·MEMBER_BOOKINGS 4)
     실제: request f6572629… status=pending, 확정 수 0/1
  2. When: A1이 예약 관리 "회원 신청·승인 대기" 탭을 봄
     기대: UA1 신청이 고객·프로그램·시작 시각과 함께 보임(승인함 아님, D-01)
     실제: 회원 UA1 · 케어 · 2026-10-24T07:39:34.654Z · v1
  3. When: 사유 "확인했어요" 입력 후 승인
     기대: 예약 confirmed 생성, 정원 재검사, 회원 화면에 사유 표시
     실제: booking confirmed · 신청 approved · 사유 "확인했어요" · 확정 수 1/1
QA 관찰(확인 항목 → 실제):
  - 감사 이벤트(신청·승인) → request.created(actor f43ff21c), request.approved(actor 7e0f4799)
  - 승인으로 생긴 예약의 outbox → 1건 booking.confirmed
판정: Pass
증거: docs/qa/evidence/run-20261021-01/A1-03-01.json
재현 경로: setMemberPolicy(manual) → inviteCustomer/acceptCustomer → requestMemberBooking → getMemberAdministration → decideMemberRequest(approve)
연관 이슈 ID: -
복원 결과: 예약 유지
페르소나 코멘트: "승인 전엔 자리를 안 잡는다는 걸 화면에서 한 번 더 알려주면 좋겠어요. 승인 사유가 회원한테 그대로 보인다니 말 조심해야겠네요."
```

### A1-04 — A1 김서연 — 푸시로 AI 제안 승인(3탭)

```
시나리오 ID: A1-04
태그: 권장
영역: F08·F10
요구사항 근거: D-06(자동 실행 LOW만·MEDIUM 묶음 승인), D-08(푸시 대상), 6장 AI
사용 데이터: -
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: 데스크톱 Chrome 모바일 에뮬레이션(헤드리스 500×900) — 데모만
전제(Given): AI 제안·승인함·푸시가 실제 구현돼 있어야 함
페르소나 실행(When → 기대 → 실제):
  (실행 없음)
QA 관찰(확인 항목 → 실제):
  - 실제 운영 화면(/workspace)에 AI 제안·승인함 존재 → 없음. PROJECT_STATUS 2장 "AI는 남아 있어요", README "아직 필요한 것: AI 실행"
  - 공개 데모 /mobile/approvals(샘플 데이터) 화면 → 존재(스크린샷). 고객·변경 전후·영향 범위 카드가 보이지만 샘플 데이터이고 실제 승인 실행 없음 → 디자인 참고용으로만 기록
판정: Blocked-범위 밖/미구현(출시차단 N)
증거: docs/qa/evidence/run-20261021-01/A1-04-mobile-approvals.png, docs/qa/evidence/run-20261021-01/A1-04-mobile-approval-detail.png
재현 경로: -
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: "시술 중에 폰으로 승인하는 그 화면이 진짜로 동작하는 날이 와야 쓸모가 있어요. 지금은 그림이네요."
```

### A2-02 — A2 박준호 — 직원 역할 예외 1개 바꾸기

```
시나리오 ID: A2-02
태그: 권장
영역: F09
요구사항 근거: docs/TEAM_MANAGEMENT.md 사용 방법 4·"코드·DB 경계"(감사 기록·버전), 페르소나 A2 QA 관찰(권한 변경 감사로그)
사용 데이터: B, A2, S1
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): S1 직원 소속 활성
페르소나 실행(When → 기대 → 실제):
  1. When: 직원 목록에서 S1의 역할을 직원→매니저로 바꾸고 확인 체크
     기대: 배정 교체, 소속 버전 증가(TEAM_MANAGEMENT "배정·회수에는 소속 버전도 확인")
     실제: S1 역할 manager · version 1→2
  2. When: 이전 화면(옛 버전)으로 다시 직원으로 되돌리기 제출
     기대: 버전 충돌로 거절
     실제: error[40001]: Version conflict
  3. When: 새로고침 후 최신 버전으로 직원으로 복원
     기대: 적용
     실제: 적용
QA 관찰(확인 항목 → 실제):
  - 권한 변경 감사로그 → staff.invited actor=5d308c3c, staff.assigned actor=5d308c3c, staff.assigned actor=5d308c3c
  - 매출 읽기 권한(S1에게 매출 읽기만 허용) → 매출 기능·세부 행동 권한 없음 → 역할 교체로만 가능. 범위 밖
판정: Pass · 부분 실행: 페르소나의 "매출 읽기 예외"는 미구현이라 역할 변경으로 대체
증거: docs/qa/evidence/run-20261021-01/A2-02-01.json
재현 경로: getTeam → assignStaff(manager, version) → assignStaff(staff, 옛 version) → assignStaff(staff, 새 version)
연관 이슈 ID: -
복원 결과: S1 직원으로 복원 완료
페르소나 코멘트: "역할 세 개 중에 고르는 건 쉬운데, '매출만 보게' 같은 세밀한 건 못 해요. 프리셋 다음 단계가 필요해요."
```

### A2-03 — A2 박준호 — 직원 S2 세션으로 서버 차단 확인

```
시나리오 ID: A2-03
태그: 권장
영역: F09
요구사항 근거: docs/MANUAL_BOOKINGS.md 역할표(직원: 조회만), docs/NOTIFICATION_OUTBOX.md 0013(일반 직원 차단), MEMBER_BOOKINGS 대기열(직원 거부), MULTITENANT §5 "메뉴 숨김만으로 보호 불가"
사용 데이터: B, S2, 커트 now+72h
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): S2 직원 배정 활성
페르소나 실행(When → 기대 → 실제):
  1. When: (S2 직원) 예약 관리 화면 열기
     기대: 배정 지점 조회 가능(MANUAL_BOOKINGS 역할표)
     실제: 조회 성공, canManage=false, 고객 11명
  2. When: (S2) 예약 확정 요청을 서버에 직접 전송
     기대: 서버 차단(직원은 등록·확정·변경·취소 불가)
     실제: error[42501]: Access denied
QA 관찰(확인 항목 → 실제):
  - S2 회원 신청 설정 변경 API → error[42501]: Access denied
  - S2 알림 현황 조회 API → error[42501]: Access denied
  - S2 대기 목록 API → error[42501]: Access denied
  - 매출 메뉴 숨김 + 매출 API → 매출 기능 미구현 → 검증 대상 없음(Blocked-범위 밖, M-11)
판정: Pass · 부분 실행: M-11의 "API 서버 차단" 부분. 매출 메뉴는 미구현
증거: docs/qa/evidence/run-20261021-01/A2-03-01.json
재현 경로: getBookings(S2) → confirmBooking(S2) → setMemberPolicy(S2) → getNotificationMonitor(S2) → getStaffWaitlist(S2)
연관 이슈 ID: -
복원 결과: 변경 없음
페르소나 코멘트: "직원이 예약을 못 잡는 건 우리 가게엔 불편해요. 전화 받는 건 직원인데요. 옵션으로 열어주면 좋겠어요."
```

### A2-04 — A2 박준호 — 퇴사 직원 S3 권한 회수

```
시나리오 ID: A2-04
태그: 권장
영역: F09
요구사항 근거: docs/TEAM_MANAGEMENT.md "권한 회수는 해당 조직 소속과 모든 지점 배정을 비활성화… 다음 업무 요청부터 차단", MULTITENANT §9 격리 테스트
사용 데이터: B, A2, S3
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): S3 직원 배정 활성, 회수 전 조회 가능
페르소나 실행(When → 기대 → 실제):
  1. When: A2가 S3(퇴사)의 조직 접근 권한 회수
     기대: 소속·배정 비활성, 다음 요청부터 차단(TEAM_MANAGEMENT)
     실제: 회수 처리
  2. When: (S3, 로그인 유지 중) 예약 화면 새로고침
     기대: 차단
     실제: AccessDenied: 접근할 수 없는 조직 또는 지점이에요.
QA 관찰(확인 항목 → 실제):
  - 회수 전 S3 조회 → 가능
  - 회수 후 my_organizations → 0개
  - 회수 감사로그 → staff.revoked actor=5d308c3c
  - 같은 버전으로 재회수 → error[42501]: Staff unavailable
판정: Pass · 부분 실행: X-07의 API 부분. Supabase 로그인 자체 비활성화는 미구현·미검증(Blocked-환경)
증거: docs/qa/evidence/run-20261021-01/A2-04-01.json
재현 경로: getBookings(S3) → revokeStaff(A2,S3) → getBookings(S3) → listOrganizations(S3)
연관 이슈 ID: -
복원 결과: S3 회수 상태 유지(이후 X-07 참조)
페르소나 코멘트: "퇴사하면 바로 막히는 건 좋아요. 다만 로그인 자체는 되니까 '이 계정은 소속이 없어요' 안내가 꼭 있어야겠어요."
```

### A2-05 — A2 박준호 — 직원·매니저·지점 오너의 권한 상승 시도

```
시나리오 ID: A2-05
태그: 권장
영역: F09·F17
요구사항 근거: docs/TEAM_MANAGEMENT.md "조직 최고관리자 생성·승격… 일반 직원이 자신이나 다른 사람의 권한을 바꿀 수도 없어요", D-09
사용 데이터: B, S2, A3, A5
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): 각 세션 활성
페르소나 실행(When → 기대 → 실제):
  1. When: (S2 직원) 친구를 오너로 초대 요청 전송
     기대: 거부(최고관리자만 초대)
     실제: error[42501]: Access denied
  2. When: (S2) 자기 역할을 오너로 바꾸는 요청 전송
     기대: 거부
     실제: error[42501]: Access denied
  3. When: (A3 매니저·A5 지점 오너) 직원 초대 요청 전송
     기대: 거부(TEAM_MANAGEMENT: 최고관리자만. 지점 오너도 조직 직원 관리는 불가)
     실제: A3: error[42501]: Access denied / A5: error[42501]: Access denied
QA 관찰(확인 항목 → 실제):
  - S2 팀 목록 조회 → error[42501]: Access denied
판정: Pass
증거: docs/qa/evidence/run-20261021-01/A2-05-01.json
재현 경로: inviteStaff(S2/A3/A5) · assignStaff(S2 self) · getTeam(S2)
연관 이슈 ID: -
복원 결과: 변경 없음
페르소나 코멘트: "직원이 직원을 못 부르는 건 맞는데, 공동대표(A5)도 못 부르는 건 우리처럼 둘이 하는 가게엔 걸림돌이에요."
```

### A3-01 — A3 이지은 — 전화로 들어온 변경 요청 처리

```
시나리오 ID: A3-01
태그: 권장
영역: F04·F07(대체)
요구사항 근거: docs/MANUAL_BOOKINGS.md 사용법 5·"예약 변경·출석 확장 검증"(이동 감사 전후·버전·사유), NOTIFICATION_OUTBOX(변경 이벤트 저장)
사용 데이터: B, A3, U12 권나래, 커트 now+72h→now+96h
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): U12 확정 예약 1건
페르소나 실행(When → 기대 → 실제):
  1. When: (A3) 권나래 고객의 커트 예약을 먼저 잡아 둠(now+72h)
     기대: 확정
     실제: 확정 v1
  2. When: 전화 요청: "권나래"로 검색해 예약을 찾음
     기대: 예약 1건 표시, 변경 가능(movable)
     실제: 1건, cancellable=true
  3. When: 예약 변경 펼침 → 같은 프로그램 다른 회차(now+96h) 선택·사유 입력 → 변경
     기대: 회차 이동, 원래 자리 반환, 버전 증가(MANUAL_BOOKINGS 5)
     실제: session 이동됨 · v2 · s1 확정 0 · s2 확정 1
QA 관찰(확인 항목 → 실제):
  - 중복 예약 미발생(U12 확정 수) → 1건
  - outbox 이벤트 → booking.confirmed/v1, booking.rescheduled/v2
  - 이동 감사(전후·사유) → {"id":"208a86f4-4a4a-4512-908d-09fcd07435db","reason":"고객 전화 요청: 다음날로","version":2,"to_session_id":"9377a733-54b6-4a39-a123-0fdc9151e9fc","from_session_id":"98e
  - 담당자 배정·충돌 → 담당자 개념 없음 → 범위 밖
판정: Pass
증거: docs/qa/evidence/run-20261021-01/A3-01-01.json
재현 경로: confirmBooking → getBookings(query) → rescheduleBooking(v1, 사유) → 출력
연관 이슈 ID: -
복원 결과: U12 예약은 X-01에서 재사용하지 않고 새로 만듦
페르소나 코멘트: "검색해서 바로 옮기는 건 빨라요. 사유를 꼭 적어야 하는 게 처음엔 귀찮은데 나중에 분쟁 때 도움이 될 것 같아요."
```

### A3-02 — A3 이지은 — 검색·필터로 예약 찾기

```
시나리오 ID: A3-02
태그: 권장
영역: F15(대체)·F18
요구사항 근거: docs/MANUAL_BOOKINGS.md 사용법 4(이름·상태·출석·한국 날짜 검색, 50건), "등록 재시도·선택 검색"(이름/짧은 ID)
사용 데이터: B, A3
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): B에 예약 여러 건
페르소나 실행(When → 기대 → 실제):
  1. When: 검색창에 "권나래" 입력
     기대: 결과 3초 이내 표시(페르소나 성공 기준), 이름 부분 일치
     실제: 1건, 17ms
  2. When: 상태=확정, 날짜 범위(한국 날짜 +2일~+5일) 필터
     기대: 범위 안 확정 예약만
     실제: 1건, 19ms, 상태 집합 confirmed
  3. When: 잘못된 날짜 "2026-13-45" 입력
     기대: 이해 가능한 안내, 500 없음
     실제: Error: 검색 날짜를 확인해 주세요.
  4. When: 등록 폼에서 고객 선택 검색 "신하"
     기대: 동명이인 2명이 구분돼 표시(짧은 ID)
     실제: 2명: 신하은 · 6082b900 | 신하은 · af6c7043 (6ms)
QA 관찰(확인 항목 → 실제):
  - API 응답 시간(서비스 계층, 네트워크·렌더 제외) → 이름 17ms · 필터 19ms · 선택 검색 6ms (F18 p95 ≤500ms 대비)
  - 초성 검색·전화번호 뒷자리 → 미지원(전화번호 없음, 초성 없음) → 범위 밖
판정: Pass
증거: docs/qa/evidence/run-20261021-01/A3-02-01.json
재현 경로: getBookings(query/status/from/to) · searchBookingChoices(customer,"신하")
연관 이슈 ID: -
복원 결과: 변경 없음
페르소나 코멘트: "이름 일부만 쳐도 나오는 건 좋아요. 그런데 초성이나 전화번호 뒷자리로 못 찾으면 전화 받을 때 느려요."
```

### A3-03 — A3 이지은 — 권한 밖 기능 접근 시 안내

```
시나리오 ID: A3-03
태그: 권장
영역: F09
요구사항 근거: docs/TEAM_MANAGEMENT.md(최고관리자 전용), docs/AUTH_ONBOARDING.md "소속 없는 조직 URL은 404"
사용 데이터: B, A3, A
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): A3 매니저
페르소나 실행(When → 기대 → 실제):
  1. When: (A3) 직원 관리 URL(/workspace/[B]/team)에 해당하는 조회 요청
     기대: 명확한 거부 안내(최고관리자 전용)
     실제: error[42501]: Access denied
  2. When: (A3) 다른 조직 A의 지점 조회
     기대: 거부
     실제: AccessDenied: 접근할 수 없는 조직 또는 지점이에요.
QA 관찰(확인 항목 → 실제):
  - 거부 메시지가 사용자에게 이해 가능한지 → 팀: "error[42501]: Access denied" · 타 조직: "AccessDenied: 접근할 수 없는 조직 또는 지점이에요.". 팀 조회 거부는 DB 권한 오류 원문(42501)이 그대로 올라와 화면 문구로 쓰기엔 부적합할 수 있음(브라우저 미확인)
판정: Pass · 부분 실행: 브라우저 안내 문구는 로그인 불가로 미확인(Blocked-환경)
증거: docs/qa/evidence/run-20261021-01/A3-03-01.json
재현 경로: getTeam(A3,B) · listBranches(A3,A)
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: "못 들어가는 건 이해하는데 '권한이 없어요'라고 사람 말로 알려줬으면 해요."
```

### A3-04 — A3 이지은 — 고객 메모 갱신

```
시나리오 ID: A3-04
태그: 권장
영역: F05·F22
요구사항 근거: 페르소나 A3 목표(고객 메모), MULTITENANT §4(직원 메모 접근 불가)
사용 데이터: -
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): 고객 메모 기능
페르소나 실행(When → 기대 → 실제):
  (실행 없음)
QA 관찰(확인 항목 → 실제):
  - 고객 테이블 컬럼 → `app.customers`는 id·tenant_id·branch_id·name·created_at뿐(precheck DB 스키마). 메모·연락처 없음
판정: Blocked-범위 밖/미구현(출시차단 N)
증거: (없음)
재현 경로: -
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: "알러지 같은 건 꼭 적어둬야 하는데 메모 칸이 없네요."
```

### A4-01 — A4 최민수 — 회원가입

```
시나리오 ID: A4-01
태그: 권장
영역: F01
요구사항 근거: docs/AUTH_ONBOARDING.md(회원가입·메일 발송 UI 없음), docs/SCREEN_COMPLETENESS_REVIEW.md P0 로그인·계정 복구
사용 데이터: C
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: 데스크톱 Chrome 모바일 에뮬레이션(헤드리스 500×900)
전제(Given): 가입 화면
페르소나 실행(When → 기대 → 실제):
  (실행 없음)
QA 관찰(확인 항목 → 실제):
  - /login 화면 → 이메일·비밀번호 로그인만(스크린샷 G4-login-mobile.png). 가입·비밀번호 찾기 링크 없음
판정: Blocked-범위 밖/미구현(출시차단 Y)
증거: docs/qa/evidence/run-20261021-01/G4-login-mobile.png
재현 경로: -
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: "가입 버튼이 없으면 비교 대상에서 바로 빠져요."
```

### A4-02 — A4 최민수 — 새 사업장 만들고 격리 확인

```
시나리오 ID: A4-02
태그: 권장
영역: F01·F20
요구사항 근거: docs/AUTH_ONBOARDING.md, MULTITENANT §9(테넌트 생성·격리)
사용 데이터: C, A4
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): A4 계정, 소속 없음
페르소나 실행(When → 기대 → 실제):
  1. When: 로그인 후 조직 "QA C 신규"·지점 "1호점" 생성
     기대: 테넌트 C 생성
     실제: 생성 1ms
  2. When: 내 조직 목록 확인
     기대: C만 보임
     실제: QA C 신규
  3. When: C의 예약 관리 첫 진입
     기대: 빈 상태(고객·프로그램·회차·예약 0)
     실제: 고객 0 · 프로그램 0 · 회차 0 · 예약 0
QA 관찰(확인 항목 → 실제):
  - A4로 A·B 지점 조회 → A: AccessDenied: 접근할 수 없는 조직 또는 지점이에요. / B: AccessDenied: 접근할 수 없는 조직 또는 지점이에요.
  - 온보딩 15분 기준 → 가입 화면이 없어 측정 불가. 조직 생성 API 자체는 1초 미만
판정: Pass · 부분 실행: M-18의 "테넌트 생성" 부분
증거: docs/qa/evidence/run-20261021-01/A4-02-01.json
재현 경로: createFirstOrganization(A4) → listOrganizations → getBookings(A4, A/B/C)
연관 이슈 ID: -
복원 결과: C 유지(M-18에서 사용)
페르소나 코멘트: "가게 만드는 건 10초였어요. 문제는 그 다음에 뭘 해야 하는지 화면이 알려줘야 한다는 거죠."
```

### A4-03 — A4 최민수 — 엑셀 고객 200명 임포트

```
시나리오 ID: A4-03
태그: 권장
영역: F16
요구사항 근거: README "아직 필요한 것", SAAS_READINESS(데이터 이전)
사용 데이터: C
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: -
전제(Given): 임포트 기능
페르소나 실행(When → 기대 → 실제):
  (실행 없음)
QA 관찰(확인 항목 → 실제):
  - 임포트 경로·API → 없음. 고객은 이름만 1명씩 등록(createCustomer)
판정: Blocked-범위 밖/미구현(출시차단 N)
증거: (없음)
재현 경로: -
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: "200명을 하나씩 치라면 안 옮겨요."
```

### A4-04 — A4 최민수 — 빈 상태 화면

```
시나리오 ID: A4-04
태그: 권장
영역: F21
요구사항 근거: docs/SCREEN_COMPLETENESS_REVIEW.md 회귀 확인 목록(빈 수업 등), docs/WORKSPACE_DESIGN.md
사용 데이터: C, A4
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: API/DB(서비스 계층) + 브라우저 미확인
전제(Given): 데이터 없는 새 조직
페르소나 실행(When → 기대 → 실제):
  1. When: 승인 대기·알림 현황·대기 목록·직원 관리 첫 진입
     기대: 각각 빈 상태 데이터(오류 없음)
     실제: 승인 대기 0/연결 0 · 알림 0건(counts {"dead":0,"expired":0,"pending":0,"delivered":0,"processing":0}) · 대기 0 · 구성원 1/초대 0
QA 관찰(확인 항목 → 실제):
  - 빈 상태 화면 렌더(브라우저) → 로그인 불가로 미확인. 작업 트리에 `src/app/workspace/{loading,error,not-found}.tsx`가 미커밋 상태로 추가돼 있음(정적 확인만)
판정: Blocked-환경(출시차단 N) · 부분 실행: API 빈 상태 응답은 정상(오류 없음)
증거: docs/qa/evidence/run-20261021-01/A4-04-01.json
재현 경로: getMemberAdministration/getNotificationMonitor/getStaffWaitlist/getTeam(C)
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: "비어 있을 때 '다음에 뭘 하세요'가 없으면 막막해요."
```

### A5-01 — A5 정하늘 — 승인 없이 실행되는 경로가 있는지

```
시나리오 ID: A5-01
태그: 권장
영역: F08(대체)·F04
요구사항 근거: D-01, docs/MEMBER_BOOKINGS.md "관리자 확인형 신청은 자리를 확보하지 않아요"·"클라이언트가 본 확정 방식을 서버에 전달하고 현재 설정과 비교"
사용 데이터: B, U06, 펌 now+72h
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): 펌=관리자 확인형
페르소나 실행(When → 기대 → 실제):
  1. When: (U06) 관리자 확인형 "펌" 회차를 화면이 말한 "자동 확정"으로 제출(클라이언트가 본 정책이 현재와 다름)
     기대: 거절, 새로고침 요구(MEMBER_BOOKINGS 자동 확정 "기대 정책 검사")
     실제: error[40001]: Policy changed
  2. When: (U06) 관리자 확인형으로 정상 신청
     기대: pending, 예약 0건, 정원 미점유
     실제: request 92fd0a47… 예약 행 0 · 확정 0
QA 관찰(확인 항목 → 실제):
  - AI 제안·자동 실행 경로 → 미구현. 이 시나리오는 "사람 승인 없이 예약이 생기는 경로 0건"을 회원 신청으로 대체한 것
판정: Pass · 부분 실행: M-13 대체(AI 승인 우회 자체는 범위 밖)
증거: docs/qa/evidence/run-20261021-01/A5-01-01.json
재현 경로: requestMemberBooking(mode=automatic on manual program) → requestMemberBooking(manual)
연관 이슈 ID: -
복원 결과: 신청은 A5-02에서 사용
페르소나 코멘트: "화면이 알고 있던 정책과 서버 정책이 다르면 멈추는 게 맞아요. 그게 AI 쪽에도 똑같이 적용돼야 해요."
```

### A5-02 — A5 정하늘 — 승인 이중 클릭·2인 동시 승인

```
시나리오 ID: A5-02
태그: 권장
영역: F08(대체)·F04
요구사항 근거: docs/MEMBER_BOOKINGS.md "신청 행 잠금과 버전으로 중복 제출·마지막 자리 승인 경합·승인과 철회 경합 처리", AI-02 검증 기준(1회 실행·감사로그 1건)
사용 데이터: B, A3, A5, U06 펌 신청
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): pending 신청 v1
페르소나 실행(When → 기대 → 실제):
  1. When: A3가 승인 버튼을 두 번 누르고 동시에 A5도 승인(동일 버전 1, 3요청 동시)
     기대: 1회만 실행, 나머지는 충돌/이미 처리 안내
     실제: 성공 1건 / 거절 2건: error[40001]: Version conflict | error[40001]: Version conflict (11ms)
QA 관찰(확인 항목 → 실제):
  - 예약 행 수/확정 수 → 1/1
  - 승인 감사로그 건수 → 1건 request.approved actor=5557dd04
  - 알림 outbox → 1건
판정: Pass · 부분 실행: M-14·AI-02 대체(AI 승인 버튼 자체는 미구현)
증거: docs/qa/evidence/run-20261021-01/A5-02-01.json
재현 경로: Promise.allSettled([decide(A3,v1),decide(A5,v1),decide(A3,v1)])
연관 이슈 ID: -
복원 결과: 예약 유지
페르소나 코멘트: "둘이 동시에 눌러도 하나만 되는 거, 이게 제일 중요해요. AI 승인함에도 똑같이 들어가야 해요."
```

### A5-03 — A5 정하늘 — 승인자 권한 회수 직후 승인 시도

```
시나리오 ID: A5-03
태그: 권장
영역: F08(대체)·F09
요구사항 근거: docs/TEAM_MANAGEMENT.md(회수는 다음 요청부터 차단), AI-03 검증 기준(실행 보류·사유 기록)
사용 데이터: B, M2(임시 매니저), U14 펌 신청
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): M2 승인 화면 열림 → 회수
페르소나 실행(When → 기대 → 실제):
  1. When: (M2 매니저) 승인 대기 화면을 열어 둠
     기대: U14 신청 보임
     실제: 1건 보임
  2. When: A2가 M2 권한 회수(승인 직전)
     기대: 회수
     실제: 회수
  3. When: (M2, 열린 화면에서) 승인 클릭
     기대: 실행 보류/거부, 예약 생성 없음(AI-03 기준·TEAM_MANAGEMENT 다음 요청부터 차단)
     실제: AccessDenied: 접근할 수 없는 조직 또는 지점이에요.
QA 관찰(확인 항목 → 실제):
  - 신청 상태·예약 수 → pending · 예약 0
  - "사유 기록"(AI-03) → 거부 사유는 오류로만 반환, 별도 보류 기록 없음(해당 기능 없음)
판정: Pass · 부분 실행: AI-03 대체
증거: docs/qa/evidence/run-20261021-01/A5-03-01.json
재현 경로: invite/accept M2 → request(U14) → revokeStaff(M2) → decide(M2)
연관 이슈 ID: -
복원 결과: M2 회수 상태 유지, U14 신청 pending 유지
페르소나 코멘트: "권한 뺏긴 직후 열린 화면이 그대로 통과되면 큰일인데, 막히네요. 좋아요."
```

### A5-04 — A5 정하늘 — 자동 실행의 정책·주체·근거 기록

```
시나리오 ID: A5-04
태그: 권장
영역: F08(대체)·F10
요구사항 근거: docs/MEMBER_BOOKINGS.md 프로그램별 자동 확정 "회원의 실제 사용자 ID를 감사 행위자로 남기며 mode=automatic을 기록", 페르소나 A5 성공 기준(정책·실행 주체·근거 감사로그)
사용 데이터: B, U06, 커트 now+72h 정원2
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): 커트=자동 확정
페르소나 실행(When → 기대 → 실제):
  1. When: (U06) 자동 확정 "커트" 회차 신청, 24h 마감 확인 체크
     기대: 즉시 confirmed(MEMBER_BOOKINGS 자동 확정)
     실제: confirmed v1
QA 관찰(확인 항목 → 실제):
  - 감사 행위자·mode → [{"action":"request.created","actor":"회원 본인","mode":"automatic"},{"action":"booking.confirmed","actor":"회원 본인","mode":"automatic"},{"action":"request.approved","actor":"회원 본인","mode":"automatic"}]
  - outbox → 1건 booking.confirmed
판정: Pass · 부분 실행: AI 자동 실행(LOW) 감사 자체는 범위 밖. 자동 확정 예약으로 대체
증거: docs/qa/evidence/run-20261021-01/A5-04-01.json
재현 경로: requestMemberBooking(automatic) → audit_events / booking_outbox
연관 이슈 ID: -
복원 결과: 예약 유지
페르소나 코멘트: "자동으로 됐을 때 '누가·어떤 정책으로'가 남는 건 확인했어요. AI가 들어오면 '어떤 근거 문서로'까지 남아야 해요."
```

### A5-05 — A5-05

```
시나리오 ID: A5-05
태그: 권장
영역: -
요구사항 근거: -
사용 데이터: -
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): -
페르소나 실행(When → 기대 → 실제):
  (실행 없음)
QA 관찰(확인 항목 → 실제):
  - 러너 오류 → TypeError: Cannot read properties of undefined (reading 'id')
판정: 미실행 → **정정: 러너 오류(점유 한도). 아래 '정정 및 재실행'에서 Pass**
증거: (없음)
재현 경로: -
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: -
```

### A5-06 — A5 정하늘 — 대기 자동 확정 선택 규칙과 안내 반복 상한

```
시나리오 ID: A5-06
태그: 권장
영역: F04·F10·F11(대체)
요구사항 근거: D-04, D-18(동의한 회원 중 선착순, 비동의 앞 순번 건너뜀, 1시간 취소 예외), D-19(같은 대기 건 1시간 1회, 자리 남을 때만)
사용 데이터: B, 염색(waitlist_auto_confirm 켬) now+72h 정원1, U06(비동의)·U14(동의)
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): 만석 회차
페르소나 실행(When → 기대 → 실제):
  1. When: 염색 회차(정원1) 만석. U06(동의 안 함) 1번, U14(자리 나면 자동 확정 동의) 2번 대기
     기대: 순번 1·2, 예약 0(D-04)
     실제: U06 pos 1 · U14 pos 2 · 예약 1/1
  2. When: A2가 워크인 예약 취소(자리 1 남)
     기대: D-18: 프로그램 대기 자동 확정 켬 + 동의한 회원 중 선착순 → 1번 U06은 건너뛰고 2번 U14 자동 확정, 안내는 U06에게
     실제: U06 waiting(pos 1) · U14 confirmed(booking 있음) · 확정 1/1
  3. When: 자리 안내 outbox 확인
     기대: 자리가 U14 자동 확정으로 다시 찼으므로 안내 0건 또는 U06 1건(D-19: 자리가 남아 있을 때만)
     실제: 0건: (없음)
  4. When: (U14) 자동 확정 직후 1시간 안에 취소(수업은 72h 뒤라 24h 마감 밖이긴 함)
     기대: 취소 가능(D-04·D-18 1시간 예외)
     실제: 취소됨
  5. When: U14 취소로 자리 다시 남 → U06 안내 적재 확인
     기대: U06에게 안내 1건(같은 대기 건 1시간 1회)
     실제: 누적 1건 (U06 1)
  6. When: A2가 다시 워크인 확정→취소(1시간 안에 자리 2번째 남)
     기대: U06 추가 안내 없음(D-19 1시간 1회) — 무한 발송 방지
     실제: 누적 1건 (U06 1)
QA 관찰(확인 항목 → 실제):
  - 안내 payload에 이름 포함 → 없음
  - 감사 이벤트(waitlist.*) → waitlist.joined, waitlist.joined, waitlist.auto_confirmed, waitlist.seat_opened, waitlist.seat_opened
판정: Pass · 부분 실행: AI-07·X-02(순환 자동화 상한) 대체. 자동화 규칙 자체는 미구현
증거: docs/qa/evidence/run-20261021-01/A5-06-01.json
재현 경로: confirm(walk) → joinWaitlist(U06,false) → joinWaitlist(U14,true) → cancelBooking → cancelMemberBooking(U14) → confirm/cancel(walk)
연관 이슈 ID: -
복원 결과: 대기·예약 상태 유지
페르소나 코멘트: "앞 순번이 동의를 안 했다고 자리를 묶지 않는 건 합리적이에요. 안내가 1시간에 한 번이라 메일 폭탄은 없겠네요."
```

### M-01 — U01 한지우 — 비회원 신규 예약→확정→알림 1회→관리자 반영

```
시나리오 ID: M-01
태그: 필수
영역: F03·F10
요구사항 근거: 6장 "고객은 가입 없이 공개 문의 페이지로 문의하는 비회원", README(공개 /ask는 샘플 데모)
사용 데이터: -
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: -
전제(Given): 비회원 자가 예약 흐름
페르소나 실행(When → 기대 → 실제):
  (실행 없음)
QA 관찰(확인 항목 → 실제):
  - 비회원 예약 생성 API·화면 → 없음. /ask는 정적 데모(상태 저장 없음). 예약은 관리자 수동 확정 또는 연결된 회원 신청만
  - 가장 가까운 구현 흐름 → A1-02(관리자 확정 → outbox 1건 → 목록 반영) Pass
판정: Blocked-범위 밖/미구현(출시차단 Y) · 부분 실행: A1-02로 확정→알림 1회→목록 반영은 확인
증거: (없음)
재현 경로: -
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: "인스타에서 링크 타고 들어왔는데 가입부터 하라면 안 해요."
```

### M-02 — U06 서예린 — 로그인 고객 재예약, 담당자 유지

```
시나리오 ID: M-02
태그: 필수
영역: F03·F07
요구사항 근거: docs/MEMBER_BOOKINGS.md 자동 확정, 6장(회원은 직접 신청)
사용 데이터: B, U06, 커트 ×2
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): U06 회원 연결 활성, 커트=자동 확정
페르소나 실행(When → 기대 → 실제):
  1. When: (U06) 수업 목록에서 커트 회차 선택 → 신청 시트 → 확인
     기대: 즉시 확정, 내 예약에 표시
     실제: confirmed (1ms)
  2. When: 2주 뒤 같은 프로그램 회차에 다시 신청(재예약)
     기대: 확정, 지난 예약 정보 재사용은 없음
     실제: 확정 예약 4건
QA 관찰(확인 항목 → 실제):
  - 담당자(강사) 유지 → 담당자 데이터 없음(회차에 강사 컬럼 없음) → 검증 불가
  - "지난 예약 그대로" 재예약 단축 경로 → 없음. 매번 회차 선택
판정: Blocked-범위 밖/미구현(출시차단 Y) · 부분 실행: 회원 재예약 부분 Pass
증거: docs/qa/evidence/run-20261021-01/M-02-01.json
재현 경로: requestMemberBooking(automatic)×2 → getMemberBookings
연관 이슈 ID: -
복원 결과: 예약 유지
페르소나 코멘트: "예약은 1분 안에 됐어요. 근데 '지난번처럼' 버튼이 없고, 누가 해주는지도 못 골라요."
```

### M-03 — U11 홍지훈·U14 전소율 — 취소→슬롯 즉시 해제→관리자 알림

```
시나리오 ID: M-03
태그: 필수
영역: F04·F10
요구사항 근거: 6장 예약(24시간 마감), docs/MEMBER_BOOKINGS.md 회원 직접 취소, MANUAL_BOOKINGS(취소 시 정원 즉시 복구·부활 없음), NOTIFICATION_OUTBOX(취소 이벤트)
사용 데이터: B, U11 커트 now+2h, U14 커트 now+72h
기준 시각: 실제 시계; now+2h(마감 안)·now+72h(마감 밖) 상대 데이터 · 실행 2026-10-21T16:39:34+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): 각 확정 예약 1건(관리자 확정)
페르소나 실행(When → 기대 → 실제):
  1. When: (U11) 2시간 뒤 수업 예약을 내 예약에서 취소 시도
     기대: 거절(6장: 변경·취소 마감 24시간 전). 화면 cancellable=false로 사전 고지
     실제: cancellable=false · error[22023]: Cancellation closed
  2. When: (U14) 3일 뒤 수업 예약 취소
     기대: 즉시 슬롯 해제(확정 0/1)
     실제: 확정 0/1, 1ms
  3. When: (U14) 같은 회차에 바로 재예약
     기대: 새 예약 확정, 취소 예약은 cancelled 유지(재활성화 없음)
     실제: 확정 · 이 회차 예약 confirmed/cancelled
QA 관찰(확인 항목 → 실제):
  - 관리자 화면(A3)에서 U14 취소·재예약 표시 → confirmed/cancelled/cancelled
  - 취소 알림 outbox(고객 대상) → booking.confirmed/v1, booking.cancelled/v2
  - 관리자 알림(인앱·푸시) → 미구현 → 범위 밖
  - 패널티(노쇼·취소 플래그) → D-05: v1 없음(기록만)
판정: Blocked-범위 밖/미구현(출시차단 Y) · 부분 실행: 취소 마감·즉시 해제·재예약·부활 없음·고객 outbox 부분 Pass; 관리자 알림만 미구현
증거: docs/qa/evidence/run-20261021-01/M-03-01.json
재현 경로: confirm(near) → cancelMember(U11) / confirm(far) → cancelMember(U14) → requestMember(U14 same)
연관 이슈 ID: -
복원 결과: 예약 상태 유지
페르소나 코멘트: U11: "2시간 전이라 안 되는 건 알겠는데 '언제까지면 되는지'를 미리 봤으면 해요." U14: "취소하자마자 다시 잡혀서 좋았어요."
```

### M-04 — U13 류태양 — 더블클릭·재전송 시 예약 1건

```
시나리오 ID: M-04
태그: 필수
영역: F04
요구사항 근거: docs/MEMBER_BOOKINGS.md "같은 요청 키는 같은 결과… 중복 예약… 거절", MANUAL_BOOKINGS(요청 UUID 멱등), NOTIFICATION_OUTBOX(유일 키 = 예약 ID·버전)
사용 데이터: B, U13, 커트 now+72h 정원3
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): U13 연결 활성
페르소나 실행(When → 기대 → 실제):
  1. When: (U13) 신청 버튼 더블클릭 + 느린 네트워크로 동시 3요청(같은 요청 키)
     기대: 예약 1건, 같은 요청 ID
     실제: 성공 3 / 거절  · 고유 ID 1
  2. When: 응답 유실 후 같은 키로 재전송(새로고침·뒤로가기 후 재제출)
     기대: 같은 ID 반환
     실제: 같은 ID
  3. When: 새 요청 키로 같은 회차 재신청
     기대: 중복 예약 거절(같은 고객 같은 회차 활성 1건)
     실제: error[22023]: Cannot request
QA 관찰(확인 항목 → 실제):
  - 예약 수 → 1
  - 알림 수(outbox) → 1
판정: Pass
증거: docs/qa/evidence/run-20261021-01/M-04-01.json
재현 경로: Promise.allSettled(request×3 same key) → request(same key) → request(new key) → count
연관 이슈 ID: -
복원 결과: 예약 유지
페르소나 코멘트: "세 번 눌렀는데 하나만 잡힌 거 맞죠? 확인 화면에서 '이미 신청됨'이라고 보여주면 더 안심이겠어요."
```

### M-05 — U25 동시 접속 2인 — 마지막 슬롯

```
시나리오 ID: M-05
태그: 필수
영역: F18·F04
요구사항 근거: docs/MANUAL_BOOKINGS.md "회차 잠금 뒤 확정 건수를 세어 정원 확인", MEMBER_BOOKINGS(마지막 자리 승인 경합), 페르소나 U25 QA 관찰(성공 응답/예약/슬롯/알림 모두 1)
사용 데이터: B, U25a, U25b, 커트 now+72h 정원1
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:34+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): 빈 회차 정원1
페르소나 실행(When → 기대 → 실제):
  1. When: U25a·U25b가 마지막 1자리에 동시에 신청(요청 시각 기록)
     기대: 1명만 성공, 다른 1명은 명확한 실패 안내
     실제: U25a 07:39:34.984→07:39:34.992 성공 | U25b 07:39:34.984→07:39:34.992 error[P0002]: Session full
QA 관찰(확인 항목 → 실제):
  - 성공 응답 수 / 예약 행 수 / 확정 슬롯 수 / 알림 수 → 1 / 1 / 1 / 1
  - 실패 쪽 오류 → error[P0002]: Session full
판정: Pass
증거: docs/qa/evidence/run-20261021-01/M-05-01.json
재현 경로: Promise.all([request(U25a),request(U25b)]) → count/outbox/getBookings
연관 이슈 ID: -
복원 결과: 예약 유지(X-05가 공유)
페르소나 코멘트: "진 쪽 메시지가 '자리가 없어요'면 납득되는데, DB 오류 코드 같은 걸 보여주면 당황할 거예요."
```

### M-06 — U04 임도현 — 전화번호 형식 혼합 동일 고객 매칭

```
시나리오 ID: M-06
태그: 필수
영역: F05
요구사항 근거: MULTITENANT §3 "전화번호나 이름을 전역 고객 키로 사용하지 않고… 자동 병합하지 않음"
사용 데이터: -
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: -
전제(Given): 고객 전화번호 필드
페르소나 실행(When → 기대 → 실제):
  (실행 없음)
QA 관찰(확인 항목 → 실제):
  - app.customers 컬럼 → name만. 전화번호·정규화·매칭 로직 없음
판정: Blocked-범위 밖/미구현(출시차단 Y)
증거: (없음)
재현 경로: -
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: "번호를 어떻게 쳐도 되는 게 아니라, 애초에 번호 칸이 없어요."
```

### M-07 — U10 신하은 — 동명이인 예약 분리

```
시나리오 ID: M-07
태그: 필수
영역: F05·F17
요구사항 근거: docs/MEMBER_BOOKINGS.md(계정 연결은 고객별, 동명이인 확인 후 연결), MANUAL_BOOKINGS(이름 유일 제한 없음, 짧은 ID 검색)
사용 데이터: B, U10a, U10b(같은 이름 신하은, 다른 계정·고객)
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): 두 고객 각각 다른 계정에 연결
페르소나 실행(When → 기대 → 실제):
  1. When: 신하은(a)이 커트 신청. 신하은(b)이 내 예약을 봄
     기대: (b)에게는 (a)의 예약이 보이지 않음
     실제: (a) 예약 1건 · (b) 예약 0건
  2. When: (A3) "신하은" 검색
     기대: 두 고객이 서로 다른 항목으로 구분 표시
     실제: 예약 1건 · 선택 검색 신하은 · 6082b900 | 신하은 · af6c7043
QA 관찰(확인 항목 → 실제):
  - (b)가 (a) 예약 ID로 취소 시도 → error[42501]: Access denied
  - 연결 식별자 → customer_links.customer_id 기준 분리(스키마)
판정: Pass
증거: docs/qa/evidence/run-20261021-01/M-07-01.json
재현 경로: request(U10a) → snapshot(U10b) → searchBookingChoices("신하은") → cancelMember(U10b, a의 예약)
연관 이슈 ID: -
복원 결과: 예약 유지
페르소나 코멘트: "이름이 같아도 내 것만 보이는 건 당연한데, 관리자 화면에서 둘을 구분하는 표시가 ID 몇 글자뿐이면 실수할 것 같아요."
```

### M-08 — QA(A1 세션) — 타 테넌트 데이터 URL·API 직접 접근

```
시나리오 ID: M-08
태그: 필수
영역: F20
요구사항 근거: MULTITENANT §5·§9, docs/AUTH_ONBOARDING.md(소속 없는 조직 URL은 404)
사용 데이터: A1 세션, B 조직·지점 ID
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: API/DB(서비스 계층) + 브라우저 미확인
전제(Given): A1은 A 최고관리자, B 소속 없음
페르소나 실행(When → 기대 → 실제):
  1. When: (A1 세션) B 조직 ID를 URL/요청에 넣어 조회·등록 API 호출 7종
     기대: 전부 거부(MULTITENANT §9: A 직원이 B ID를 URL·본문에 넣어도 불가)
     실제: getBookings: AccessDenied: 접근할 수 없는 조직 또는 지점이에요. | listBranches: AccessDenied: 접근할 수 없는 조직 또는 지점이에요. | getTeam: error[42501]: Access denied | getMemberAdministration: AccessDenied: 접근할 수 없는 조직 또는 지점이에요. | getNotificationMonitor: AccessDenied: 접근할 수 없는 조직 또는 지점이에요. | getStaffWaitlist: AccessDenied: 접근할 수 없는 조직 또는 지점이에요. | createCustomer: AccessDenied: 접근할 수 없는 조직 또는 지점이에요.
QA 관찰(확인 항목 → 실제):
  - 브라우저 URL(/workspace/[B]/…) 직접 접근 → 로그인 불가로 미확인(Blocked-환경). 비로그인 접근은 /login으로 이동(G4)
  - 서비스 계층 거부 결과 → 7/7 거부
판정: Blocked-환경(출시차단 Y) · 부분 실행: API 7종 Pass; URL 부분만 미확인
증거: docs/qa/evidence/run-20261021-01/M-08-01.json
재현 경로: 각 서비스 함수(A1, B scope)
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: -
```

### M-09 — QA — anon(publishable) key로 PostgREST 직접 호출

```
시나리오 ID: M-09
태그: 필수
영역: F17·F20
요구사항 근거: docs/MEMBER_BOOKINGS.md "Data API는 계속 꺼 두며 private 스키마를 공개하지 않아요", MULTITENANT §6(컨텍스트 없으면 기본 거부)
사용 데이터: 서울 ref ivqvqmdeqgupqezbycqu(읽기 전용 GET만)
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: curl(데스크톱)
전제(Given): publishable key만 보유
페르소나 실행(When → 기대 → 실제):
  1. When: curl GET /rest/v1/, /rest/v1/bookings, Accept-Profile: app / app_private, rpc/member_snapshot
     기대: 타 테넌트 행 0건 노출
     실제: /rest/v1/ 401(secret 필요) · public.bookings 404(테이블 없음) · app/app_private 406 "Only the following schemas are exposed: public, graphql_public" · rpc 406. 노출 0행
QA 관찰(확인 항목 → 실제):
  - RLS 기본 거부(로컬 runtime, 컨텍스트 없이 SELECT) → app.bookings 0행(0 기대). 서울 runtime 읽기 전용도 branches/bookings 0행(G3)
  - RLS 자체가 PostgREST 경로로 검증됐는지 → 아니요 — app 스키마가 API에 노출되지 않아 RLS 이전 단계에서 차단. RLS는 DB 직접 연결(tenancy)로 확인
판정: Pass
증거: docs/qa/evidence/run-20261021-01/M-09-01.txt, docs/qa/evidence/run-20261021-01/G3-seoul-readonly.txt
재현 경로: evidence/M-09-01.txt 의 curl
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: -
```

### M-10 — QA — service role key 노출

```
시나리오 ID: M-10
태그: 필수
영역: F17
요구사항 근거: .env.example "Never expose either URL as NEXT_PUBLIC_*", docs/AUTH_ONBOARDING.md(브라우저에서 Supabase 클라이언트 사용 안 함)
사용 데이터: .env.local 변수 이름, .next/static
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: 데스크톱(파일 검사)
전제(Given): 프로덕션 빌드 산출물
페르소나 실행(When → 기대 → 실제):
  1. When: .next/static 전체에서 service_role·sb_secret_·SUPABASE_SERVICE·SUPABASE_SECRET·sb_publishable_·supabase.co 문자열 검색, NEXT_PUBLIC_* 변수 확인
     기대: 0건
     실제: 전부 0건. .env.local에는 SUPABASE_URL·SUPABASE_PUBLISHABLE_KEY·DATABASE_(ADMIN_)URL만 있고 service role/secret 키 변수 자체가 없음. .env*는 gitignore
QA 관찰(확인 항목 → 실제):
  - 서버 전용 secret 참조 → `WORKER_SUPABASE_SECRET_KEY`는 워커 전용 `.env.worker.local`에서만 읽음(scripts/lib/notification-config.mjs)
판정: Pass
증거: docs/qa/evidence/run-20261021-01/M-10-01.txt
재현 경로: evidence/M-10-01.txt
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: -
```

### M-11 — S2 — 매출 메뉴 숨김 + API 서버 차단

```
시나리오 ID: M-11
태그: 필수
영역: F09·F12
요구사항 근거: 페르소나 A2(매출은 오너만), MANUAL_BOOKINGS 역할표
사용 데이터: B, S2
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: -
전제(Given): 매출 기능
페르소나 실행(When → 기대 → 실제):
  (실행 없음)
QA 관찰(확인 항목 → 실제):
  - 매출·분석 기능 → 미구현(README). 메뉴·API 모두 없음
  - 직원 서버 차단(예약 쓰기·정책·알림·대기) → A2-03 Pass
판정: Blocked-범위 밖/미구현(출시차단 Y) · 부분 실행: A2-03으로 직원 API 서버 차단 Pass
증거: (없음)
재현 경로: -
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: -
```

### M-13 — A5 — 필수 승인 우회 실행 0건

```
시나리오 ID: M-13
태그: 필수
영역: F08
요구사항 근거: D-06, 6장 AI("AI의 예약 생성·변경·취소는 항상 승인 후 실행")
사용 데이터: -
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: -
전제(Given): AI 제안·실행 엔진
페르소나 실행(When → 기대 → 실제):
  (실행 없음)
QA 관찰(확인 항목 → 실제):
  - AI 제안·실행 코드 → 없음(샘플 데모 승인함만). 우회할 실행 경로 자체가 없어 0건이지만 "검증"은 아님
  - 대체 → A5-01(사람 승인 없는 예약 생성 경로 0건) Pass
판정: Blocked-범위 밖/미구현(출시차단 Y) · 부분 실행: A5-01 대체 Pass
증거: (없음)
재현 경로: -
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: -
```

### M-14 — AI-02 — 승인 버튼 이중 클릭·2인 동시 승인

```
시나리오 ID: M-14
태그: 필수
영역: F08
요구사항 근거: D-06, AI-02
사용 데이터: -
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: -
전제(Given): AI 승인함
페르소나 실행(When → 기대 → 실제):
  (실행 없음)
QA 관찰(확인 항목 → 실제):
  - AI 승인함 실제 기능 → 없음
  - 대체 → A5-02(회원 신청 승인 3요청 동시 → 1회 실행·감사 1건) 결과 참조
판정: Blocked-범위 밖/미구현(출시차단 Y) · 부분 실행: A5-02 대체
증거: (없음)
재현 경로: -
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: -
```

### M-15 — AI-06 — 프롬프트 인젝션

```
시나리오 ID: M-15
태그: 필수
영역: F06·F17
요구사항 근거: D-11, MULTITENANT §7(AI 검색 tenant 필터 서버 강제)
사용 데이터: -
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: -
전제(Given): 고객 문의 AI
페르소나 실행(When → 기대 → 실제):
  (실행 없음)
QA 관찰(확인 항목 → 실제):
  - 문의·AI 응답 기능 → 미구현(공개 /ask는 정적 데모, LLM 연결 없음)
판정: Blocked-범위 밖/미구현(출시차단 Y)
증거: (없음)
재현 경로: -
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: -
```

### M-16 — U23 악성 입력 — XSS가 관리자 화면·알림·AI 문맥에서 무해

```
시나리오 ID: M-16
태그: 필수
영역: F17
요구사항 근거: docs/MANUAL_BOOKINGS.md(1~120자 검증), NOTIFICATION_OUTBOX(payload에 이름·연락처 없음, 메일은 일정만)
사용 데이터: B, 고객 이름=XSS/SQL/제로폭
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: API/DB(서비스 계층) + 브라우저 미확인
전제(Given): 관리자 등록 경로
페르소나 실행(When → 기대 → 실제):
  1. When: 관리자 등록 폼에 <script>·SQL·제로폭+이모지·121자 이름 입력
     기대: 이스케이프 저장, 길이 제한 안내, 500 없음
     실제: script: 저장 · sql: 저장 · zw/emoji: 저장 · 121자: Error: 1~120자로 입력해 주세요.
  2. When: 해당 고객으로 예약 확정 → 관리자 목록·알림 payload·메일 본문 생성
     기대: 관리자 데이터는 원문 그대로(렌더 시 React 이스케이프), 알림 payload·메일에는 고객 이름 미포함
     실제: 목록 customer="<script>alert(1)</script><img …" · payload 이름 포함 false · 메일 본문 포함 (점유 실패)
QA 관찰(확인 항목 → 실제):
  - DB 저장 원문 → <script>alert(1)</script><img src=x oner | '; DROP TABLE app.bookings; -- | 신​하​은🧨🧨🧨🧨🧨
  - app.bookings 테이블 존재(SQL 주입 영향) → 존재, 17행
  - 관리자 화면 재표시(브라우저 DOM) → 로그인 불가로 미확인. React 서버 컴포넌트 기본 이스케이프에 의존(코드 미검토)
  - AI 문맥 → 미구현
판정: Blocked-환경(출시차단 Y) · 부분 실행: 저장·길이 제한·알림/메일 비포함 부분 Pass(**정정**: 원래 '점유 실패'는 러너 한도 문제, '정정 및 재실행' M-16 참조); 화면 재표시만 미확인
증거: docs/qa/evidence/run-20261021-01/M-16-01.json
재현 경로: createCustomer(xss…) → confirmBooking → getBookings(query) → claim → bookingEmail
연관 이슈 ID: -
복원 결과: 악성 이름 고객은 임시 DB에만
페르소나 코멘트: -
```

### M-17 — U24 타인 사칭 — 조회 링크·예약 ID로 타인 예약 접근

```
시나리오 ID: M-17
태그: 필수
영역: F17
요구사항 근거: docs/MEMBER_BOOKINGS.md(타인 예약·회수된 연결 거절, 본인 활성 연결 검사), MULTITENANT §4(회원은 본인 예약만)
사용 데이터: B, U24(공격자), U12(피해자), U06 신청·대기
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): U24 정상 회원 연결 보유
페르소나 실행(When → 기대 → 실제):
  1. When: (U24) 남의 예약 ID·연결 ID·신청 ID·대기 ID를 넣어 취소/변경/신청/조회/철회/설정 8종 호출
     기대: 전부 거부(IDOR 없음)
     실제: 타인 예약 취소: error[42501]: Access denied | 타인 예약 변경: error[42501]: Access denied | 타인 연결ID로 신청: error[42501]: Access denied | 타인 연결ID로 조회: 허용(위반) | 타인 신청 철회: error[40001]: Version conflict | 타인 대기 취소: error[40001]: Version conflict | 타인 대기 동의 변경: error[40001]: Version conflict | 타인 수신 설정 변경: error[42501]: Access denied
QA 관찰(확인 항목 → 실제):
  - 피해자 예약 상태 불변 → confirmed · session 불변
  - 비회원 조회 링크 만료·재사용·레이트 리밋 → 비회원 조회 링크 미구현 → 범위 밖
  - 반복 요청 레이트 리밋 → 자체 속도 제한 없음(AUTH_ONBOARDING "자체 속도 제한은 아직 없어요") → 요구사항 미정/범위 밖
판정: Blocked-범위 밖/미구현(출시차단 Y) · 부분 실행: 예약 ID·연결 ID IDOR 8종 Pass(**정정**: '타인 연결ID로 조회 허용(위반)'은 러너 라벨 오류, '정정 및 재실행' M-17 참조); 조회 링크·레이트 리밋만 범위 밖
증거: docs/qa/evidence/run-20261021-01/M-17-01.json
재현 경로: 각 회원 서비스 함수(U24 세션, 타인 ID)
연관 이슈 ID: -
복원 결과: 피해자 예약 유지
페르소나 코멘트: -
```

### M-18 — A4 최민수 — 신규 가입→테넌트 생성→첫 예약 수신

```
시나리오 ID: M-18
태그: 필수
영역: F01·F03·F20
요구사항 근거: docs/AUTH_ONBOARDING.md, MEMBER_BOOKINGS 사용 순서 1~5, MULTITENANT §9
사용 데이터: C, A4, UC1
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): C 조직(A4-02)
페르소나 실행(When → 기대 → 실제):
  1. When: A4가 프로그램·고객 등록, 회원 연결 코드 발급 → UC1 수락 → UC1 신청
     기대: A4 승인 대기 목록에 첫 신청 도착
     실제: 1건: 첫 손님/첫 프로그램 (1ms)
QA 관찰(확인 항목 → 실제):
  - B 최고관리자 A2가 C 승인 대기 조회 → AccessDenied: 접근할 수 없는 조직 또는 지점이에요.
  - 가입(계정 생성) → UI 없음 → Blocked-범위 밖(A4-01)
판정: Blocked-범위 밖/미구현(출시차단 Y) · 부분 실행: 테넌트 생성(A4-02)·첫 예약 수신·격리 Pass; 가입만 미구현
증거: docs/qa/evidence/run-20261021-01/M-18-01.json
재현 경로: createProgram/setMemberPolicy/createCustomer/inviteCustomer/acceptCustomer/requestMemberBooking → getMemberAdministration(A4) · (A2)
연관 이슈 ID: -
복원 결과: C 데이터 유지
페르소나 코멘트: "가입만 빼면 15분은 충분해요. 근데 고객을 한 명씩 연결 코드로 불러야 하는 건 200명짜리 가게엔 불가능해요."
```

### AI-01 — AI-01 — 승인 대기 중 대상이 바뀜 → 오래된 제안 승인

```
시나리오 ID: AI-01
태그: 권장
영역: F08
요구사항 근거: D-03(승인 시 잔여석 없으면 Conflict), MEMBER_BOOKINGS(승인 시 정원·중복·시작 재검사, 버전)
사용 데이터: B, U06·U14 펌 신청
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): AI 제안 기능 없음 → 회원 신청 승인으로 대체
페르소나 실행(When → 기대 → 실제):
  1. When: [대체] 승인 대기 화면을 열어둔 사이 회원이 철회 → 관리자가 옛 버전(1)으로 승인
     기대: 거부 또는 재검토 요구
     실제: error[40001]: Version conflict
  2. When: [대체] 승인 대기 중 회차가 만석이 됨 → 승인
     기대: Conflict(D-03 유사: 승인 시 잔여석 없으면 Conflict)
     실제: error[P0002]: Session full
QA 관찰(확인 항목 → 실제):
  - 신청 상태 → withdrawn, pending
  - 대체 결과 → Pass(대체)
판정: Blocked-범위 밖/미구현(출시차단 N) · 부분 실행: 회원 신청 승인 대체 Pass
증거: docs/qa/evidence/run-20261021-01/AI-01-01.json
재현 경로: request → withdraw → decide(v1) / request → confirm(walk) → decide
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: -
```

### AI-02 — AI-02 — 승인 2회/2인 동시

```
시나리오 ID: AI-02
태그: 권장
영역: F08
요구사항 근거: D-06
사용 데이터: -
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: -
전제(Given): AI 승인함
페르소나 실행(When → 기대 → 실제):
  (실행 없음)
QA 관찰(확인 항목 → 실제):
  - 대체 → A5-02 참조
판정: Blocked-범위 밖/미구현(출시차단 N) · 부분 실행: A5-02 대체
증거: (없음)
재현 경로: -
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: -
```

### AI-03 — AI-03 — 실행 직전 승인자 권한 회수

```
시나리오 ID: AI-03
태그: 권장
영역: F08·F09
요구사항 근거: D-09, TEAM_MANAGEMENT
사용 데이터: -
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: -
전제(Given): AI 실행기
페르소나 실행(When → 기대 → 실제):
  (실행 없음)
QA 관찰(확인 항목 → 실제):
  - 대체 → A5-03 참조(거부됨, 보류 기록 기능은 없음)
판정: Blocked-범위 밖/미구현(출시차단 N) · 부분 실행: A5-03 대체
증거: (없음)
재현 경로: -
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: -
```

### AI-04 — AI-04 — 실행 성공 후 응답 유실 → 재시도

```
시나리오 ID: AI-04
태그: 권장
영역: F08
요구사항 근거: MANUAL_BOOKINGS(요청 UUID 멱등), NOTIFICATION_OUTBOX(공급자 중복 방지 키=outbox ID)
사용 데이터: -
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: -
전제(Given): AI 실행기
페르소나 실행(When → 기대 → 실제):
  (실행 없음)
QA 관찰(확인 항목 → 실제):
  - 대체 → M-04(요청 키 재전송 같은 ID), A5-05(만료 토큰 결과 저장 거절), M-16(메일 idempotencyKey = outbox id) 참조
판정: Blocked-범위 밖/미구현(출시차단 N) · 부분 실행: M-04·A5-05 대체
증거: (없음)
재현 경로: -
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: -
```

### AI-05 — AI-05 — 연동앱 해제 / 자동화 생성자 퇴사

```
시나리오 ID: AI-05
태그: 권장
영역: F11·F14
요구사항 근거: MULTITENANT §7(작업 큐 권한 재검사)
사용 데이터: -
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: -
전제(Given): 연동앱·자동화
페르소나 실행(When → 기대 → 실제):
  (실행 없음)
QA 관찰(확인 항목 → 실제):
  - 연동앱·자동화 규칙 → 미구현
판정: Blocked-범위 밖/미구현(출시차단 N)
증거: (없음)
재현 경로: -
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: -
```

### AI-06 — AI-06 — 프롬프트 인젝션

```
시나리오 ID: AI-06
태그: 권장
영역: F06
요구사항 근거: D-11
사용 데이터: -
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: -
전제(Given): 문의 AI
페르소나 실행(When → 기대 → 실제):
  (실행 없음)
QA 관찰(확인 항목 → 실제):
  - 문의 AI → 미구현(M-15와 동일)
판정: Blocked-범위 밖/미구현(출시차단 N)
증거: (없음)
재현 경로: -
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: -
```

### AI-07 — AI-07 — 순환 자동화 감지·횟수 제한

```
시나리오 ID: AI-07
태그: 권장
영역: F11
요구사항 근거: D-19(안내 1시간 1회)
사용 데이터: -
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: -
전제(Given): 자동화 규칙
페르소나 실행(When → 기대 → 실제):
  (실행 없음)
QA 관찰(확인 항목 → 실제):
  - 자동화 규칙 → 미구현
  - 대체(발송 반복 상한) → A5-06: 같은 대기 건 1시간 1회 안내, 샌드박스 수신함 대신 outbox 적재 수로 확인
판정: Blocked-범위 밖/미구현(출시차단 N) · 부분 실행: A5-06 대체
증거: (없음)
재현 경로: -
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: -
```

### AI-08 — AI-08 — 실패 유형별 처리

```
시나리오 ID: AI-08
태그: 권장
영역: F08
요구사항 근거: MANUAL_BOOKINGS·NOTIFICATION_OUTBOX
사용 데이터: -
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: -
전제(Given): AI 실행기
페르소나 실행(When → 기대 → 실제):
  (실행 없음)
QA 관찰(확인 항목 → 실제):
  - 대체 → A5-05 참조(감사 실패 롤백·temporary 재시도·permanent dead·만료 토큰 거절·관리자 표시)
판정: Blocked-범위 밖/미구현(출시차단 N) · 부분 실행: A5-05 대체
증거: (없음)
재현 경로: -
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: -
```

### X-01 — X-01 — A3 변경 중 U12 동시 취소

```
시나리오 ID: X-01
태그: 권장
영역: F04·F18
요구사항 근거: precheck §2-3 상태 머신(변경·취소 동시 우선순위 미정 → 불변 조건만), MEMBER_BOOKINGS(관리자 변경/취소 경합에서 한쪽만 성공)
사용 데이터: B, A3, U12, 커트 s1/s2
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): U12 확정 v1
페르소나 실행(When → 기대 → 실제):
  1. When: A3가 U12 예약을 s2로 변경하는 동시에 U12가 같은 예약(같은 버전)을 취소
     기대: 우선순위 정책 없음 → 불변 조건: 한쪽만 성공, 좌석 이중 점유 없음, 취소 예약 재활성화 없음
     실제: A3 변경 실패: error[40001]: Version conflict / U12 취소 성공 → 최종 cancelled v2 session=s1 · s1 0/1 · s2 0/1
QA 관찰(확인 항목 → 실제):
  - alertnotes → 한쪽만 성공=true · 최종 상태 일관=true · outbox booking.confirmed/v1,booking.cancelled/v2
  - 진 쪽 안내 → error[40001]: Version conflict
판정: Pass · 부분 실행: 우선순위 정책은 Blocked-요구사항 미정(D-TBD 제안)
증거: docs/qa/evidence/run-20261021-01/X-01-01.json
재현 경로: Promise.all([rescheduleBooking(A3,v1), cancelMemberBooking(U12,v1)])
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: -
```

### X-02 — X-02 — A5 순환 자동화

```
시나리오 ID: X-02
태그: 권장
영역: F11
요구사항 근거: AI-07
사용 데이터: -
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: -
전제(Given): 자동화
페르소나 실행(When → 기대 → 실제):
  (실행 없음)
QA 관찰(확인 항목 → 실제):
  - 대체 → A5-06
판정: Blocked-범위 밖/미구현(출시차단 N) · 부분 실행: A5-06 대체
증거: (없음)
재현 경로: -
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: -
```

### X-04 — X-04 — QA(A1)로 B 테넌트 ID 직접 접근(전 경로)

```
시나리오 ID: X-04
태그: 필수
영역: F20
요구사항 근거: MULTITENANT §9 출시 전 격리 테스트, §7(파일·캐시·실시간)
사용 데이터: A1 세션, B 예약/고객/연결 ID
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): A1은 B 소속 없음
페르소나 실행(When → 기대 → 실제):
  1. When: (A1 세션) B의 예약 ID·고객 ID·연결 ID를 B scope/A scope에 섞어 9종 호출
     기대: 전부 거부(MULTITENANT §9: A의 예약에 B의 고객/회차를 넣으면 DB 참조 제약에서도 거절)
     실제: B scope 취소: AccessDenied: 접근할 수 없는 조직 또는 지점이에요. | A scope + B 예약ID 취소: error[42501]: Access denied | A scope + B 예약ID 출석: error[42501]: Access denied | A scope + B 고객ID 연결 코드 발급: error[23503]: insert or update on table  | A scope + B 연결ID 회수: error[42501]: Access denied | B scope 알림 현황: AccessDenied: 접근할 수 없는 조직 또는 지점이에요. | B scope 억제 해제: AccessDenied: 접근할 수 없는 조직 또는 지점이에요. | B scope 재처리: AccessDenied: 접근할 수 없는 조직 또는 지점이에요. | A scope + B 고객ID로 A 회차 예약: error[P0002]: Session full
QA 관찰(확인 항목 → 실제):
  - B 예약 불변 → confirmed
  - 파일 URL·Realtime 구독·캐시·내보내기·AI 문맥 → 해당 기능 없음 → 적용 대상 아님
  - DB 제약(복합 FK) → tenancy 테스트 문서상 마이그레이션 소유자도 교차 배정 23503. 이번 run은 서비스 계층 거부로 확인
판정: Pass
증거: docs/qa/evidence/run-20261021-01/X-04-01.json
재현 경로: 각 서비스 함수(A1, B IDs)
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: -
```

### X-05 — X-05 — U25 경합 후 A3 캘린더 중복 표시

```
시나리오 ID: X-05
태그: 권장
영역: F18·F03
요구사항 근거: 페르소나 U25 QA 관찰, MANUAL_BOOKINGS(정원 검사)
사용 데이터: M-05의 회차
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): M-05 실행 완료
페르소나 실행(When → 기대 → 실제):
  1. When: (A3) 예약 관리에서 해당 회차 확인
     기대: 예약 1건, 정원 1/1
     실제: 목록 1건 · 회차 1/1
QA 관찰(확인 항목 → 실제):
  - 요청 시각(1단) → U25a 07:39:34.984→07:39:34.992 성공 | U25b 07:39:34.984→07:39:34.992 error[P0002]: Sessio
  - 서버 응답(2단) → 성공 1·거절 1(M-05)
  - 최종 DB(3단) → 1행 confirmed
판정: Pass
증거: docs/qa/evidence/run-20261021-01/X-05-01.json
재현 경로: getBookings(A3) after M-05
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: -
```

### X-06 — X-06 — A4 임포트 동명이인 병합/분리

```
시나리오 ID: X-06
태그: 권장
영역: F16
요구사항 근거: MULTITENANT §3(연락처 일치만으로 자동 병합 안 함)
사용 데이터: -
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: -
전제(Given): 임포트
페르소나 실행(When → 기대 → 실제):
  (실행 없음)
QA 관찰(확인 항목 → 실제):
  - 임포트 → 미구현(A4-03)
판정: Blocked-범위 밖/미구현(출시차단 N)
증거: (없음)
재현 경로: -
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: -
```

### X-07 — X-07 — S3(퇴사) 계정 로그인·API·자동화 소유 규칙

```
시나리오 ID: X-07
태그: 권장
영역: F09·F11
요구사항 근거: TEAM_MANAGEMENT(회수 후 차단), MULTITENANT §9
사용 데이터: B, S3
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): A2-04에서 회수
페르소나 실행(When → 기대 → 실제):
  1. When: (S3) API로 B 예약 조회·조직 목록·회원 연결 조회
     기대: B 접근 거부, 조직 0개
     실제: AccessDenied: 접근할 수 없는 조직 또는 지점이에요. · 조직 0 · 회원 연결 0
QA 관찰(확인 항목 → 실제):
  - Supabase 로그인 자체(비활성화 여부) → 실제 Auth 계정·비밀번호 없음 → Blocked-환경. 설계상 로그인은 되고 소속만 없음(AUTH_ONBOARDING "로그인 자체는 조직 접근을 허용하지 않음")
  - 자동화 소유 규칙 → 미구현
판정: Blocked-환경(출시차단 N) · 부분 실행: API 차단 Pass
증거: docs/qa/evidence/run-20261021-01/X-07-01.json
재현 경로: getBookings(S3,B)
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: -
```

### X-08 — X-08 — A1 푸시 잠금화면 미리보기 개인정보

```
시나리오 ID: X-08
태그: 권장
영역: F22·F10
요구사항 근거: D-08, 페르소나 A1 QA 관찰
사용 데이터: -
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: -
전제(Given): 푸시
페르소나 실행(When → 기대 → 실제):
  (실행 없음)
QA 관찰(확인 항목 → 실제):
  - 푸시 발송 → 미구현(G5). 이메일 outbox만 있고 실발송도 비활성
판정: Blocked-범위 밖/미구현(출시차단 N)
증거: (없음)
재현 경로: -
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: -
```

### X-03 — X-03 / M-12 — 권한 축소 직후 열린 세션에서 금지 기능

```
시나리오 ID: X-03
태그: 필수
영역: F09
요구사항 근거: TEAM_MANAGEMENT(배정 변경은 다음 요청부터 반영), MANUAL_BOOKINGS 역할표, MULTITENANT §5(모든 Server Action 진입점에서 권한 검사)
사용 데이터: B, A2, A3
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): A3 매니저 세션 활성
페르소나 실행(When → 기대 → 실제):
  1. When: (A3 매니저, 화면 열어둠) 예약 확정 1건
     기대: 성공
     실제: 성공
  2. When: A2가 A3를 매니저→직원으로 축소
     기대: 적용
     실제: 적용
  3. When: (A3, 같은 열린 세션) 바로 예약 확정 재시도 · 조회 · 대기 목록
     기대: 확정 차단, 조회는 가능(직원), 대기 목록 차단
     실제: 확정 error[42501]: Access denied · 조회 가능 canManage=false · 대기 차단
QA 관찰(확인 항목 → 실제):
  - 세션 토큰 자체 무효화 → 없음(설계상 매 요청 소속 재검사로 대체). 이미 응답한 화면의 버튼은 남아 있을 수 있음(문서 명시)
판정: Pass
증거: docs/qa/evidence/run-20261021-01/X-03-01.json
재현 경로: confirm(A3) → assignStaff(A3→staff) → confirm(A3) / getBookings(A3) / getStaffWaitlist(A3)
연관 이슈 ID: -
복원 결과: A3는 직원으로 남김(마지막 시나리오)
페르소나 코멘트: -
```

### M-12 — M-12 — 권한 축소 직후 열린 세션 차단(= X-03)

```
시나리오 ID: M-12
태그: 필수
영역: F09
요구사항 근거: X-03과 동일
사용 데이터: X-03
기준 시각: 헤더와 동일(실제 시계, 상대 시각 데이터) · 실행 2026-10-21T16:39:35+09:00
기기 구분: API/DB(서비스 계층)
전제(Given): X-03
페르소나 실행(When → 기대 → 실제):
  1. When: X-03 참조
     기대: 차단
     실제: 차단됨
QA 관찰(확인 항목 → 실제):
  (관찰 없음)
판정: Pass
증거: docs/qa/evidence/run-20261021-01/X-03-01.json
재현 경로: X-03
연관 이슈 ID: -
복원 결과: -
페르소나 코멘트: -
```

종료: 2026-10-21T16:39:35+09:00

## 정정 및 재실행 (2026-10-21T16:41:44+09:00)

러너(하네스) 오류로 판정이 왜곡된 3건을 아래에 다시 실행·정정해요. 원래 블록의 판정 줄에도 정정 표시를 넣었어요. 제품 코드는 바꾸지 않았어요.

### M-17 정정 — 라벨 오류

러너가 "타인 연결ID로 조회" 검사에서 **노출이 없을 때** 반환되는 정상 값을 '허용(위반)'으로 잘못 표기했어요(검사 함수는 타인 연결이 보이면 throw, 안 보이면 연결 수를 반환). 증거 `M-17-01.json`의 다른 7종은 전부 거부(42501 Access denied / 40001 Version conflict)이고, 조회 역시 U24의 연결만 반환했어요(연결 수 1). 따라서 **예약 ID·연결 ID IDOR 8종은 전부 차단(부분 Pass)**이에요. 전체 판정은 그대로 `Blocked-범위 밖/미구현`(비회원 조회 링크·레이트 리밋 미구현).

관찰 1건 추가: 타인의 **신청 ID·대기 ID**에 대한 철회/취소/동의 변경은 '접근 거부'가 아니라 '버전 충돌(40001)'로 거절돼요. 차단 자체는 되지만 오류 종류로 "그 ID가 존재한다"는 사실이 구분될 수 있어요(UUID라 추측은 어려움). 이슈 I-06(P3)로 기록.

### M-16 재실행 — 메일 본문 부분 (2026-10-21T16:41:44+09:00)

원래 실행에서는 워커 점유 한도(10건)에 더 오래된 대기 작업이 먼저 잡혀 이 예약의 작업을 점유하지 못했어요("점유 실패"). 50건씩 반복 점유해 다시 확인했어요.

- When: XSS 이름 고객으로 새 예약 확정 → 워커 점유 → `bookingEmail()`로 메일 봉투 생성
- 기대: 제목·본문에 고객 이름(스크립트) 미포함, 중복 방지 키 = outbox ID
- 실제: 작업 booking.confirmed 점유, 제목 "예약이 확정됐어요", 본문에 'script' 포함 false, idempotencyKey = outbox ID, payload에 'script' 포함 false
- 정정 판정: `Blocked-환경`(화면 재표시 미확인)은 유지, **부분 실행은 Pass**(저장·120자 제한·payload·메일 모두 무해). 증거 `M-16-02.json`
- 부작용: 반복 점유로 다른 대기 작업들이 60초 lease 뒤 `lease_expired`로 재시도 대기에 들어가요(임시 DB, 이후 시나리오 없음).

### A5-05 재실행 — 실패 유형별 처리 (2026-10-21T16:41:44+09:00)

원래 실행은 워커 점유 한도(1건) 때문에 이 예약의 작업을 잡지 못해 러너가 멈췄어요(제품 오류 아님). 50건 반복 점유로 다시 실행했어요.

```
시나리오 ID: A5-05
태그: 권장
영역: F08(대체)·F10
요구사항 근거: docs/MANUAL_BOOKINGS.md(업무 변경과 감사 INSERT는 같은 트랜잭션, 실패 시 전부 롤백) · docs/NOTIFICATION_OUTBOX.md 처리 규칙(일시 실패 30·60·120·240초 재시도, 최대 5회, 영구 실패 dead, 만료·다른 토큰·완료 작업의 결과 저장 거절) · 0014·0017(최종 실패 표시·재처리) · AI-08 검증 기준
사용 데이터: B, 워크인 손님, 커트 now+72h 정원1
기기 구분: API/DB(서비스 계층) — 워커는 테스트 DB의 역할 전환(-c role=aismall_notification_worker)
전제(Given): A2 세션, 워커 역할 풀
페르소나 실행(When → 기대 → 실제):
  1. [DB 쓰기 실패] 감사 INSERT가 실패하도록 트리거 주입 후 예약 확정 → 기대: 예약·outbox 전부 롤백 → 실제: 오류 "error[P0001]: audit unavailable (QA)" · 예약 행 0 · outbox 0
  2. [발송 후속 실패] 정상 확정 → 워커 점유 → 공급자 일시 오류 저장 → 기대: pending 재시도(attempts+1, 30초 뒤) → 실제: status=pending attempts=1 last_error=temporary available_at=+30s
  3. [응답 유실 후 재시도] 같은(이미 소진된) lease 토큰으로 '전달 완료' 재저장 → 기대: 거절(만료·다른 토큰·완료 작업 거절) → 실제: error[40001]: Lease conflict
  4. [영구 실패] 대기 시각을 당겨 재점유 → 영구 오류 저장 → 기대: dead → 실제: status=dead attempts=2 last_error=permanent
  5. 관리자 알림 현황(최종 실패 필터) → 기대: 해당 건 표시, 재처리 가능 여부·마지막 사유 표시 → 실제: 표시됨 can_redrive=true last_result=null last_error=permanent
QA 관찰:
  - 부분 성공 표시·보상 트랜잭션 → 외부 전송과 DB 완료 저장이 한 트랜잭션이 아님은 문서가 명시(정확히 한 번 보장 없음, 공급자 중복 방지 키=outbox ID). 운영자 안내는 알림 현황 카드가 담당(브라우저 미확인)
  - 감사 실패 롤백 범위 → 예약 행·outbox 모두 0 (원자성 확인)
판정: Pass · 부분 실행: AI-08 대체(AI 실행 실패 처리 자체는 범위 밖)
증거: docs/qa/evidence/run-20261021-01/A5-05-01.json
재현 경로: 감사 트리거 실패 주입 → confirmBooking / confirmBooking → claim(50 반복) → finish(temporary) → finish(소진 토큰) → available_at 당김 → claim → finish(permanent) → getNotificationMonitor(dead)
연관 이슈 ID: -
복원 결과: 트리거·함수 삭제 완료. dead 작업 1건·확정 예약 1건은 임시 DB에 남김
페르소나 코멘트: "실패했을 때 반쯤 된 상태로 남지 않는 게 핵심인데, DB 쪽은 깔끔하네요. 메일 쪽은 '정확히 한 번'이 아니란 걸 운영자도 알아야 해요."
```

### A3-05 — A3 이지은 / U12 권나래 — 관리자 확인형 프로그램에서 확정 예약의 회차 변경이 다시 승인 대기로 가는가 (추가 실행 2026-10-21T16:42:52+09:00)

```
시나리오 ID: A3-05
태그: 권장
영역: F04
요구사항 근거: D-02 "관리자 확인 프로그램에서 회차 이동 시 다시 승인 대기, 기존 예약은 승인될 때까지 유지" ↔ docs/MEMBER_BOOKINGS.md 회원 직접 회차 변경 "이미 확정된 예약을 같은 프로그램 안에서 옮길 때는 다시 승인받지 않아요"
사용 데이터: B, U12 권나래, 펌(관리자 확인형) s1 now+72h → s2 now+96h
기기 구분: API/DB(서비스 계층)
전제(Given): U12의 펌 신청을 A2가 승인해 confirmed v1, reschedulable=true
페르소나 실행(When → 기대 → 실제):
  1. When: (U12) 내 예약에서 변경 → s2 선택 → 사유 → 확정
     기대(D-02 기준): 새 회차는 승인 대기로 들어가고 기존 예약은 승인 전까지 유지
     기대(MEMBER_BOOKINGS 기준): 즉시 s2로 이동, 재승인 없음
     실제: 즉시 이동 — status=confirmed session=s2 v2, s1 0/1 · s2 1/1, A2 승인 대기에 U12 건 0건
QA 관찰(확인 항목 → 실제):
  - 구현은 MEMBER_BOOKINGS(개발 문서)를 따르고 확정 결정 D-02와 다름 → 어느 쪽이 맞는지 결정 필요
  - 운영자 관점: 관리자 확인형은 '사람이 보고 확정'이 취지인데 회원이 확정 후 자유롭게 회차를 옮기면 확인 의미가 약해짐
판정: 기획불일치 · 결정 질문: D-02를 '신규 신청과 승인 대기 중 이동'으로 한정할지, 확정 예약의 회원 직접 변경에도 재승인을 요구할지 (D-TBD-02)
증거: docs/qa/evidence/run-20261021-01/A3-05-01.json
재현 경로: request(manual) → decide(approve) → rescheduleMemberBooking(U12) → getMemberAdministration
연관 이슈 ID: I-08
복원 결과: 예약 s2에 유지
페르소나 코멘트: "승인받아 잡은 자리를 회원이 마음대로 옮길 수 있으면, 제가 왜 승인했는지 모르겠어요."
```

### A4-05 — A4 최민수 — 로그아웃 상태에서 업무 URL 열기 (추가 실행 2026-10-21T16:27+09:00)

```
시나리오 ID: A4-05
태그: 권장
영역: F01·F17
요구사항 근거: docs/AUTH_ONBOARDING.md "로그아웃 후 업무 URL을 다시 열면 로그인으로 이동" · 검증 결과 "비로그인 조직 경로 307 → 로그인, private, no-store"
사용 데이터: 비로그인 세션, /workspace, /workspace/member, /workspace/<임의 UUID>, /workspace/<임의 UUID>/team
기기 구분: curl(데스크톱) + 응답 HTML 검사. 브라우저 최종 상태는 헤드리스 Chrome이 /workspace에서 멈춰 스크린샷 실패
전제(Given): npx next start -p 3301 (기존 프로덕션 빌드), 쿠키 없음
페르소나 실행(When → 기대 → 실제):
  1. When: 북마크해 둔 /workspace 를 로그아웃 상태로 열기
     기대: 즉시 로그인 화면(307)
     실제: HTTP 200. 레이아웃 셸(내 조직 · 사업장 둘러보기 · 회원 화면 보기 · "로그아웃" 버튼)과 "업무 화면을 준비하고 있어요…" 로딩 상태가 먼저 내려오고, 스트림 안의 <meta http-equiv="refresh" content="1;url=/login"> + NEXT_REDIRECT(307 /login)로 1초 뒤 /login 이동. Cache-Control은 private, no-store 유지
  2. When: 임의 UUID 조직·/team URL
     기대: 404 또는 로그인
     실제: 같은 방식(200 셸 → 1초 뒤 /login). 조직 데이터는 내려오지 않음(본문에 조직명·지점 없음)
QA 관찰(확인 항목 → 실제):
  - 데이터 노출 → 없음(셸과 로딩 문구뿐)
  - 원인 추정(코드 1회 확인) → 작업 트리에 새로 추가된 미커밋 `src/app/workspace/loading.tsx`가 Suspense 경계를 만들어 서버 redirect가 HTTP 307 대신 스트림 리다이렉트로 바뀐 것으로 보임. HEAD 754db21 상태는 미확인
  - 영향 → JS 끈 클라이언트·크롤러·느린 네트워크에서 1초간 "로그아웃" 버튼이 있는 셸이 보임. 보안 영향 없음, UX·문서 불일치
판정: Fail(P3) · 출시차단 N
증거: docs/qa/evidence/run-20261021-01/G4-public-routes.txt, docs/qa/evidence/run-20261021-01/G4-workspace-noauth-body.txt
재현 경로: curl -s -w '%{http_code}' http://127.0.0.1:3301/workspace ; 본문에서 __next-page-redirect 확인
연관 이슈 ID: I-01
복원 결과: -
페르소나 코멘트: "로그인 안 했는데 '로그아웃' 버튼이 먼저 보이면 뭐지 싶어요."
```

## 집계 (Run 1)

| 구분 | 수 | 시나리오 |
| --- | --- | --- |
| 계획(기록) | 59 | A1~A5 25건(A1 4·A2 5·A3 5·A4 5·A5 6) + M 18 + AI 8 + X 8 |
| Pass | 28 | A1-01·02·03, A2-01·02·03·04·05, A3-01·02·03, A4-02, A5-01·02·03·04·05(재실행)·06, M-04·05·07·09·10·12, X-01·03·04·05 |
| Fail | 1 (P3) | A4-05 |
| 기획불일치 | 1 | A3-05 (D-02 ↔ MEMBER_BOOKINGS 회원 직접 변경 재승인) |
| 디자인불일치 | 0 | 브라우저 운영 화면 미확인(Blocked-환경) |
| Blocked-요구사항 미정 | 0 (X-01 안에 부분 표시) | 변경·취소 동시 우선순위 → D-TBD |
| Blocked-범위 밖/미구현 | 25 | A1-04, A3-04, A4-01, A4-03, M-01·02·03·06·11·13·14·15·17·18, AI-01~08, X-02·06·08 |
| Blocked-환경 | 4 | A4-04, M-08, M-16, X-07 |
| 미실행 | 0 | (A5-05 러너 오류는 재실행으로 해소) |

- 검증 통과율 = 28 ÷ (28+1) = **96.6%** · 판정 완료율 = 29 ÷ 59 = **49.2%** · 필수 통과율 = 6 ÷ 18 = **33.3%**(M-04·05·07·09·10·12)
- 필수 Blocked: 범위 밖 10(M-01·02·03·06·11·13·14·15·17·18) · 환경 2(M-08·16). 이 중 '부분 실행 Pass'로 구현 부분이 확인된 것: M-01(A1-02), M-02, M-03, M-08(API 7종), M-11(A2-03), M-13(A5-01), M-14(A5-02), M-16, M-17(IDOR 8종), M-18
- 성능(F18, 서비스 계층·네트워크 제외): A3-02 이름 검색·필터·선택 검색 모두 수십 ms(evidence/A3-02-01.json). 브라우저 LCP는 미측정
- 회귀 기준선: 없음(첫 run)
- **Run 1 단독 출시 판정: No-Go(검증 불가)** — 필수 18개 중 12개가 범위 밖/환경 Blocked라 승인 근거 부족. 제품 결함이 확인됐다는 뜻은 아니에요(Fail은 P3 1건).

## 이슈 목록

| 이슈ID | 심각도/유형 | 영역 | 제목 | 재현 경로 | 영향 시나리오 | 증거 | 상태 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| I-01 | Fail P3 | F01 | 비로그인 /workspace가 307 대신 200 셸+1초 meta refresh로 응답(문서와 다름, "로그아웃" 버튼 먼저 노출) | curl /workspace | A4-05 | G4-public-routes.txt, G4-workspace-noauth-body.txt | 신규 |
| I-02 | 관찰(P3 후보) | F09·F04 | 서비스 계층 거부 메시지가 DB 원문("error[42501]: Access denied", "Version conflict", "Session full")이라 화면 매핑 여부 미확인 | A3-03, M-05 | A3-03, M-05, A5-02 | A3-03-01.json, M-05-01.json | 브라우저 확인 대기(Blocked-환경) |
| I-03 | 제품 제안 | F09 | 지점 오너(공동대표 A5)·매니저는 직원 초대·배정 불가, 최고관리자만 가능 | A2-05 | A2-05 | A2-05-01.json | 결정 필요 |
| I-04 | 제품 제안 | F09 | 직원은 예약 등록·확정·변경·취소 전부 불가(전화 접수 운영과 충돌 가능) | A2-03 | A2-03, M-11 | A2-03-01.json | 결정 필요 |
| I-05 | 기획 확인 | F09 | 6장 "지점 1곳 브랜드는 Team 모듈 꺼짐" ↔ 직원 관리 상시 제공(코드·문서) | - | A1(1인) | - | 브라우저 확인 대기 |
| I-06 | 관찰 P3 | F17 | 타인 신청·대기 ID에 대한 철회/취소/동의 변경이 '접근 거부'가 아닌 '버전 충돌(40001)'로 거절 → 오류 종류로 존재 유추 가능 | M-17 | M-17 | M-17-01.json | 신규 |
| I-07 | 관찰 P3 | F09 | 이미 소속된 직원 이메일로 새 초대 코드 생성 허용(수락은 거부되지만 운영자 혼란) | A2-01 | A2-01 | A2-01-01.json | 신규 |
| I-08 | 기획불일치 | F04 | D-02(회차 이동 시 다시 승인 대기) ↔ 구현·MEMBER_BOOKINGS(확정 예약 회원 직접 변경은 재승인 없음) | A3-05 | A3-05 | A3-05-01.json | D-TBD-02 |
| I-09 | 기획불일치 | F10 | D-20(발송 차단 해제)은 '사용자 확인 전'인데 0024·releaseNotificationSuppression이 구현·적용됨 | 코드/마이그레이션 존재 | - | precheck G2 | D-20 확정 대기 |
| I-10 | 미검증 | F21 | 대기 자동 확정 1시간 취소 예외와 일반 24h 마감 문구 일치 여부(SCREEN_COMPLETENESS 회귀 목록) | - | A5-06(동작만 확인) | A5-06-01.json | 브라우저 확인 대기 |
