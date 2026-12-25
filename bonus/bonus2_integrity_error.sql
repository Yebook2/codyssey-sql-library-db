-- 보너스 2. 일부러 잘못된 데이터 넣어 보기
-- B2-1부터 B2-3까지는 에러가 나는 게 정상이다. DBeaver에서는 한 문장씩 실행해야 한다.
PRAGMA foreign_keys = ON;  -- SQLite 전용

-- [B2-1] 없는 회원(999번)으로 대여를 넣어 본다. FK 에러가 난다.
INSERT INTO rental (member_id, book_id, rented_at, due_date)
VALUES (999, 7, '2026-12-25', '2027-01-08');

-- [B2-2] 대여 기록이 있는 1번 회원을 지워 본다. ON DELETE RESTRICT라서 막힌다.
DELETE FROM member WHERE id = 1;

-- [B2-3] 이미 있는 이메일로 회원을 추가해 본다. UNIQUE 에러가 난다.
INSERT INTO member (name, email, joined_at)
VALUES ('김민수', 'minjun@example.com', '2026-12-25');

-- [B2-4] B2-1을 실제로 있는 10번 회원으로 고치면 들어간다. 확인하고 다시 지웠다.
INSERT INTO rental (member_id, book_id, rented_at, due_date)
VALUES (10, 7, '2026-12-25', '2027-01-08');

SELECT m.name AS member_name, b.title, r.rented_at, r.status
FROM rental r
INNER JOIN member m ON m.id = r.member_id
INNER JOIN book   b ON b.id = r.book_id
WHERE r.member_id = 10;

DELETE FROM rental WHERE member_id = 10;
