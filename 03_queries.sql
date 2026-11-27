-- =====================================================
--  03_queries.sql  |  질문 8개 → SQL → 결과 → 해석
--  사용자: 서울에서 인디·밴드 공연을 자주 보러 다니는 20대 팬
--  결정: "이번 달 어떤 공연을 볼까, 어느 공연장 위주로 다닐까"
--  데이터 출처: (재)예술경영지원센터 공연예술통합전산망(www.kopis.or.kr)
--  * '다가오는' 기준일은 실행한 날(CURDATE)이라 날짜에 따라 결과가 달라진다
-- =====================================================
USE band_db;

-- -----------------------------------------------------
-- Q1. 12월에 서울에서 열리는 대중음악 공연을 날짜순으로 보면?
--     [SELECT · WHERE · ORDER BY · JOIN]
-- -----------------------------------------------------
SELECT g.gig_date   AS 날짜,
       g.gig_title  AS 공연,
       v.venue_name AS 공연장
FROM gigs g
JOIN venues v ON g.venue_id = v.venue_id
WHERE g.gig_date BETWEEN '2026-12-01' AND '2026-12-31'
ORDER BY g.gig_date, g.gig_title;

-- -----------------------------------------------------
-- Q2. 공연이 가장 많이 열린 공연장 TOP 5는?
--     [JOIN · COUNT · GROUP BY · ORDER BY · LIMIT]
-- -----------------------------------------------------
SELECT v.venue_name AS 공연장,
       COUNT(*)     AS 공연수
FROM gigs g
JOIN venues v ON g.venue_id = v.venue_id
GROUP BY v.venue_id, v.venue_name
ORDER BY 공연수 DESC
LIMIT 5;

-- -----------------------------------------------------
-- Q3. 어떤 요일에 공연이 가장 많이 열리나? (시작일 기준)
--     [날짜 함수 DAYOFWEEK · CASE · GROUP BY]
-- -----------------------------------------------------
--     안쪽 SELECT에서 공연마다 요일을 먼저 붙이고, 바깥에서 요일별로 센다
--     (MySQL은 GROUP BY에 없는 칸을 SELECT에 쓰면 오류 1055가 나기 때문)
SELECT d.요일번호, d.요일,
       COUNT(*) AS 공연수,
       ROUND(COUNT(*) * 100 / (SELECT COUNT(*) FROM gigs), 1) AS 비율
FROM (
    SELECT DAYOFWEEK(gig_date) AS 요일번호,      -- 1=일, 2=월 … 7=토
           CASE DAYOFWEEK(gig_date)
             WHEN 1 THEN '일' WHEN 2 THEN '월' WHEN 3 THEN '화' WHEN 4 THEN '수'
             WHEN 5 THEN '목' WHEN 6 THEN '금' ELSE '토' END AS 요일
    FROM gigs
) d
GROUP BY d.요일번호, d.요일
ORDER BY d.요일번호;

-- -----------------------------------------------------
-- Q4. '단독' 공연은 전체의 몇 %인가?
--     [LIKE · CASE · SUM · 비율 계산]
-- -----------------------------------------------------
SELECT COUNT(*) AS 전체,
       SUM(CASE WHEN gig_title LIKE '%단독%' OR UPPER(gig_title) LIKE '%ONEMAN%'
                THEN 1 ELSE 0 END) AS 단독공연,
       ROUND(SUM(CASE WHEN gig_title LIKE '%단독%' OR UPPER(gig_title) LIKE '%ONEMAN%'
                      THEN 1 ELSE 0 END) * 100 / COUNT(*), 1) AS 단독비율
FROM gigs;

-- -----------------------------------------------------
-- Q5. 하루짜리 공연과 여러 날 공연의 비율은? 여러 날 공연은 어디서 열리나?
--     [CASE · GROUP BY · IS NULL]
-- -----------------------------------------------------
SELECT CASE WHEN end_date IS NULL THEN '하루 공연' ELSE '여러 날 공연' END AS 구분,
       COUNT(*) AS 공연수,
       ROUND(COUNT(*) * 100 / (SELECT COUNT(*) FROM gigs), 1) AS 비율
FROM gigs
GROUP BY 구분;

SELECT v.venue_name AS 공연장, COUNT(*) AS 여러날_공연수
FROM gigs g JOIN venues v ON g.venue_id = v.venue_id
WHERE g.end_date IS NOT NULL
GROUP BY v.venue_id, v.venue_name
ORDER BY 여러날_공연수 DESC
LIMIT 5;

-- -----------------------------------------------------
-- Q6. 내가(홍대러버) 팔로우한 밴드의 다가오는 공연은?
--     [JOIN 5개 · WHERE · 날짜 비교] ★ 직관 기록장
-- -----------------------------------------------------
SELECT g.gig_date   AS 날짜,
       b.band_name  AS 밴드,
       g.gig_title  AS 공연,
       v.venue_name AS 공연장
FROM users u
JOIN band_follows f ON f.user_id  = u.user_id
JOIN bands b        ON b.band_id  = f.band_id
JOIN gig_bands gb   ON gb.band_id = b.band_id
JOIN gigs g         ON g.gig_id   = gb.gig_id
JOIN venues v       ON v.venue_id = g.venue_id
WHERE u.nickname = '홍대러버'
  AND g.gig_date >= CURDATE()
ORDER BY g.gig_date;

-- -----------------------------------------------------
-- Q7. 내가(홍대러버) 가장 많이 간 공연장은? (누적 관람 횟수도)
--     [JOIN · COUNT · GROUP BY] ★ 직관 기록장
-- -----------------------------------------------------
SELECT v.venue_name AS 공연장,
       COUNT(*)     AS 간_횟수
FROM attendances a
JOIN users u  ON u.user_id  = a.user_id
JOIN gigs g   ON g.gig_id   = a.gig_id
JOIN venues v ON v.venue_id = g.venue_id
WHERE u.nickname = '홍대러버'
GROUP BY v.venue_id, v.venue_name
ORDER BY 간_횟수 DESC;

SELECT COUNT(*) AS 누적_관람_횟수
FROM attendances a JOIN users u ON u.user_id = a.user_id
WHERE u.nickname = '홍대러버';

-- -----------------------------------------------------
-- Q8. 공연은 많이 열리는데 내가(홍대러버) 한 번도 안 가 본 공연장은?
--     [서브쿼리 · LEFT JOIN · IS NULL] ★ 직관 기록장
-- -----------------------------------------------------
SELECT v.venue_name AS 공연장,
       COUNT(g.gig_id) AS 공연수
FROM venues v
JOIN gigs g ON g.venue_id = v.venue_id
LEFT JOIN (                              -- 내가 가 본 공연장 목록
    SELECT DISTINCT g2.venue_id
    FROM attendances a
    JOIN users u ON u.user_id = a.user_id
    JOIN gigs g2 ON g2.gig_id = a.gig_id
    WHERE u.nickname = '홍대러버'
) visited ON visited.venue_id = v.venue_id
WHERE visited.venue_id IS NULL           -- 짝이 없다 = 안 가 봤다
GROUP BY v.venue_id, v.venue_name
ORDER BY 공연수 DESC
LIMIT 5;
