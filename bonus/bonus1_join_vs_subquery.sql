-- 보너스 1. 같은 요구를 JOIN과 서브쿼리로 풀기
-- 요구: '컴퓨터' 분류의 책을 한 번이라도 빌린 회원을 찾는다.
PRAGMA foreign_keys = ON;  -- [SQLite 전용]

-- [B1-1] JOIN 방식: 같은 회원이 여러 번 빌리면 행이 중복되므로 DISTINCT가 필요하다.
SELECT DISTINCT m.id, m.name
FROM member m
INNER JOIN rental   r ON r.member_id = m.id
INNER JOIN book     b ON b.id = r.book_id
INNER JOIN category c ON c.id = b.category_id
WHERE c.name = '컴퓨터'
ORDER BY m.id;

-- [B1-2] 서브쿼리 방식: 조건에 맞는지만 검사하므로 회원이 중복되지 않는다.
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

-- [B1-3] JOIN에서 DISTINCT를 빼면 몇 행이 나오는지 확인한다.
SELECT COUNT(*) AS rows_without_distinct, COUNT(DISTINCT m.id) AS actual_members
FROM member m
INNER JOIN rental   r ON r.member_id = m.id
INNER JOIN book     b ON b.id = r.book_id
INNER JOIN category c ON c.id = b.category_id
WHERE c.name = '컴퓨터';
