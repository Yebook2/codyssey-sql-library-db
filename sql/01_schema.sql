-- =====================================================================
-- 도서 대여 데이터베이스 : 스키마 생성 스크립트 (SQLite)
-- 관계: category 1:N book / member 1:N rental / book 1:N rental
-- =====================================================================

-- [SQLite 전용] SQLite는 FK 검사가 기본으로 꺼져 있어 연결할 때마다 켜야 한다.
PRAGMA foreign_keys = ON;

-- 다시 실행할 수 있도록 자식 테이블부터 삭제한다.
DROP TABLE IF EXISTS rental;
DROP TABLE IF EXISTS book;
DROP TABLE IF EXISTS member;
DROP TABLE IF EXISTS category;

-- 1. 도서 분류
CREATE TABLE category (
    id    INTEGER     PRIMARY KEY,
    name  VARCHAR(30) NOT NULL UNIQUE
);

-- 2. 회원
CREATE TABLE member (
    id         INTEGER      PRIMARY KEY,
    name       VARCHAR(30)  NOT NULL,
    email      VARCHAR(100) NOT NULL UNIQUE,
    joined_at  DATE         NOT NULL,
    is_active  INTEGER      NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1))  -- 1: 이용 중, 0: 탈퇴 신청
);

-- 3. 도서 (한 행 = 실물 책 한 권)
CREATE TABLE book (
    id              INTEGER      PRIMARY KEY,
    category_id     INTEGER      NOT NULL,
    book_code       VARCHAR(10)  NOT NULL UNIQUE,   -- 도서관 관리 번호
    title           VARCHAR(100) NOT NULL,
    author          VARCHAR(50)  NOT NULL,
    published_year  INTEGER      NOT NULL,          -- 원서 초판 연도
    FOREIGN KEY (category_id) REFERENCES category (id) ON DELETE RESTRICT
);

-- 4. 대여 기록
CREATE TABLE rental (
    id           INTEGER     PRIMARY KEY,
    member_id    INTEGER     NOT NULL,
    book_id      INTEGER     NOT NULL,
    rented_at    DATE        NOT NULL,
    due_date     DATE        NOT NULL,              -- 대여일 + 14일
    returned_at  DATE,                              -- NULL이면 아직 반납하지 않음
    late_fee     INTEGER     NOT NULL DEFAULT 0 CHECK (late_fee >= 0),  -- 반납 시 확정, 하루 100원
    status       VARCHAR(10) NOT NULL DEFAULT 'RENTED'
                 CHECK (status IN ('RENTED', 'RETURNED', 'OVERDUE')),
    CHECK (due_date >= rented_at),
    CHECK (returned_at IS NULL OR returned_at >= rented_at),
    -- 반납일이 있으면 반드시 RETURNED, 없으면 RENTED 또는 OVERDUE
    CHECK ((status = 'RETURNED' AND returned_at IS NOT NULL)
        OR (status <> 'RETURNED' AND returned_at IS NULL)),
    FOREIGN KEY (member_id) REFERENCES member (id) ON DELETE RESTRICT,
    FOREIGN KEY (book_id)   REFERENCES book (id)   ON DELETE RESTRICT
);
