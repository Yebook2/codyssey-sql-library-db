-- 보너스 3. 미니 리포트: 이 DB로 뽑는 핵심 지표 3개 (기준일 2026-12-25)
PRAGMA foreign_keys = ON;  -- [SQLite 전용]

-- [B3-1] 지표 1. 월별 대여 건수 추이
-- [SQLite 전용] strftime('%Y-%m', 날짜) : 연-월 추출
SELECT strftime('%Y-%m', rented_at) AS month, COUNT(*) AS rental_count
FROM rental
GROUP BY strftime('%Y-%m', rented_at)
ORDER BY month;

-- [B3-2] 지표 2. 가장 많이 대여된 도서 TOP 5
SELECT b.title, c.name AS category_name, COUNT(*) AS rental_count
FROM rental r
INNER JOIN book     b ON b.id = r.book_id
INNER JOIN category c ON c.id = b.category_id
GROUP BY b.id, b.title, c.name
ORDER BY rental_count DESC, b.title
LIMIT 5;

-- [B3-3] 지표 3. 회원별 연체율 (늦게 반납했거나, 기한이 지나도록 미반납한 비율)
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
