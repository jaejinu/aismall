# run-20261021-03 자동화 후보 10개

> 이 run에서 반복 가치가 높았던 시나리오예요. 서비스 계층 검증은 이미 `tests/*.test.ts` 패턴(임시 Docker PG + `node --test`)으로 바로 옮길 수 있고, 브라우저 항목은 Playwright E2E 대상이에요. 필수 M 연관은 다른 run과 합칠 때 우선순위를 올려요.

| 순위 | 시나리오 | 방식 | 근거/연관 |
|---|---|---|---|
| 1 | 마지막 1자리 2명 동시 자동 확정 신청 → 성공 1·예약 1·좌석 1·outbox 1 (U25-01) | node --test(서비스 계층) | M-05, X-05. 이미 유사 테스트 있음 → 응답 수·outbox 수 단언 추가 |
| 2 | 같은 요청 키 재전송(순차·동시)·취소 뒤 재전송 비부활 (U22-02) | node --test | M-04. 취소 뒤 재전송 응답 코드 단언 |
| 3 | 타인 링크/예약/신청/대기 ID 접근 전부 거부 + 스냅샷 격리 (U24-01) | node --test | M-17, M-08 |
| 4 | runtime 역할 raw SELECT 0행·app_private 접근 거부 (U24-01) | node --test | M-09 |
| 5 | 악성 입력 저장·길이 제한·재조회 문자열 무해 (U23-01) + NUL 거절(P-01 반영 후) | node --test | M-16 |
| 6 | outbox payload·이메일 본문·알림 현황에 이름/주소/토큰 없음 (F22-01) | node --test | F22. 기존 outbox 테스트에 고객명 포함 단언 추가 |
| 7 | 비로그인 `/workspace/*` → `/login` 이동, 초기 HTML에 데이터 없음 (U24-02) | Playwright | F09/F17 |
| 8 | 공개 화면 라이트/다크/430/1440 스크린샷 회귀 (F21-02·03) | Playwright 스크린샷 비교 | F21. `preferredColorScheme` 대신 `colorScheme` 에뮬레이션 |
| 9 | 토큰 하드코딩 lint(hex·팔레트·임의 px 색) (F21-01) | ESLint/`grep` CI 스텝 | DS-01~03 재발 방지 |
| 10 | DOM 접근성 스모크(`/ask`, `/login`, `/member/schedule`, 로그인 후 회원 화면): 라벨·live region·aria-pressed (U21-02) | Playwright + axe-core | A11y-1·2 |
