# run-20261021-03 사전 점검 (Run 3: U16~U25 + F21 디자인 + F22 개인정보)

- 실행 ID: run-20261021-03 · 수행 주체: Claude(독립 QA 세션, 제품 코드 작성 이력 없음) · 시작 2026-10-21 16:18 KST
- 담당 범위: 사용자 그룹 ④ 문의·소통(U16~U20), ⑤ 엣지·보안·접근성(U21~U25), F21 디자인, F22 개인정보. 필수 M·AI·교차 X는 다른 run 담당이라 실행하지 않고 연관 ID만 적어요.

## 게이트 결과

| # | 점검 | 결과 |
|---|---|---|
| G1 | 저장소·브랜치·커밋·작업 트리 | `/Users/jaejinu/Developer/aismall`, 브랜치 `docs/project-status-review-20261013`, HEAD `754db21` (origin과 동일). 작업 트리에 다른 에이전트(Codex)의 미커밋 UI 변경 있음: 수정 12개(`docs/PROJECT_STATUS.md`, `docs/SCREEN_COMPLETENESS_REVIEW.md`, `docs/WORKSPACE_DESIGN.md`, `docs/reference/work-log.md`, `scripts/test-db.mjs`, `src/app/workspace/[tenantId]/page.tsx`, `.../team/page.tsx`, `src/app/workspace/member-actions.ts`, `.../member/page.tsx`, `src/app/workspace/page.tsx`, `src/components/workspace/member-booking-view.tsx`, `workspace-frame.tsx`), 미추적 11개(`docs/qa/`, `src/app/workspace/{error,loading,not-found}.tsx`, `src/components/workspace/{load-failure,member-waitlist,workspace-directory}.tsx`, `*.module.css` 2개, `tests/persona-acceptance.test.ts`). 이번 run은 **작업 트리 상태 그대로**(미커밋 포함) 빌드된 `.next`를 검증 대상으로 삼아요. 제품 코드·테스트·설정은 수정하지 않았어요 |
| G2 | 참조 문서 | 접근 가능(16:20 확인): `docs/PROJECT_STATUS.md`(10/19 갱신, 작업 트리 수정본), `docs/reference/decisions-D01-D15.md`, `docs/reference/screens.md`, `docs/reference/figma-ledger.json`, `docs/WORKSPACE_DESIGN.md`, `docs/SCREEN_COMPLETENESS_REVIEW.md`, `docs/MEMBER_BOOKINGS.md`, `docs/NOTIFICATION_OUTBOX.md`, `docs/MULTITENANT_ARCHITECTURE.md`, `README.md`, `.env.example`, `src/app/globals.css`, `db/migrations/0001~0024`. Baalda `Decisions.md`(docId f157c113…, revision dbb13fe4…) 읽음: D-01~D-19 확정, **D-20은 '사용자 확인 전'이라 결정으로 쓰지 않음**. **manyfast(기획서 v4.0)는 503 '서비스 점검 중'으로 접속 불가** → PROJECT_STATUS 6장 + decisions 파일로 대체. Figma MCP 읽기(`get_screenshot`) 동작 확인(21:220) |
| G3 | DB | 프로덕션 DB 없음. 공개 사이트는 정적 샘플 데모. `.env.local`의 `DATABASE_URL` 호스트 `aws-0-ap-northeast-2.pooler.supabase.com`, 사용자 문자열에 ref `ivqvqmdeqgupqezbycqu` 포함 확인. `BEGIN READ ONLY`로 접속해 `current_user=aismall_runtime`, `transaction_read_only=on` 확인 후 ROLLBACK(마이그레이션 버전 테이블은 runtime 권한 없음 42501 → 적용 상태는 PROJECT_STATUS 기록 '0022 적용'으로 대체). **이 run은 서울 DB에 커밋 쓰기 0건** — 동작·쓰기 검증은 임시 Docker PostgreSQL 17(`aismall-qa-run03`, 127.0.0.1:61120)에 `db/local/init.sql` + `scripts/migrate.mjs`로 0001~0024 적용해 수행 |
| G4 | 실행 수단 | 가능: 헤드리스 Chrome 스크린샷(공개 경로), Chrome 확장 MCP(로그인 없이 공개 경로만), 서비스 계층 직접 호출(`node --conditions=react-server --import tsx`), 로컬 DB 조회, 서울 DB SELECT, Figma 읽기. 불가: `/workspace` 이하 로그인 흐름(계정 비밀번호 미제공), 모바일 실기기, iOS VoiceOver, Instagram 인앱, 네트워크 스로틀(Chrome 확장에 기능 없음), 고정 시계(앱 미지원 → 상대 시각 데이터 대체), axe 자동 점검(미설치 → DOM 정적 점검으로 대체) |
| G5 | 외부 발송 | 푸시·문자·메일·결제 어느 것도 연결돼 있지 않음. outbox 워커 기본 비활성, Resend adapter 키·발신자·허용 목록 미설정(`docs/NOTIFICATION_OUTBOX.md`). 샌드박스 수신함 없음 → 발송 횟수는 outbox 행 수로만 관찰. 긴급 중지 수단 불필요(발송 경로 없음) |
| G6 | 접근 불가 범위 → Blocked 사전 등록 | 아래 §2-2 범위표 참고 |

**게이트 판정**: 부분 통과. 공개 데모 화면·서비스 계층·정적 코드 검토로 진행하고, 로그인 필요 브라우저 흐름·실기기·실발송은 Blocked로 기록해요.

## §2-2 릴리스 범위표 (PROJECT_STATUS 2·3장 + README '현재 구현 범위' 기준)

| 영역 | 상태 | 이번 run 처리 |
|---|---|---|
| 조직/지점/직원, 로그인·온보딩(이메일+비밀번호) | 구현 | 브라우저는 Blocked-환경(계정 없음), 서비스 계층 가능 |
| 지점 수동 예약(등록·확정·변경·취소·출석), 정원 | 구현 | 서비스 계층 |
| 회원 연결·본인 신청/철회·변경/취소, 프로그램별 자동 확정 | 구현 | 서비스 계층 (U24·U25·U22·U23) |
| 회원 대기열·자리 안내 적재(0022·0023) | 구현(회원 UI는 작업 트리 미커밋) | 서비스 계층 |
| 알림 outbox·현황·재처리·webhook·억제(0012~0021, 0024) | 구현(실발송 미연결) | 서비스 계층·DB 관찰 (F22 payload) |
| 공개 문의(`/ask*`), 문의함, AI 응답·초안 | **1차 데모만(정적 샘플)** | U16·U18 → Blocked-범위 밖/미구현. 데모 화면의 고지 문구(D-11)는 별도 '데모 화면 확인'으로 기록 |
| 콜백 요청·태스크 | 미구현(데모에도 전화 요청 태스크 화면 없음) | U17 → Blocked-범위 밖/미구현 |
| 민원 접수·상태 추적·알림 | 미구현 | U19 → Blocked-범위 밖/미구현 |
| 영어·다국어 | 미지원 | U20 → Blocked-범위 밖/미구현 |
| 후기·결제·환불 | 미구현 | 해당 페르소나 없음(Run 2) |
| 비회원 조회 토큰·레이트 리밋(`/ask/status`, `/ask/resend`) | 데모만 | U24 토큰 만료/재사용 → Blocked-범위 밖/미구현 |
| 민감 메모 접근 로그, 고객 데이터 내보내기, 삭제·탈퇴 처리 | 데모만(`/admin/settings/audit`, `/member/me`) | F22 → Blocked-범위 밖/미구현 |
| 푸시 잠금화면 | 데모만(`/mobile/push`) | F22 잠금화면 → 데모 화면 확인 + Blocked-환경 |
| AI 제안·승인·실행 | 데모만 | 다른 run(F08) |

## §2-3 상태 머신 (문서에서 추출, 이번 run 관련분)

예약: `(회원 신청 pending) → 승인 approved → bookings.confirmed` / `pending → 철회 withdrawn` / `pending → 거절 rejected` / `confirmed → cancelled`(회원: 24시간 전까지, 자동 확정 대기 예약은 확정 후 1시간 예외) / `confirmed → confirmed(다른 회차)`(회원: 같은 프로그램·양쪽 24시간 전) / 출석 `미확인 → 출석|노쇼`(예약 상태와 별개). 취소 예약 재활성화 없음. 대기: `waiting → left | promoted(자동 확정) | closed`. 변경·취소 동시 발생 우선순위는 미정 → 불변 조건(한쪽만 성공, 버전 증가 1)만 봐요.
불변 조건: 좌석 이중 점유 없음, 같은 요청 키 재전송은 같은 결과, outbox 유일 키(조직·지점·예약·버전)로 알림 중복 없음, payload에 이름·연락처 없음.

## 계정표 (부록 A)
시크릿 없음. 실제 Supabase 계정은 이 run에서 쓰지 않았어요. 로컬 Docker DB에는 `app.users`에 합성 사용자(UUID)를 넣고 `SessionProvider` 스텁으로 검증된 세션을 흉내 냈어요(기존 `tests/*.test.ts`와 같은 방식). 별칭: QA-OWNER(사업장 오너), QA-U23(악성 입력 회원), QA-U24A/QA-U24B(사칭·피해자 회원), QA-U25A/QA-U25B(동시 신청 회원), QA-STAFF(일반 직원).
