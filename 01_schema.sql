-- =====================================================
--  01_schema.sql  |  밴드 공연 정보·직관 기록 서비스 (band_db)
--  표 8개 = 원본 보관용 kopis_raw 1개 + 정리된 표 7개
--  데이터 출처: (재)예술경영지원센터 공연예술통합전산망(www.kopis.or.kr)
-- =====================================================

DROP DATABASE IF EXISTS band_db;               -- 처음부터 다시 만들 때
CREATE DATABASE band_db DEFAULT CHARACTER SET utf8mb4;
USE band_db;

-- ① kopis_raw : KOPIS 응답을 "받은 그대로" 보관 (모두 글자)
--    정리하다 실수해도 원본에서 다시 시작할 수 있게 따로 둔다
CREATE TABLE kopis_raw (
  raw_id       INT          NOT NULL AUTO_INCREMENT,
  query_month  CHAR(7)      NOT NULL,   -- 어느 달 조회 결과인지 (예: 2026-09)
  mt20id       VARCHAR(20)  NOT NULL,   -- KOPIS 공연 ID
  prfnm        VARCHAR(300) NOT NULL,   -- 공연명
  prfpdfrom    VARCHAR(20),             -- 시작일 "2026.09.12" (글자!)
  prfpdto      VARCHAR(20),             -- 종료일 (글자!)
  fcltynm      VARCHAR(200),            -- 공연장 이름 (뒤에 공백이 붙은 것 있음)
  poster       VARCHAR(300),
  area         VARCHAR(50),
  genrenm      VARCHAR(50),
  openrun      VARCHAR(5),
  prfstate     VARCHAR(20),             -- 공연완료/공연중/공연예정 (조회한 날 기준)
  PRIMARY KEY (raw_id)
);

-- ② venues 공연장
CREATE TABLE venues (
  venue_id    INT          NOT NULL AUTO_INCREMENT,
  venue_name  VARCHAR(200) NOT NULL,
  address     VARCHAR(200) NULL,         -- 공연 목록 API에는 없음 → 비워 둠
  capacity    INT          NULL,
  PRIMARY KEY (venue_id),
  UNIQUE INDEX uk_venue_name (venue_name)   -- 같은 공연장은 한 줄만
);

-- ③ gigs 공연 (일반 공연 + 페스티벌)
CREATE TABLE gigs (
  gig_id        INT          NOT NULL AUTO_INCREMENT,
  kopis_id      VARCHAR(20)  NULL,        -- KOPIS 공연 ID (직접 등록한 공연은 비움)
  venue_id      INT          NOT NULL,
  gig_title     VARCHAR(300) NOT NULL,
  gig_type      ENUM('공연','페스티벌') NOT NULL DEFAULT '공연',
  gig_date      DATE         NOT NULL,    -- 시작일
  end_date      DATE         NULL,        -- 종료일 (하루짜리 공연은 비움)
  start_time    TIME         NULL,
  ticket_price  INT          NULL,
  poster_url    VARCHAR(300) NULL,
  PRIMARY KEY (gig_id),
  UNIQUE INDEX uk_kopis_id (kopis_id),      -- 같은 공연을 두 번 넣지 않기
  CHECK (end_date IS NULL OR end_date >= gig_date)
);

-- ④ bands 밴드·아티스트
CREATE TABLE bands (
  band_id    INT          NOT NULL AUTO_INCREMENT,
  band_name  VARCHAR(100) NOT NULL,
  PRIMARY KEY (band_id),
  UNIQUE INDEX uk_band_name (band_name)
);

-- ⑤ gig_bands 출연 (공연 M : 밴드 N)
CREATE TABLE gig_bands (
  gig_band_id  INT     NOT NULL AUTO_INCREMENT,
  gig_id       INT     NOT NULL,
  band_id      INT     NOT NULL,
  play_order   TINYINT NULL,
  PRIMARY KEY (gig_band_id),
  UNIQUE INDEX uk_lineup (gig_id, band_id)
);

-- ⑥ users 회원
CREATE TABLE users (
  user_id     INT          NOT NULL AUTO_INCREMENT,
  email       VARCHAR(100) NOT NULL,
  password    VARCHAR(255) NOT NULL,
  nickname    VARCHAR(30)  NOT NULL,
  created_at  DATETIME     NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (user_id),
  UNIQUE INDEX email_UNIQUE (email)
);

-- ⑦ band_follows 팔로우 (회원 M : 밴드 N)
CREATE TABLE band_follows (
  follow_id    INT      NOT NULL AUTO_INCREMENT,
  user_id      INT      NOT NULL,
  band_id      INT      NOT NULL,
  followed_at  DATETIME NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (follow_id),
  UNIQUE INDEX uk_follow (user_id, band_id)
);

-- ⑧ attendances 직관 기록장 (회원 M : 공연 N) ★ 차별점
CREATE TABLE attendances (
  attendance_id  INT          NOT NULL AUTO_INCREMENT,
  user_id        INT          NOT NULL,
  gig_id         INT          NOT NULL,
  memo           VARCHAR(200) NULL,
  created_at     DATETIME     NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (attendance_id),
  UNIQUE INDEX uk_attend (user_id, gig_id)
);

-- 연결 (FK 7개)
ALTER TABLE gigs         ADD CONSTRAINT fk_gigs_venue    FOREIGN KEY (venue_id) REFERENCES venues (venue_id);
ALTER TABLE gig_bands    ADD CONSTRAINT fk_gigbands_gig  FOREIGN KEY (gig_id)   REFERENCES gigs (gig_id);
ALTER TABLE gig_bands    ADD CONSTRAINT fk_gigbands_band FOREIGN KEY (band_id)  REFERENCES bands (band_id);
ALTER TABLE band_follows ADD CONSTRAINT fk_follows_user  FOREIGN KEY (user_id)  REFERENCES users (user_id);
ALTER TABLE band_follows ADD CONSTRAINT fk_follows_band  FOREIGN KEY (band_id)  REFERENCES bands (band_id);
ALTER TABLE attendances  ADD CONSTRAINT fk_attend_user   FOREIGN KEY (user_id)  REFERENCES users (user_id);
ALTER TABLE attendances  ADD CONSTRAINT fk_attend_gig    FOREIGN KEY (gig_id)   REFERENCES gigs (gig_id);
