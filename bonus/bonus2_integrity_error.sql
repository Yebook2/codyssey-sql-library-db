-- 보너스 2. 데이터 정합성 깨뜨려 보기
-- B2-1 ~ B2-3은 일부러 에러를 내는 문장이다. DBeaver에서는 한 문장씩 실행한다.
PRAGMA foreign_keys = ON;  -- [SQLite 전용]

-- [B2-1] 존재하지 않는 회원(999)으로 대여를 등록한다. -> FK 에러
INSERT INTO rental (member_id, book_id, rented_at, due_date)
VALUES (999, 7, '2026-12-25', '2027-01-08');

-- [B2-2] 대여 기록이 있는 회원(1)을 삭제한다. -> FK 에러 (ON DELETE RESTRICT)
DELETE FROM member WHERE id = 1;

-- [B2-3] 이미 등록된 이메일로 회원을 추가한다. -> UNIQUE 에러
INSERT INTO member (name, email, joined_at)
VALUES ('김민수', 'minjun@example.com', '2026-12-25');

-- [B2-4] 해결: 존재하는 회원(10)으로 바꾸면 등록된다. (확인 후 원래대로 되돌린다)
INSERT INTO rental (member_id, book_id, rented_at, due_date)
VALUES (10, 7, '2026-12-25', '2027-01-08');

SELECT m.name AS member_name, b.title, r.rented_at, r.status
FROM rental r
INNER JOIN member m ON m.id = r.member_id
INNER JOIN book   b ON b.id = r.book_id
WHERE r.member_id = 10;

DELETE FROM rental WHERE member_id = 10;
