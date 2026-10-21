# run-20261021-02 사전 점검 (Run 2 · 사용자 그룹 ①~③ U01~U15)

- 실행 ID: `run-20261021-02`
- 수행 주체: Claude(QA 리드, 독립 검수 세션 · 제품 코드 미작성)
- 시작: 2026-10-21 16:18 KST
- 기준 시각: 실제 시계(앱에 고정 시계 없음) + 상대 시각 데이터(예: "지금+72시간 회차")로 대체. 시간대 Asia/Seoul.

## 1. 게이트 G1~G6

| # | 점검 | 기록 |
|---|---|---|
| G1 | 저장소·브랜치·커밋·작업 트리 | `/Users/jaejinu/Developer/aismall`, 브랜치 `docs/project-status-review-20261013`(origin과 동일), HEAD `754db21`. 작업 트리에 **미커밋 변경 있음**(다른 에이전트 Codex의 UI 작업): 수정 12개(`docs/PROJECT_STATUS.md`, `docs/SCREEN_COMPLETENESS_REVIEW.md`, `docs/WORKSPACE_DESIGN.md`, `docs/reference/work-log.md`, `scripts/test-db.mjs`, `src/app/workspace/[tenantId]/page.tsx`, `.../team/page.tsx`, `src/app/workspace/member-actions.ts`, `src/app/workspace/member/page.tsx`, `src/app/workspace/page.tsx`, `src/components/workspace/member-booking-view.tsx`, `workspace-frame.tsx`), 미추적 10개(`docs/qa/`, `src/app/workspace/{error,loading,not-found}.tsx`, `src/components/workspace/{load-failure,member-waitlist,workspace-directory}.tsx`, `member-booking-view.module.css`, `workspace-theme.module.css`, `tests/persona-acceptance.test.ts`). 이 run은 제품·설정·테스트 코드를 수정하지 않고 `docs/qa/run-20261021-02-*`와 `docs/qa/evidence/run-20261021-02/`만 써요. 서비스 계층 검증은 작업 트리 상태(미커밋 포함)의 `src/server/**`와 `db/migrations/0001~0024`를 대상으로 해요. |
| G2 | 참조 문서 접근 | 16:18~16:20 KST 확인. ① Baalda `Projects/AI Small Business OS/Decisions.md`(docId `f157c113-…`, revision `dbb13fe4…`): D-01~D-20 읽음. **D-20은 "사용자 확인 전"이라 확정 결정으로 쓰지 않음.** ② 기획서 v4.0(manyfast MCP): **503 "서비스 점검 중" 접속 불가** → `docs/PROJECT_STATUS.md` 6장 '꼭 지키는 결정'과 `docs/reference/decisions-D01-D15.md`로 대체. ③ `docs/PROJECT_STATUS.md`(2026-10-19 갱신, 작업 트리 수정본) 읽음. ④ `docs/MEMBER_BOOKINGS.md`(10/19), `docs/MANUAL_BOOKINGS.md`(10/15), `docs/AUTH_ONBOARDING.md`, `docs/SCREEN_COMPLETENESS_REVIEW.md`, `docs/NOTIFICATION_OUTBOX.md`, `docs/reference/screens.md`, `README.md`, `.env.example`, `db/migrations/0001~0024` 접근 가능. `docs/qa/2026-10-21-acceptance-report.md`·`tests/persona-acceptance.test.ts`는 다른 에이전트 산출물로 데이터 구성 참고만 하고 판정은 복사하지 않음. |
| G3 | DB가 테스트 전용인지 ref 확인 | **프로덕션 DB 없음**(공개 사이트 https://aismall.vercel.app 는 정적 샘플 데모). `.env.local`의 `DATABASE_URL`/`SUPABASE_URL`에 서울 개발 프로젝트 ref `ivqvqmdeqgupqezbycqu` 확인(읽기 전용 트랜잭션 `BEGIN READ ONLY … ROLLBACK`으로 접속만 확인: `current_user=aismall_runtime`, DB `postgres`). 이 DB는 사용자의 개발 데이터가 있어 **쓰기 금지**. 동작·쓰기 검증은 임시 Docker PostgreSQL 17 컨테이너 `aismall-qa-run02`(127.0.0.1:60713, tmpfs)에서 `db/local/init.sql` → `scripts/migrate.mjs`의 `migrate()`로 0001~0024 전부 적용(24개 확인) 후 runtime 역할 `aismall_runtime`로 실행. 종료 시 컨테이너 제거. |
| G4 | 실행 수단 | 가능: 서비스 계층 직접 호출(`node --conditions=react-server --import tsx`, 가짜 `SessionProvider`·`app.users` 직접 삽입, 회원은 `inviteCustomer`→`acceptCustomer`), DB 조회(admin 역할로 감사·outbox 확인), 헤드리스 Chrome 스크린샷(데스크톱 1440·모바일 500×900), curl 상태 코드. 불가: Supabase 로그인이 필요한 `/workspace/*` 브라우저 조작(계정 비밀번호 미제공 → **Blocked-환경**), 모바일 실기기(Instagram 인앱·iOS Safari·VoiceOver), 네트워크 스로틀(실기기 없음; 브라우저 흐름 자체가 Blocked), 시계 고정(앱 기능 없음 → 상대 시각 데이터). 로컬 프로덕션 서버는 기존 `.next`(BUILD_ID `pfpGVE_y8V2plfQX-yzt5`, 16:15 빌드)를 `npx next start -p 3302`로 띄움(빌드 재실행 안 함). |
| G5 | 외부 발송 | 푸시·문자·메일·결제 어느 것도 연결돼 있지 않음. 알림은 `app_private.booking_outbox` 적재까지만이고 워커·공급자 비활성(파일럿 설정 없음). 샌드박스 수신함 없음 → 발송 횟수는 outbox 행 수로 대체 확인. 긴급 중지 수단 불필요(발송 경로 없음). |
| G6 | 접근 불가 범위 사전 Blocked | (a) 인증 필요 브라우저 흐름(`/workspace`, `/workspace/member`, 지점 예약 운영 화면) → Blocked-환경. (b) 실기기 전용(Instagram 인앱·VoiceOver·푸시 진입·잠금화면) → Blocked-환경. (c) 미구현 영역(아래 §2-2) → Blocked-범위 밖/미구현. (d) manyfast 기획서 전용 정책 → 대체 문서로 판정, 대체 불가 시 Blocked-요구사항 미정. |

**게이트 결과: 부분 통과.** 서비스 계층·DB·공개 화면 범위만 진행하고, 보고 첫 줄에 범위를 명시해요.

### 환경 메모 (제품 이슈 아님)

- `R2-E01` 포트 3302에는 이 run 시작 전부터 **지난 금요일에 띄워진 오래된 `next-server`(PID 55065, 이전 빌드)**가 남아 있었고, 이 run의 `npx next start -p 3302` 요청은 그 오래된 인스턴스가 받았어요. 그래서 3302에서만 `/_next/static/chunks/*.css` 404, `/admin/bookings`·`/member/notices/waitlist` 500이 났고, 같은 `.next`(BUILD_ID `pfpGVE_y8V2plfQX-yzt5`)를 쓰는 다른 run의 인스턴스(3301/3303)와 공개 배포 https://aismall.vercel.app 는 같은 경로가 200이에요. **제품 결함으로 집계하지 않았어요.** 공개 화면 스크린샷 증거(`evidence/run-20261021-02/env-*.png`)는 3301 인스턴스에서 읽기 전용 GET으로 캡처했어요. 종료 시 오래된 PID 55065와 이 run의 인스턴스를 모두 내렸어요(3302 리스너 0 확인).
- 비로그인으로 `/workspace`·`/workspace/member` GET 시 200(스트리밍 셸 "업무 화면을 준비하고 있어요…")이 먼저 내려오고 이후 로그인으로 이동해요. AUTH_ONBOARDING의 "조직 경로 307 → 로그인"과 응답 코드는 다르지만 비인가 데이터 노출은 없었고(본문에 조직·지점 데이터 없음) 인증 흐름은 Run 1·브라우저 범위라 여기서는 기록만 해요.

## 2. 사전 준비

### 2-1. 참조 우선순위 (실제 적용)

1. Decisions.md D-01~D-19 (D-20 제외)
2. (기획서 v4.0 접속 불가) → `docs/PROJECT_STATUS.md` 6장 + `docs/reference/decisions-D01-D15.md`
3. `docs/PROJECT_STATUS.md` 2·3장, `docs/MEMBER_BOOKINGS.md`, `docs/MANUAL_BOOKINGS.md`, `docs/NOTIFICATION_OUTBOX.md`
4. README, `.env.example`, `db/migrations/*.sql`

### 2-2. 이번 릴리스 범위 (PROJECT_STATUS 2·3장 기준)

| 영역 | 상태 | Run 2 처리 |
|---|---|---|
| 조직/지점/직원(초대·배정·회수), 로그인(이메일·비밀번호, 사전 등록 계정) | 구현됨 | 인증 브라우저 흐름은 Blocked-환경, 서비스 계층은 검증 |
| 고객·프로그램·회차 등록(멱등 키), 수동 예약 확정/변경/취소/출석 | 구현됨 | 서비스 계층 검증 |
| 회원 연결(일회용 코드·이메일 일치), 회원 신청/철회, 관리자 승인/거절, 프로그램별 자동 확정, 신청 마감 24h/2h | 구현됨 | 서비스 계층 검증 |
| 회원 직접 취소(24h 마감)·같은 프로그램 회차 변경(24h) | 구현됨 | 서비스 계층 검증 |
| 회원 대기열(0022: 꽉 찬 회차만, 순번, 동의, 자동 확정 3h 전, 1h 취소 예외)·자리 안내 적재(0023) | 구현됨(회원 UI는 Codex 작업 중 · 미커밋) | 서비스 계층 검증, UI는 Blocked-환경 |
| 알림 outbox(적재·워커·재처리·수신 동의·억제·해제 0024) | 구현됨, 실제 발송 없음 | 적재 행 수만 확인 |
| 비회원 예약(조회 토큰), 공개 문의 실제 접수, 서비스 메뉴·가격·소요시간, 담당자 배정·충돌, 영업시간·휴무·버퍼·예약 가능 기간, 전화번호 기반 고객 매칭·정규화, 고객 내부 메모, 후기, 결제·환불, 노쇼 정책·플래그·자동화, 참석 확인 응답('못 가요' 예외 취소), 관리자 알림, 재알림 요청, 회원 가입(카카오·전화), AI 제안/승인, 글로벌 검색, 데이터 이전 | **미구현**(1차 정적 데모 화면만 존재) | Blocked-범위 밖/미구현 사전 등록 |
| 노쇼 반복 제한·오버부킹·예약 수 제한 | D-05로 **v1 제외 확정** | 해당 시나리오는 "제한 없음"이 기대 결과 |

### 2-3. 상태 머신 (문서에서 추출)

| 대상 | 상태 | 허용 전이 | 근거 |
|---|---|---|---|
| 회원 신청 `member_requests` | pending → approved / rejected / withdrawn | 승인 시 예약 생성과 원자적. 자동 확정 프로그램은 신청 즉시 approved+confirmed. 철회·승인 경합은 한쪽만 | MEMBER_BOOKINGS '사용 순서', '프로그램별 자동 확정' |
| 예약 `bookings` | confirmed → cancelled(사유 필수, 24h 전) ; confirmed → confirmed(회차 이동, 24h 전, 같은 프로그램, 버전 +1) | 취소된 예약 재활성화 없음. 원래 요청 키 재전송은 기존 ID 반환·부활 없음 | MANUAL_BOOKINGS '변경의 안전성', 6장 |
| 이용 결과 `attendance` | unrecorded ↔ attended / no_show (정정 가능, 사유) | 예약 상태와 독립. 시작 전 출석·종료 전 노쇼·취소 예약 기록 거부. 시간이 지나도 자동 출석 없음 | MANUAL_BOOKINGS 7, 6장 '시간이 지났다고 출석이 되는 건 아니에요' |
| 대기 `waitlist_entries` | waiting → confirmed(자동 확정) / left(회원 취소) / closed(이미 예약 보유) | 꽉 찬 회차만 신청, 순번은 신청 시각, 취소 후 재신청은 맨 뒤 | D-04·D-18·D-19, MEMBER_BOOKINGS '회원 대기열' |
| 취소 마감 예외 | 자동 확정(대기) 예약은 확정 후 1h 내 취소 가능 | 회차 변경은 예외 없음 | D-04·D-18 |
| 미정 전이 | 관리자 변경 vs 회원 취소 동시 → "한쪽만 성공"(문서) 우선순위 미정. 관리자 확인형 프로그램의 회원 회차 변경 재승인 여부: D-02(재승인) vs MEMBER_BOOKINGS(재승인 없음) **충돌** → U12에서 기획불일치로 기록 | — |

### 2-4. 테스트 환경

| 항목 | 값 |
|---|---|
| 대상 환경 | 로컬 작업 트리. 서비스 계층 = Docker PostgreSQL 17(`aismall-qa-run02`), 공개 화면 = `npx next start -p 3302`(기존 `.next`) |
| DB | 임시 Docker(쓰기), 서울 개발 `ivqvqmdeqgupqezbycqu`(읽기 전용 접속 확인만) |
| 시간대/시계 | Asia/Seoul, 실제 시계 + 상대 시각 데이터(`now()+N시간`) |
| 기기 구분 | `API/DB(서비스 계층)` 또는 `데스크톱 Chrome 헤드리스(모바일 500×900 폭)`. 실기기 없음 |

### 2-5. 시드 데이터 (실제 구성 — §2-5 명세는 미구현 영역이 많아 구현 범위로 치환)

| 명세 항목 | 실제 치환 |
|---|---|
| 테넌트 A 네일샵 / B 헤어살롱 | 그룹별 독립 조직 `QA-R2-G1`·`QA-R2-G2`·`QA-R2-G3`(각 1지점) + 격리 확인용 타 조직 `QA-R2-X` |
| 서비스 메뉴·담당자·영업시간 | 미구현 → 프로그램(관리자 확인형 `manual` / 자동 확정 `auto`) + 회차(정원 1~3, `now()+N시간`) |
| 고객·예약 | 페르소나별 고객 1명(동명이인 U10은 2명) + 회원 연결, 시나리오별 전용 회차 |
| 경계 데이터 | 24h/2h 마감 경계(±5분), 자정 넘김 회차(KST 23:30+90분) |
| 노쇼 이력 | U07 고객에 종료된 회차 노쇼 2건을 `recordAttendance`로 생성 |
| 복원 | 컨테이너 tmpfs → run 종료 시 삭제. 시나리오 간 데이터는 별칭으로 분리 |

### 2-6. 계정표 (시크릿 없음)

| 별칭 | 역할 | 조직 | 인증 방식 |
|---|---|---|---|
| OWNER-G1/G2/G3 | 최고관리자(첫 조직 생성자) | 각 그룹 조직 | 가짜 `SessionProvider`(검증된 세션 대역), `app.users` 직접 삽입 |
| STAFF-G1 | 직원(branch_staff) | G1 | 동일 |
| U01~U15 | 회원(고객 연결) | 그룹 조직 | `inviteCustomer`→`acceptCustomer`, 이메일 `uNN@example.test` |
| OWNER-X | 타 조직 최고관리자 | QA-R2-X | 동일 |
| 실제 Supabase 계정 | — | — | **미사용**(비밀번호 미제공) |
