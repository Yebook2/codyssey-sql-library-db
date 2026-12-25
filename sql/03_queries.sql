-- 쿼리 15개. 01, 02를 실행한 다음 위에서부터 순서대로 돌린다.
-- 날짜가 바뀌어도 결과가 같게 오늘을 2026-12-25로 적어 뒀다. 실제로 쓴다면 CURRENT_DATE로 바꾸면 된다.
PRAGMA foreign_keys = ON;  -- SQLite 전용

-- ---------- 기본 조회 (4개) ----------

-- [Q01] 2010년 이후에 나온 책을 최신순으로 본다. (WHERE, ORDER BY)
SELECT title, author, published_year
FROM book
WHERE published_year >= 2010
ORDER BY published_year DESC, title;

-- [Q02] 이름이 '리처드'로 시작하는 저자의 책을 찾는다. (LIKE)
SELECT book_code, title, author
FROM book
WHERE author LIKE '리처드%'
ORDER BY title;

-- [Q03] 최근 30일 동안 빌려 간 기록을 본다.
-- SQLite 전용: date(날짜, '-30 days')로 30일 전 날짜를 구한다.
SELECT id, member_id, book_id, rented_at, status
FROM rental
WHERE rented_at >= date('2026-12-25', '-30 days')
ORDER BY rented_at DESC;

-- [Q04] 최근에 가입한 회원 5명을 본다. (LIMIT)
SELECT name, email, joined_at
FROM member
ORDER BY joined_at DESC
LIMIT 5;

-- ---------- 조인 (4개) ----------

-- [Q05] 아직 반납 안 된 책을 누가 빌려 갔는지, 반납일이 빠른 순으로 본다. (INNER JOIN)
SELECT b.title, m.name AS member_name, r.rented_at, r.due_date
FROM rental r
INNER JOIN member m ON m.id = r.member_id
INNER JOIN book   b ON b.id = r.book_id
WHERE r.returned_at IS NULL
ORDER BY r.due_date;

-- [Q06] 김민준 회원이 지금까지 빌린 책과 분류를 본다. (INNER JOIN, 테이블 4개)
-- 1) member에서 김민준을 찾고
-- 2) rental에서 그 회원의 대여 기록을 붙인 다음
-- 3) book_id로 책 제목, category_id로 분류 이름을 가져온다.
SELECT m.name AS member_name, b.title, c.name AS category_name, r.rented_at, r.returned_at
FROM member m
INNER JOIN rental   r ON r.member_id = m.id
INNER JOIN book     b ON b.id = r.book_id
INNER JOIN category c ON c.id = b.category_id
WHERE m.name = '김민준'
ORDER BY r.rented_at;

-- [Q07] 한 번도 안 빌려 간 책을 찾는다. (LEFT JOIN)
-- 대여 기록이 없는 책은 rental 쪽이 전부 NULL로 붙으니까 r.id IS NULL만 남긴다.
SELECT b.book_code, b.title
FROM book b
LEFT JOIN rental r ON r.book_id = b.id
WHERE r.id IS NULL
ORDER BY b.id;

-- [Q08] 분류별 책 목록을 본다. 책이 없는 '여행'도 나와야 해서 LEFT JOIN을 썼다.
SELECT c.name AS category_name, b.title
FROM category c
LEFT JOIN book b ON b.category_id = c.id
ORDER BY c.id, b.id;

-- ---------- 집계 (3개) ----------

-- [Q09] 3번 이상 빌린 회원을 많이 빌린 순으로 본다. (COUNT, GROUP BY, HAVING)
SELECT m.name AS member_name, COUNT(*) AS rental_count
FROM rental r
INNER JOIN member m ON m.id = r.member_id
GROUP BY m.id, m.name
HAVING COUNT(*) >= 3
ORDER BY rental_count DESC, m.name;

-- [Q10] 회원별 연체료 합계를 본다. 연체료가 없는 회원은 뺐다. (SUM, GROUP BY)
SELECT m.name AS member_name, SUM(r.late_fee) AS total_late_fee
FROM rental r
INNER JOIN member m ON m.id = r.member_id
GROUP BY m.id, m.name
HAVING SUM(r.late_fee) > 0
ORDER BY total_late_fee DESC;

-- [Q11] 분류별로 평균 며칠 만에 반납하는지 본다. (AVG, GROUP BY)
-- 1) WHERE로 반납이 끝난 기록만 남기고 (28건 중 21건)
-- 2) book, category를 붙여서 각 기록이 어느 분류인지 알아낸 다음
-- 3) 분류별로 묶어 (반납일 - 대여일)의 평균을 낸다.
-- SQLite 전용: julianday()는 날짜를 숫자로 바꿔 줘서 빼면 일수가 나온다.
SELECT c.name AS category_name,
       COUNT(*) AS returned_count,
       ROUND(AVG(julianday(r.returned_at) - julianday(r.rented_at)), 1) AS avg_days
FROM rental r
INNER JOIN book     b ON b.id = r.book_id
INNER JOIN category c ON c.id = b.category_id
WHERE r.returned_at IS NOT NULL
GROUP BY c.id, c.name
ORDER BY avg_days DESC, c.name;

-- ---------- 서브쿼리 (1개) ----------

-- [Q12] 한 번도 빌린 적 없는 회원을 찾는다. (서브쿼리)
-- 1) 회원을 한 명씩 보면서
-- 2) 안쪽 쿼리로 그 회원의 대여 기록이 있는지 확인하고
-- 3) NOT EXISTS니까 기록이 없는 회원만 남는다.
SELECT m.id, m.name, m.joined_at, m.is_active
FROM member m
WHERE NOT EXISTS (
    SELECT 1 FROM rental r WHERE r.member_id = m.id
)
ORDER BY m.id;

-- ---------- 수정 및 삭제 (2개) ----------

-- [Q13] 기한이 지났는데 반납 안 된 대여를 OVERDUE로 바꾼다. (UPDATE)
-- 바꾸기 전
SELECT id, due_date, returned_at, status
FROM rental WHERE returned_at IS NULL ORDER BY id;

UPDATE rental
SET status = 'OVERDUE'
WHERE returned_at IS NULL
  AND status = 'RENTED'
  AND due_date < '2026-12-25';

-- 바꾼 후
SELECT id, due_date, returned_at, status
FROM rental WHERE returned_at IS NULL ORDER BY id;

-- [Q14] 탈퇴를 신청했고 빌린 기록도 없는 회원을 지운다. (DELETE)
-- 지우기 전
SELECT COUNT(*) AS member_count,
       SUM(CASE WHEN is_active = 0 THEN 1 ELSE 0 END) AS inactive_count
FROM member;

DELETE FROM member
WHERE is_active = 0
  AND NOT EXISTS (SELECT 1 FROM rental r WHERE r.member_id = member.id);

-- 지운 후
SELECT COUNT(*) AS member_count,
       SUM(CASE WHEN is_active = 0 THEN 1 ELSE 0 END) AS inactive_count
FROM member;

-- ---------- 인덱스 (1개) ----------

-- [Q15] rental.member_id에 인덱스를 만들고 전후 실행 계획을 비교한다. (CREATE INDEX)
-- 이유: 회원별 대여 기록을 자주 찾는데 SQLite는 FK 컬럼에 인덱스를 자동으로 안 만들어 준다.
-- SQLite 전용: EXPLAIN QUERY PLAN
DROP INDEX IF EXISTS idx_rental_member_id;

-- 만들기 전: SCAN이면 테이블을 처음부터 끝까지 읽는다는 뜻
EXPLAIN QUERY PLAN SELECT * FROM rental WHERE member_id = 1;

CREATE INDEX idx_rental_member_id ON rental (member_id);

-- 만든 후: SEARCH ... USING INDEX로 바뀐다
EXPLAIN QUERY PLAN SELECT * FROM rental WHERE member_id = 1;
