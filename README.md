# 앵콜로그 (EncoreLog)

밴드 공연 정보·직관 기록 서비스 — 데이터베이스 설계_기초 텀 프로젝트 (20254020 배우진)

공연이 끝나도 앵콜처럼 다시 꺼내 보는 나의 직관 기록.
KOPIS 실제 공연 데이터 400건으로 MySQL DB를 설계·구축하고, TiDB Cloud와 Google AI Studio로 웹사이트까지 연결했다.

- 웹사이트: https://encore-band.ai.studio
- 데이터 출처: (재)예술경영지원센터 공연예술통합전산망(www.kopis.or.kr), 2026-11-27 조회
- 조회 조건: 서울 · 대중음악 · 2026년 9~12월 · 달마다 100건

## 폴더 구조

| 폴더 / 파일 | 내용 |
|---|---|
| `sql/01_schema.sql` | 데이터베이스와 표 8개 만들기, FK 7개 연결 |
| `sql/02_load.sql` | KOPIS 원본 400건 적재 → 정리(전처리) → 줄 수 검증 |
| `sql/03_queries.sql` | 분석 질문 8개 (SELECT·WHERE·ORDER BY·COUNT·GROUP BY·JOIN) |
| `sql/04_views.sql` | 대시보드·웹사이트가 읽는 VIEW 5개 |
| `sql/tidb_all.sql` | TiDB Cloud용 합본 (01 + 02 + 04) |
| `data/kopis_xml/` | KOPIS Open API에서 받은 XML 원본 (달별 4개) |
| `data/kopis_raw.csv` | XML을 표로 바꾼 원본 데이터 400행 |
| `dashboard/index.html` | VIEW 결과로 만든 대시보드 (브라우저로 열기) |
| `dashboard/dashboard_data.json` | 대시보드에 쓴 VIEW 결과 스냅샷 |
| `web/ai_studio_prompt.txt` | Google AI Studio에 넣은 웹사이트 설명(프롬프트) |
| `scripts/` | XML→CSV 변환, 적재 SQL 생성, VIEW 결과 내보내기 스크립트 |

## 실행 순서 (MySQL Workbench)

1. `01_schema.sql` 실행 → 표 8개 생성
2. `02_load.sql` 실행 → 검증 결과 kopis_raw 400 / gigs 400 / venues 133 / bands 40 / gig_bands 44 / users 2 / band_follows 9 / attendances 17, 날짜 변환 실패 0
3. `03_queries.sql` 실행 → 질문 8개 결과
4. `04_views.sql` 실행 → VIEW 5개 생성

TiDB Cloud에서는 `tidb_all.sql`을 SQL Editor에 붙여 넣고 전체 선택 후 실행한다.

## 테이블 구성: 테이블 8개 · 관계 4개 · 그룹 3개

| 그룹 | 테이블 |
|---|---|
| 기본 표 4개 | venues(공연장), gigs(공연), bands(밴드), users(회원) |
| 연결 표 3개 | gig_bands(출연), band_follows(팔로우), attendances(직관 기록) |
| 원본 1개 | kopis_raw(KOPIS 원본 보관) |

관계 4개 = venues 1:N gigs + 공연–밴드, 회원–밴드, 회원–공연 M:N 3개 (FOREIGN KEY 7개)

## 참고

- 회원·팔로우·직관 기록은 과제용 가상 데이터이다.
- DB 비밀번호와 KOPIS 인증키는 이 저장소에 없다. 웹사이트는 AI Studio의 Secrets에 따로 저장했다.
- AI 활용: 기획·SQL·대시보드 초안은 Claude, 웹사이트는 Google AI Studio(Gemini), 로고는 Gemini 이미지로 만들었고, 모든 결과는 직접 실행·검증했다.
