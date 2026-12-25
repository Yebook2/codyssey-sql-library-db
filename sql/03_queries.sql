-- =====================================================================
-- 핵심 쿼리 15개 (01_schema.sql -> 02_seed.sql 실행 직후 상태에서 순서대로 실행)
-- 결과가 항상 같도록 '오늘'을 2026-12-25로 고정했다.
-- 실제 서비스라면 '2026-12-25' 자리에 CURRENT_DATE를 쓴다.
-- =====================================================================
PRAGMA foreign_keys = ON;  -- [SQLite 전용]

-- ---------- 기본 조회 (4개) ----------

-- [Q01] 2010년 이후에 나온 도서를 최신순으로 확인한다. (WHERE, ORDER BY)
SELECT title, author, published_year
FROM book
WHERE published_year >= 2010
ORDER BY published_year DESC, title;

-- [Q02] 저자 이름이 '리처드'로 시작하는 도서를 검색한다. (LIKE)
SELECT book_code, title, author
FROM book
WHERE author LIKE '리처드%'
ORDER BY title;

-- [Q03] 최근 30일 동안의 대여 기록을 최신순으로 확인한다.
-- [SQLite 전용] date(날짜, '-30 days') : 날짜 계산 함수
SELECT id, member_id, book_id, rented_at, status
FROM rental
WHERE rented_at >= date('2026-12-25', '-30 days')
ORDER BY rented_at DESC;

-- [Q04] 가장 최근에 가입한 회원 5명을 확인한다. (LIMIT)
SELECT name, email, joined_at
FROM member
ORDER BY joined_at DESC
LIMIT 5;

-- ---------- 조인 (4개) ----------

-- [Q05] 아직 반납되지 않은 책과 빌려 간 회원을 반납 예정일 순으로 확인한다. (INNER JOIN)
SELECT b.title, m.name AS member_name, r.rented_at, r.due_date
FROM rental r
INNER JOIN member m ON m.id = r.member_id
INNER JOIN book   b ON b.id = r.book_id
WHERE r.returned_at IS NULL
ORDER BY r.due_date;

-- [Q06] '김민준' 회원의 대여 이력을 도서 분류와 함께 확인한다. (INNER JOIN, 테이블 4개)
SELECT m.name AS member_name, b.title, c.name AS category_name, r.rented_at, r.returned_at
FROM member m
INNER JOIN rental   r ON r.member_id = m.id
INNER JOIN book     b ON b.id = r.book_id
INNER JOIN category c ON c.id = b.category_id
WHERE m.name = '김민준'
ORDER BY r.rented_at;

-- [Q07] 한 번도 대여되지 않은 도서를 찾는다. (LEFT JOIN + IS NULL)
SELECT b.book_code, b.title
FROM book b
LEFT JOIN rental r ON r.book_id = b.id
WHERE r.id IS NULL
ORDER BY b.id;

-- [Q08] 도서가 없는 분류까지 포함해 분류별 도서 목록을 확인한다. (LEFT JOIN)
SELECT c.name AS category_name, b.title
FROM category c
LEFT JOIN book b ON b.category_id = c.id
ORDER BY c.id, b.id;

-- ---------- 집계 (3개) ----------

-- [Q09] 3회 이상 대여한 회원의 대여 횟수를 많은 순으로 확인한다. (COUNT, GROUP BY, HAVING)
SELECT m.name AS member_name, COUNT(*) AS rental_count
FROM rental r
INNER JOIN member m ON m.id = r.member_id
GROUP BY m.id, m.name
HAVING COUNT(*) >= 3
ORDER BY rental_count DESC, m.name;

-- [Q10] 회원별로 확정된 연체료 합계를 큰 순으로 확인한다. (SUM, GROUP BY)
SELECT m.name AS member_name, SUM(r.late_fee) AS total_late_fee
FROM rental r
INNER JOIN member m ON m.id = r.member_id
GROUP BY m.id, m.name
HAVING SUM(r.late_fee) > 0
ORDER BY total_late_fee DESC;

-- [Q11] 분류별로 반납 완료된 대여의 평균 대여 일수를 확인한다. (AVG, GROUP BY)
-- [SQLite 전용] julianday() : 두 날짜의 차이를 일수로 계산할 때 사용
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

-- [Q12] 대여 기록이 한 번도 없는 회원을 찾는다. (NOT EXISTS 서브쿼리)
SELECT m.id, m.name, m.joined_at, m.is_active
FROM member m
WHERE NOT EXISTS (
    SELECT 1 FROM rental r WHERE r.member_id = m.id
)
ORDER BY m.id;

-- ---------- 수정 및 삭제 (2개) ----------

-- [Q13] 반납 기한이 지났는데 반납되지 않은 대여를 연체(OVERDUE) 상태로 바꾼다. (UPDATE)
-- 수정 전
SELECT id, due_date, returned_at, status
FROM rental WHERE returned_at IS NULL ORDER BY id;

UPDATE rental
SET status = 'OVERDUE'
WHERE returned_at IS NULL
  AND status = 'RENTED'
  AND due_date < '2026-12-25';

-- 수정 후
SELECT id, due_date, returned_at, status
FROM rental WHERE returned_at IS NULL ORDER BY id;

-- [Q14] 탈퇴를 신청했고 대여 기록이 없는 회원을 삭제한다. (DELETE)
-- 삭제 전
SELECT COUNT(*) AS member_count,
       SUM(CASE WHEN is_active = 0 THEN 1 ELSE 0 END) AS inactive_count
FROM member;

DELETE FROM member
WHERE is_active = 0
  AND NOT EXISTS (SELECT 1 FROM rental r WHERE r.member_id = member.id);

-- 삭제 후
SELECT COUNT(*) AS member_count,
       SUM(CASE WHEN is_active = 0 THEN 1 ELSE 0 END) AS inactive_count
FROM member;

-- ---------- 인덱스 (1개) ----------

-- [Q15] 회원별 대여 조회용 인덱스를 만들고 실행 계획이 바뀌는지 확인한다. (CREATE INDEX)
-- 적용 이유: 회원의 대여 이력 조회와 조인에 member_id가 자주 쓰이는데, SQLite는 FK에 인덱스를 자동으로 만들지 않는다.
-- [SQLite 전용] EXPLAIN QUERY PLAN : 실행 계획 확인
DROP INDEX IF EXISTS idx_rental_member_id;

-- 적용 전 (SCAN = 테이블 전체를 읽음)
EXPLAIN QUERY PLAN SELECT * FROM rental WHERE member_id = 1;

CREATE INDEX idx_rental_member_id ON rental (member_id);

-- 적용 후 (SEARCH ... USING INDEX = 인덱스로 필요한 행만 찾음)
EXPLAIN QUERY PLAN SELECT * FROM rental WHERE member_id = 1;
