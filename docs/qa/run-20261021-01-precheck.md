# run-20261021-01 사전 점검 (§1 게이트 · §2 사전 준비)

- 실행 ID: `run-20261021-01` (Run 1: 관리자 A1~A5 + 필수 M-01~M-18 + AI-01~AI-08 + 교차 X-01~X-08)
- 수행 주체: Claude(QA 리드, 독립 검수 세션 — 제품 코드 작성 이력 없음)
- 점검 시각: 2026-10-21 16:18~16:30 KST
- 게이트 결론: **부분 통과.** 서비스 계층(API/DB)과 공개 경로 브라우저 검증은 가능하고, 로그인이 필요한 브라우저 흐름·외부 발송·실기기·AI는 불가예요. 가능한 영역만 진행해요.

## G1 저장소

| 항목 | 값 |
| --- | --- |
| 경로 | `/Users/jaejinu/Developer/aismall` |
| 브랜치 | `docs/project-status-review-20261013` (origin과 동일) |
| HEAD | `754db21cdbd3b1c9be0148f568de7146f23a5ce3` — "발송 차단 해제(0024)" |
| 작업 트리 | **미커밋 변경 있음**(다른 에이전트 Codex의 UI 작업). 수정 12개: `docs/PROJECT_STATUS.md`, `docs/SCREEN_COMPLETENESS_REVIEW.md`, `docs/WORKSPACE_DESIGN.md`, `docs/reference/work-log.md`, `scripts/test-db.mjs`, `src/app/workspace/[tenantId]/page.tsx`, `src/app/workspace/[tenantId]/team/page.tsx`, `src/app/workspace/member-actions.ts`, `src/app/workspace/member/page.tsx`, `src/app/workspace/page.tsx`, `src/components/workspace/member-booking-view.tsx`, `src/components/workspace/workspace-frame.tsx`. 미추적 9개: `docs/qa/`, `src/app/workspace/{error,loading,not-found}.tsx`, `src/components/workspace/{load-failure,member-waitlist,workspace-directory}.tsx`, `member-booking-view.module.css`, `workspace-theme.module.css`, `tests/persona-acceptance.test.ts` |
| 검수 대상 | HEAD `754db21` + 위 미커밋 작업 트리(프로덕션 빌드 `.next` BUILD_ID `pfpGVE_y8V2plfQX-yzt5`는 이 작업 트리로 빌드된 상태를 그대로 사용, 재빌드 안 함) |
| 이 run이 쓰는 파일 | `docs/qa/run-20261021-01-*.md`, `docs/qa/evidence/run-20261021-01/`만. 제품 코드·설정·테스트 코드·`qa-verification-prompt.md` 프론트매터·`PROJECT_STATUS.md`는 건드리지 않음 |

## G2 참조 문서

| 우선 | 문서 | 접근 | 버전/기준 | 확인 시각 |
| --- | --- | --- | --- | --- |
| 1 | Baalda `Projects/AI Small Business OS/Decisions.md` (docId `f157c113-…`) | 가능(`mcp__context__read_note`) | D-01~D-19 확정, **D-20은 '사용자 확인 전'이라 결정으로 취급하지 않음** | 16:19 |
| 2 | 기획서 v4.0 (manyfast) | **불가** — MCP 503 "서비스 점검 중" | 대체: `docs/PROJECT_STATUS.md` 6장 '꼭 지키는 결정' + `docs/reference/decisions-D01-D15.md` | 16:18 |
| 3 | `docs/PROJECT_STATUS.md` | 가능 | 마지막 갱신 2026-10-19(작업 트리 미커밋 수정본) | 16:18 |
| 4 | `README.md`, `.env.example`, `db/migrations/0001~0024` | 가능 | 마이그레이션 24개 | 16:18 |
| 4 | `docs/MULTITENANT_ARCHITECTURE.md`, `AUTH_ONBOARDING.md`, `TEAM_MANAGEMENT.md`, `MANUAL_BOOKINGS.md`, `MEMBER_BOOKINGS.md`, `NOTIFICATION_OUTBOX.md`, `WORKSPACE_DESIGN.md`, `SCREEN_COMPLETENESS_REVIEW.md`, `SAAS_READINESS_REVIEW.md` | 가능 | 작업 트리 기준 | 16:19 |
| 참고 | `docs/qa/2026-10-21-acceptance-report.md`, `tests/persona-acceptance.test.ts` | 가능 | 다른 에이전트 산출물. 데이터 구성 아이디어만 참고, 판정은 복사하지 않음. 이 프롬프트의 이전 run이 아니라 **회귀 기준선 없음** | 16:19 |

## G3 DB

| 항목 | 값 |
| --- | --- |
| 프로덕션 DB | **없음.** 공개 사이트 https://aismall.vercel.app 는 정적 샘플 데이터 데모(1차) |
| `.env.local`의 Supabase | `SUPABASE_URL=https://ivqvqmdeqgupqezbycqu.supabase.co` → **ref `ivqvqmdeqgupqezbycqu`(서울 개발 프로젝트)로 확인.** 사용자의 개발 데이터가 있어 **읽기 전용 트랜잭션(BEGIN READ ONLY → ROLLBACK)만** 사용. 증거 `evidence/run-20261021-01/G3-seoul-readonly.txt`(current_user `aismall_runtime`, PostgreSQL 17.11, `transaction_read_only=on`, 컨텍스트 없는 조회 0행, `app_private` 직접 접근 42501) |
| 쓰기·동작 검증 DB | 임시 Docker PostgreSQL 17 컨테이너 `aismall-qa-run-20261021-01`(127.0.0.1:60762, tmpfs). `db/local/init.sql` → `scripts/migrate.mjs`의 `migrate()`로 0001~0024 적용. runtime URL은 `aismall_runtime` 역할, 관측용은 `postgres`(마이그레이션 소유자) |
| 결론 | 테스트 전용 DB(임시 컨테이너)에서만 쓰기. 서울 DB에 커밋되는 쓰기 0건 |

## G4 실행 수단

| 수단 | 가능 여부 | 비고 |
| --- | --- | --- |
| 브라우저(헤드리스 Chrome 스크린샷) | 가능(공개 경로만) | `npx next start -p 3301`로 기존 프로덕션 빌드 기동. `/`, `/login`, `/admin/*`, `/mobile/*`, `/member/*`, `/ask`는 200. 증거 `G4-public-routes.txt` |
| 브라우저(로그인 필요 `/workspace/*`) | **불가** | Supabase 실제 계정 비밀번호 미제공. 어떤 계정으로도 로그인하지 않음 → `Blocked-환경` |
| Chrome 확장 MCP | 사용 안 함 | 로그인 불가라 이점 없음 |
| API 호출(서비스 계층) | 가능 | `node --conditions=react-server --import tsx`로 `src/server/services/*`, `src/server/notifications/*`를 직접 호출. 가짜 `SessionProvider`(검증된 세션 대역) + `app.users` 직접 삽입. **기기 구분은 `API/DB(서비스 계층)`로 기록하고 브라우저 Pass로 바꾸지 않음** |
| DB 조회 | 가능 | 임시 DB는 runtime/관리자 모두, 서울 DB는 읽기 전용 |
| 로그 조회 | 가능 | `next start` stdout, DB 감사 이벤트(`app.audit_events`), outbox(`app_private.booking_outbox`) |
| 모바일 실기기 | **불가** | iPhone Safari·Android Chrome·Instagram 인앱·VoiceOver → Blocked-환경 |
| 네트워크 스로틀 | 불가(헤드리스 스크린샷만) | Blocked-환경 |
| 시계 고정 | **불가** | 앱에 고정 시계 기능 없음. 실제 시계 + **상대 시각 데이터**(now+72h 등)로 대체하고 시나리오마다 명시 |

비로그인 상태의 `/workspace`는 200으로 셸을 먼저 흘려보내고 `<meta http-equiv="refresh" content="1;url=/login">` + `NEXT_REDIRECT`로 1초 뒤 `/login`으로 이동해요(`G4-workspace-noauth-body.txt`). AUTH_ONBOARDING의 "307 → 로그인"과 달라 시나리오 로그의 이슈로 적었어요.

## G5 외부 발송

| 항목 | 값 |
| --- | --- |
| 메일·문자·푸시·결제 | **아무것도 연결돼 있지 않음.** Resend adapter 코드는 있으나 키·발신자·워커 로그인 없음, `NOTIFICATION_WORKER_ENABLED` 미설정, 워커 스케줄 없음 |
| 샌드박스 수신함 | 없음. 발송 수 검증은 `app_private.booking_outbox` 적재 건수와 `runNotificationBatch`의 **가짜 transport**(메모리 기록)로 대체하고 그렇게 표기 |
| 발송 상한·긴급 중지 | 해당 없음(발송 자체 비활성). 파일럿 CLI는 `--execute` + `ENABLED=true` 이중 조건·기본 1건 |
| webhook | `POST /api/webhooks/resend` 기본 비활성 → 503 확인(`G4-public-routes.txt`) |

## G6 접근 불가·범위 밖 사전 등록

| 영역 | 유형 | 등록 시나리오 |
| --- | --- | --- |
| 비회원 자가 예약·조회 토큰·재알림 | Blocked-범위 밖/미구현 (공개 `/ask`는 샘플 데모) | M-01, M-17 일부, U01~U05 계열 |
| 담당자(강사) 배정·충돌 | Blocked-범위 밖 | M-02 일부, F07 |
| 관리자 알림(인앱·푸시) | Blocked-범위 밖 | M-03 일부, X-08 |
| 고객 전화번호·정규화·매칭 | Blocked-범위 밖 (고객은 이름만 저장) | M-06 |
| 매출·분석·대시보드 | Blocked-범위 밖 | M-11 일부, F12 |
| AI 제안·승인·실행·문의 AI·프롬프트 인젝션 | Blocked-범위 밖 (승인함은 샘플 데모) | M-13, M-14, M-15, AI-01~AI-08, X-02 |
| 자동화 규칙·연동앱·태스크 | Blocked-범위 밖 | AI-05, AI-07, F11, F13, F14 |
| 데이터 임포트·동명이인 병합 UX | Blocked-범위 밖 | X-06, F16 |
| 회원가입·비밀번호 재설정 UI | Blocked-범위 밖 (SCREEN_COMPLETENESS P0) | M-18 일부, A4-01 |
| 고객 내부 메모 | Blocked-범위 밖 | A3-04, F05 일부 |
| 로그인 필요 브라우저 화면(관리자·회원 운영 화면, 빈/로딩/에러 상태, XSS 재표시) | Blocked-환경 | M-08 URL 부분, M-16 화면 부분, A4-04, X-07 로그인 부분 |
| 실기기·푸시·VoiceOver·인앱 브라우저 | Blocked-환경 | X-08, A1 실기기 |

## §2-2 이번 릴리스 범위 (PROJECT_STATUS 2026-10-19 + README 기준)

| 영역 | 상태 | 근거 |
| --- | --- | --- |
| 조직·지점·RLS·소속 검사 | 구현됨 | 0001, MULTITENANT §6·§9 |
| 로그인(사전 등록 계정)·내부 사용자 매핑·첫 조직/지점 생성·진입 분기 | 구현됨 | 0002, AUTH_ONBOARDING |
| 회원가입·메일 확인·비밀번호 복구·초대 메일 발송 | 미구현 | AUTH_ONBOARDING '다음 작업', SCREEN_COMPLETENESS P0 |
| 직원 코드 초대·수락·지점/역할 배정·회수(활성 지점 1곳) | 구현됨 | 0003, TEAM_MANAGEMENT |
| 복직·다중 지점 배정·최고관리자 이전 | 미구현 | TEAM_MANAGEMENT |
| 고객(이름만)·프로그램·회차 등록, 등록 재시도 멱등 | 구현됨 | 0004, 0011 |
| 수동 예약 확정·변경·취소·출석/정정·검색·50건 페이지 | 구현됨 | 0004~0006 |
| 회원 연결 코드·본인 신청/철회·관리자 승인/거절·프로그램별 자동 확정·회원 직접 변경/취소(24h) | 구현됨 | 0007~0010 |
| 회원 대기열(순번·동의·자동 확정 3h·1h 취소 예외)·자리 안내 적재 | 구현됨(DB·서비스·액션). 회원 UI는 작업 트리에서 연결 중(미커밋) | 0022·0023, D-18·D-19 |
| 알림 outbox·워커·발송 판정·재처리·receipt/webhook·반송 억제 | 구현됨, **실발송 비활성** | 0012~0021 |
| 발송 차단 해제 | 구현됨(0024) — 근거 결정 D-20은 **사용자 확인 전** | 0024 |
| 참석 확인 응답·휴강·취소 마감 예외(참석 확인) | 미구현 | MANUAL_BOOKINGS |
| AI 제안·승인함·자동 실행·Guardrail·Shadow Mode | 미구현(샘플 데모만) | PROJECT_STATUS 2장 "AI는 남아 있어요" |
| 공개 문의(비회원)·문의 상태·AI 응대 | 미구현(샘플 데모 `/ask`) | README |
| 결제·이용권·플랜 | v1 범위 밖 | 6장, D-15 |
| 푸시·문자·카카오 | 미구현 | G5 |
| 매출·분석·태스크·연동앱·자동화·글로벌 검색·임포트 | 미구현 | README '아직 필요한 것' |

## §2-3 상태 머신 (문서에서 추출)

**예약(`app.bookings`)** — MANUAL_BOOKINGS·MEMBER_BOOKINGS

| 현재 | 전이 | 다음 | 조건 |
| --- | --- | --- | --- |
| (없음) | 관리자 확정 / 자동 확정 신청 / 관리자 승인 / 대기 자동 확정 | `confirmed` | 정원 잠금 후 확정 수 < 정원, 같은 고객 같은 회차 활성 예약 1건만, 시작 전 |
| `confirmed` | 회차 변경(관리자·회원) | `confirmed`(session_id 변경, version+1) | 원본·대상 모두 시작 24h 초과, 같은 프로그램, 대상 정원 여유, 사유 필수. 회원 변경은 신청 열린 회차만 |
| `confirmed` | 취소(관리자·회원) | `cancelled` | 시작 24h 전, 사유 필수, 기대 버전 일치. 예외: 대기 자동 확정 후 1시간 안(D-04·D-18) |
| `cancelled` | 원래 확정 요청 재전송 | `cancelled`(부활 없음) | 멱등 |
| 출석(`attendance`) | 미기록 → 출석(시작 후) / 노쇼(종료 후) / 정정 | 예약 상태와 독립 | 취소 예약은 기록 불가, 자동 출석 처리 없음 |
| 미정 | 변경과 취소 동시 | — | **Blocked-요구사항 미정**: 우선순위 정책 없음. 불변 조건만 검증(한쪽만 성공, 좌석 이중 점유 없음) |

**회원 신청(`app.member_requests`)**: `pending` → `approved`(예약 생성) / `rejected`(사유) / `withdrawn`(본인). 관리자 확인형은 자리를 잡지 않음(D-01·MEMBER_BOOKINGS). 자동 확정형은 생성 즉시 `approved`+예약. 회차 이동 시 다시 승인 대기(D-02)는 관리자 확인형의 **신규 신청** 기준이고, 확정 예약의 회원 직접 변경은 재승인 없음(MEMBER_BOOKINGS) → 문서 간 긴장 있음(기획불일치 후보, 시나리오 로그 참고).

**대기(`app.waitlist_entries`)**: `waiting` → `confirmed`(자동 확정: 프로그램 설정 AND 회원 동의 AND 시작 3h 초과, 동의자 중 선착순) / `left`(본인 취소) / `closed`(이미 예약 있음 등). 자리 안내는 같은 대기 건에 1시간 1회(D-19).

**알림 outbox**: `pending` → `processing`(lease 60s) → `delivered`(공급자 접수) / `pending`(일시 실패 30·60·120·240s 재시도, 최대 5회) / `dead`(최종). `dead` → 수동 재처리(24h 이내·시작 전·현재 버전·최대 3회, 대기 안내는 불가).

**AI 제안·승인·실행**: 문서상 정책(D-03·D-06~D-08)은 있으나 **구현 없음** → 전부 Blocked-범위 밖.

## §2-4 테스트 환경

| 항목 | 값 |
| --- | --- |
| 대상 환경 | 로컬 프로덕션 빌드(`npx next start -p 3301`) + 임시 Docker PostgreSQL 17 |
| DB ref | 임시 컨테이너(서울 ref `ivqvqmdeqgupqezbycqu`는 읽기 전용 확인만) |
| 시간대 | Asia/Seoul(실행 호스트), 저장은 timestamptz |
| 시계 | 실제 시계 + 상대 시각 데이터(now+2h, now+72h 등). 고정 시계 불가 |
| 기준 시각 | 2026-10-21 16:30 KST 전후(각 시나리오에 실행 시각 기록) |
| 기기 구분 | `API/DB(서비스 계층)` 기본. 공개 화면만 `데스크톱 Chrome(헤드리스 1440×1000)` / `데스크톱 Chrome 모바일 에뮬레이션(헤드리스 500×900, 중앙 430px 확인)` |

## §2-5 시드 데이터 (실제 구현 범위로 축소)

| 항목 | A 네일샵 | B 헤어살롱 | C (A4 생성) |
| --- | --- | --- | --- |
| 조직 | `QA A 네일샵`(지점 `본점`) | `QA B 헤어살롱`(지점 `본점`) | `QA C 신규`(지점 `1호점`) |
| 계정 | A1 최고관리자 | A2 최고관리자, A5 사업장 오너, A3 매니저, S1·S2 직원, S3 직원(회수 예정) | A4 최고관리자 |
| 서비스 메뉴·가격·담당자·영업시간 | **없음(미구현)** → 프로그램 `젤네일`·`케어` 로 대체 | 프로그램 `커트(자동 확정)`·`펌(관리자 확인)`·`염색(대기 자동 확정 켬)` | 프로그램 1개 |
| 고객 | 3명 + 회원 연결 1명(UA1) | 동명이인 `신하은`×2(서로 다른 계정 연결), U06·U11·U12·U13·U14·U23·U24·U25a·U25b | 1명 |
| 회차 | now+72h 정원 1~3 | now+72h(일반), now+2h(24h 마감 검증), now+2h30m(3h 미만 자동 확정 검증) | now+72h |
| 전화번호·노쇼 이력·자동화 규칙·연동앱 | 없음(미구현) | 없음 | 없음 |

복원 규칙: 시나리오마다 새 회차·새 고객을 쓰고, 교차 시나리오(X-)만 지정 데이터를 공유해요. 임시 DB는 run 종료 시 컨테이너째 삭제돼요.

## §2-6 계정표 (시크릿 없음)

| 별칭 | 역할 | 테넌트 | 인증 방식 | 비고 |
| --- | --- | --- | --- | --- |
| A1 김서연 | 최고관리자(1인) | A | 가짜 SessionProvider(검증된 세션 대역, issuer `qa-run1`) | `app.users` 직접 삽입 |
| A2 박준호 | 최고관리자 | B | 〃 | 조직 생성자 |
| A5 정하늘 | 사업장 오너(지점) | B | 〃 | 초대 코드 수락. 조직 공동대표(2인 최고관리자)는 미구현 |
| A3 이지은 | 매니저 | B | 〃 | 초대 코드 수락 |
| S1·S2 | 직원 | B | 〃 | 초대 코드 수락 |
| S3 | 직원 → 회수 | B | 〃 | A2-04에서 회수 |
| A4 최민수 | 최고관리자 | C | 〃 | M-18에서 조직 생성 |
| U06·U10a·U10b·U11·U12·U13·U14·U23·U24·U25a·U25b·UA1 | 회원(고객 연결) | B / A | 〃 + `verifiedEmail`(`*.example.test`) | 연결 코드 수락 |

실제 Supabase Auth 계정·비밀번호·OTP·토큰은 사용하지도 기록하지도 않아요.
