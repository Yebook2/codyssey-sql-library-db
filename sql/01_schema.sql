-- 도서 대여 DB 테이블 만들기 (SQLite)

-- SQLite 전용. FK 검사가 기본으로 꺼져 있어서 접속할 때마다 켜야 한다.
PRAGMA foreign_keys = ON;

-- 여러 번 돌려볼 수 있게 먼저 지운다. FK 때문에 자식 테이블부터.
DROP TABLE IF EXISTS rental;
DROP TABLE IF EXISTS book;
DROP TABLE IF EXISTS member;
DROP TABLE IF EXISTS category;

-- 분류
CREATE TABLE category (
    id    INTEGER     PRIMARY KEY,
    name  VARCHAR(30) NOT NULL UNIQUE               -- 짧은 글자라 VARCHAR
);

-- 회원
CREATE TABLE member (
    id         INTEGER      PRIMARY KEY,
    name       VARCHAR(30)  NOT NULL,               -- 동명이인이 있을 수 있어서 UNIQUE는 안 걸었다
    email      VARCHAR(100) NOT NULL UNIQUE,
    joined_at  DATE         NOT NULL,               -- 가입한 날만 알면 돼서 시각 없는 DATE
    is_active  INTEGER      NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1))  -- BOOLEAN 대신 0/1. 0은 탈퇴 신청
);

-- 도서. 한 행이 실제 책 한 권이다.
CREATE TABLE book (
    id              INTEGER      PRIMARY KEY,
    category_id     INTEGER      NOT NULL,          -- category.id와 같은 타입
    book_code       VARCHAR(10)  NOT NULL UNIQUE,   -- B-0001처럼 문자가 섞여 있어서 숫자 타입은 안 된다
    title           VARCHAR(100) NOT NULL,
    author          VARCHAR(50)  NOT NULL,
    published_year  INTEGER      NOT NULL,          -- 원서 초판 연도. 연도만 비교하니까 DATE 말고 INTEGER
    FOREIGN KEY (category_id) REFERENCES category (id) ON DELETE RESTRICT
);

-- 대여 기록
CREATE TABLE rental (
    id           INTEGER     PRIMARY KEY,
    member_id    INTEGER     NOT NULL,
    book_id      INTEGER     NOT NULL,
    rented_at    DATE        NOT NULL,              -- 날짜끼리 비교하고 며칠 빌렸는지 계산해야 해서 DATE
    due_date     DATE        NOT NULL,              -- 빌린 날 + 14일
    returned_at  DATE,                              -- 아직 안 돌려줬으면 NULL
    late_fee     INTEGER     NOT NULL DEFAULT 0 CHECK (late_fee >= 0),  -- 하루 100원, 원 단위라 소수점이 필요 없다
    status       VARCHAR(10) NOT NULL DEFAULT 'RENTED'
                 CHECK (status IN ('RENTED', 'RETURNED', 'OVERDUE')),
    CHECK (due_date >= rented_at),
    CHECK (returned_at IS NULL OR returned_at >= rented_at),
    -- 반납일은 있는데 상태가 RENTED인 식으로 어긋나지 않게 막는다
    CHECK ((status = 'RETURNED' AND returned_at IS NOT NULL)
        OR (status <> 'RETURNED' AND returned_at IS NULL)),
    FOREIGN KEY (member_id) REFERENCES member (id) ON DELETE RESTRICT,
    FOREIGN KEY (book_id)   REFERENCES book (id)   ON DELETE RESTRICT
);
