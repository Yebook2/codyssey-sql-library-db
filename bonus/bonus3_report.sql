-- 보너스 3. 이 DB로 볼 수 있는 지표 3개 (오늘은 2026-12-25로 가정)
PRAGMA foreign_keys = ON;  -- SQLite 전용

-- [B3-1] 월별 대여 건수
-- SQLite 전용: strftime('%Y-%m', 날짜)로 연-월만 뽑는다.
SELECT strftime('%Y-%m', rented_at) AS month, COUNT(*) AS rental_count
FROM rental
GROUP BY strftime('%Y-%m', rented_at)
ORDER BY month;

-- [B3-2] 많이 빌려 간 책 TOP 5
SELECT b.title, c.name AS category_name, COUNT(*) AS rental_count
FROM rental r
INNER JOIN book     b ON b.id = r.book_id
INNER JOIN category c ON c.id = b.category_id
GROUP BY b.id, b.title, c.name
ORDER BY rental_count DESC, b.title
LIMIT 5;

-- [B3-3] 회원별 연체율. 늦게 반납한 것과 기한이 지났는데 아직 안 돌려준 것을 둘 다 연체로 셌다.
-- 1) 반납일이 NULL이면 COALESCE로 오늘 날짜를 대신 넣고
-- 2) 그 날짜가 due_date보다 늦으면 1, 아니면 0으로 바꾼 다음
-- 3) 회원별로 더해서 전체 대여 횟수로 나눈다.
SELECT m.name AS member_name,
       COUNT(*) AS rental_count,
       SUM(CASE WHEN COALESCE(r.returned_at, '2026-12-25') > r.due_date THEN 1 ELSE 0 END) AS late_count,
       ROUND(100.0 * SUM(CASE WHEN COALESCE(r.returned_at, '2026-12-25') > r.due_date THEN 1 ELSE 0 END)
             / COUNT(*), 1) AS late_rate_percent
FROM rental r
INNER JOIN member m ON m.id = r.member_id
GROUP BY m.id, m.name
HAVING SUM(CASE WHEN COALESCE(r.returned_at, '2026-12-25') > r.due_date THEN 1 ELSE 0 END) > 0
ORDER BY late_rate_percent DESC, m.name;
