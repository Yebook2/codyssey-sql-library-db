-- 보너스 1. 컴퓨터 책을 한 번이라도 빌린 회원 찾기를 JOIN과 서브쿼리로 각각 풀어 봤다.
PRAGMA foreign_keys = ON;  -- SQLite 전용

-- [B1-1] JOIN으로 풀기. 여러 번 빌린 회원은 여러 줄 나와서 DISTINCT를 붙였다.
SELECT DISTINCT m.id, m.name
FROM member m
INNER JOIN rental   r ON r.member_id = m.id
INNER JOIN book     b ON b.id = r.book_id
INNER JOIN category c ON c.id = b.category_id
WHERE c.name = '컴퓨터'
ORDER BY m.id;

-- [B1-2] 서브쿼리로 풀기. 목록에 있는지만 보니까 중복이 안 생긴다.
SELECT m.id, m.name
FROM member m
WHERE m.id IN (
    SELECT r.member_id
    FROM rental r
    INNER JOIN book     b ON b.id = r.book_id
    INNER JOIN category c ON c.id = b.category_id
    WHERE c.name = '컴퓨터'
)
ORDER BY m.id;

-- [B1-3] DISTINCT를 빼면 몇 줄이 나오는지 세어 봤다.
SELECT COUNT(*) AS rows_without_distinct, COUNT(DISTINCT m.id) AS actual_members
FROM member m
INNER JOIN rental   r ON r.member_id = m.id
INNER JOIN book     b ON b.id = r.book_id
INNER JOIN category c ON c.id = b.category_id
WHERE c.name = '컴퓨터';
