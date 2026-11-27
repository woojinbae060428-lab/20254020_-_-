-- =====================================================
--  04_views.sql  |  대시보드가 읽을 "정답 표" (VIEW 5개)
--  VIEW = 자주 쓰는 SELECT에 이름을 붙여 저장한 것.
--  대시보드는 표(gigs, venues…)가 아니라 VIEW를 읽는다
--  → 표 구조가 바뀌어도 VIEW만 고치면 대시보드는 그대로 쓸 수 있다.
-- =====================================================
USE band_db;

-- ① 한눈에 보는 숫자 (KPI 카드용)
CREATE OR REPLACE VIEW v_kpi AS
SELECT
  (SELECT COUNT(*) FROM gigs)                                   AS 전체_공연수,
  (SELECT COUNT(*) FROM venues)                                 AS 공연장수,
  (SELECT COUNT(*) FROM gigs
     WHERE gig_date >= CURDATE())                               AS 다가오는_공연수,
  (SELECT ROUND(SUM(CASE WHEN gig_title LIKE '%단독%' OR UPPER(gig_title) LIKE '%ONEMAN%'
                         THEN 1 ELSE 0 END) * 100 / COUNT(*), 1) FROM gigs) AS 단독_비율;

-- ② 요일별 공연 수 (Q3)
CREATE OR REPLACE VIEW v_weekday AS
SELECT d.요일번호, d.요일, COUNT(*) AS 공연수
FROM (
    SELECT DAYOFWEEK(gig_date) AS 요일번호,
           CASE DAYOFWEEK(gig_date)
             WHEN 1 THEN '일' WHEN 2 THEN '월' WHEN 3 THEN '화' WHEN 4 THEN '수'
             WHEN 5 THEN '목' WHEN 6 THEN '금' ELSE '토' END AS 요일
    FROM gigs
) d
GROUP BY d.요일번호, d.요일;

-- ③ 공연장별 공연 수 + 회원별로 가 본 횟수 (Q2 + Q7 + Q8을 한 표로)
CREATE OR REPLACE VIEW v_venue_visits AS
SELECT u.nickname      AS 회원,
       v.venue_name    AS 공연장,
       gc.공연수,
       COUNT(a.attendance_id) AS 간_횟수
FROM venues v
JOIN (SELECT venue_id, COUNT(*) AS 공연수 FROM gigs GROUP BY venue_id) gc
     ON gc.venue_id = v.venue_id
CROSS JOIN users u                                  -- 회원 × 공연장 모든 조합
LEFT JOIN gigs g2       ON g2.venue_id = v.venue_id
LEFT JOIN attendances a ON a.gig_id = g2.gig_id AND a.user_id = u.user_id
GROUP BY u.user_id, u.nickname, v.venue_id, v.venue_name, gc.공연수;

-- ④ 팔로우한 밴드의 다가오는 공연 (Q6)
CREATE OR REPLACE VIEW v_follow_upcoming AS
SELECT u.nickname   AS 회원,
       g.gig_date   AS 날짜,
       b.band_name  AS 밴드,
       g.gig_title  AS 공연,
       v.venue_name AS 공연장
FROM users u
JOIN band_follows f ON f.user_id  = u.user_id
JOIN bands b        ON b.band_id  = f.band_id
JOIN gig_bands gb   ON gb.band_id = b.band_id
JOIN gigs g         ON g.gig_id   = gb.gig_id
JOIN venues v       ON v.venue_id = g.venue_id
WHERE g.gig_date >= CURDATE();

-- ⑤ 내 직관 기록 (기록장 화면)
CREATE OR REPLACE VIEW v_my_log AS
SELECT u.nickname   AS 회원,
       g.gig_date   AS 날짜,
       g.gig_title  AS 공연,
       v.venue_name AS 공연장,
       a.memo       AS 메모
FROM attendances a
JOIN users u  ON u.user_id  = a.user_id
JOIN gigs g   ON g.gig_id   = a.gig_id
JOIN venues v ON v.venue_id = g.venue_id;

-- ===== 확인: VIEW는 표처럼 SELECT 하면 된다 =====
SELECT * FROM v_kpi;
SELECT * FROM v_weekday ORDER BY 요일번호;
SELECT * FROM v_venue_visits WHERE 회원 = '홍대러버' ORDER BY 공연수 DESC LIMIT 10;
SELECT * FROM v_follow_upcoming WHERE 회원 = '홍대러버' ORDER BY 날짜;
SELECT * FROM v_my_log WHERE 회원 = '홍대러버' ORDER BY 날짜 DESC;
