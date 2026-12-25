# 도서 대여 데이터베이스 (SQL 실습)

백엔드 프레임워크 없이 테이블 설계 → 데이터 입력 → SQL로 요구사항 해결까지 진행한 실습입니다.

- DB: SQLite 3
- 기준일: 결과가 항상 같도록 "오늘"을 `2026-12-25`로 고정했습니다.

## 폴더 구조

```
sql/01_schema.sql      스키마 생성 (테이블 4개)
sql/02_seed.sql        샘플 데이터 입력
sql/03_queries.sql     핵심 쿼리 15개
results/               쿼리별 실행 결과 (Q01~Q15, 보너스 B1~B3)
docs/erd.png           ERD
bonus/                 보너스 과제 SQL
run_all.py             전체 실행 + 결과 저장 스크립트
```

## 실행 방법

**방법 1. Python** (설치할 라이브러리 없음)

```bash
python run_all.py
```

`library.db`를 새로 만들고 모든 쿼리를 실행해 `results/`에 저장합니다.

**방법 2. sqlite3 CLI**

```bash
sqlite3 library.db ".read sql/01_schema.sql" ".read sql/02_seed.sql"
sqlite3 -header -column library.db ".read sql/03_queries.sql"
```

**방법 3. DBeaver**: SQLite 연결을 만든 뒤 `01` → `02` → `03` 순서로 실행합니다.

> Q13(UPDATE), Q14(DELETE)는 데이터를 바꿉니다. 같은 결과를 다시 보려면 `01`부터 실행하세요.
> SQLite의 FK 검사는 연결마다 켜야 하므로 모든 SQL 파일 첫 부분에 `PRAGMA foreign_keys = ON;`을 넣었습니다.

## 테이블 설계

![ERD](docs/erd.png)

| 테이블 | 역할 | 행 수 | 주요 제약조건 |
|---|---|---|---|
| category | 도서 분류 | 10 | name `UNIQUE` |
| member | 회원 | 12 | email `UNIQUE` |
| book | 도서 (한 행 = 실물 한 권) | 15 | category_id `FK`, book_code `UNIQUE` |
| rental | 대여 기록 | 28 | member_id·book_id `FK`, 날짜·상태 `CHECK` |

**1:N 관계 3개**

- category 1 : N book (`book.category_id → category.id`)
- member 1 : N rental (`rental.member_id → member.id`)
- book 1 : N rental (`rental.book_id → book.id`)

회원과 도서는 서로 여러 번 연결될 수 있으므로(N:M) `rental`을 사이에 두어 1:N 두 개로 풀었습니다.

## 핵심 쿼리 15개

| 번호 | 범주 | 확인하는 내용 | 결과 |
|---|---|---|---|
| Q01 | 기본 조회 | 2010년 이후 도서를 최신순으로 | [결과](results/Q01.txt) |
| Q02 | 기본 조회 | 저자 이름으로 도서 검색 | [결과](results/Q02.txt) |
| Q03 | 기본 조회 | 최근 30일 대여 기록 | [결과](results/Q03.txt) |
| Q04 | 기본 조회 | 최근 가입 회원 5명 | [결과](results/Q04.txt) |
| Q05 | INNER JOIN | 미반납 도서와 빌려 간 회원 | [결과](results/Q05.txt) |
| Q06 | INNER JOIN | 특정 회원의 대여 이력 | [결과](results/Q06.txt) |
| Q07 | LEFT JOIN | 한 번도 대여되지 않은 도서 | [결과](results/Q07.txt) |
| Q08 | LEFT JOIN | 도서가 없는 분류까지 포함한 목록 | [결과](results/Q08.txt) |
| Q09 | 집계 COUNT | 3회 이상 대여한 회원 | [결과](results/Q09.txt) |
| Q10 | 집계 SUM | 회원별 연체료 합계 | [결과](results/Q10.txt) |
| Q11 | 집계 AVG | 분류별 평균 대여 일수 | [결과](results/Q11.txt) |
| Q12 | 서브쿼리 | 대여 기록이 없는 회원 | [결과](results/Q12.txt) |
| Q13 | UPDATE | 기한이 지난 대여를 연체로 변경 | [결과](results/Q13.txt) |
| Q14 | DELETE | 탈퇴 신청 + 대여 기록 없는 회원 삭제 | [결과](results/Q14.txt) |
| Q15 | 인덱스 | `rental.member_id` 인덱스 적용 전후 비교 | [결과](results/Q15.txt) |

## 개념 정리

- **엑셀과 DB의 차이**: DB는 테이블 사이의 관계와 규칙(제약조건)을 저장소가 직접 지켜 줍니다. 없는 회원의 대여 기록은 입력 자체가 막힙니다.
- **테이블을 나누는 이유**: 대여할 때마다 회원 이메일과 책 제목을 반복 저장하면, 수정할 때 일부만 바뀌어 데이터가 어긋날 수 있습니다.
- **PK / FK**: PK는 한 행을 구분하는 값이고, FK는 다른 테이블의 PK를 가리키는 값입니다. 1:N 관계에서 FK는 N쪽 테이블에 둡니다.
- **SELECT / INSERT / UPDATE / DELETE**: 각각 조회, 추가, 수정, 삭제입니다. UPDATE와 DELETE는 `WHERE`를 빠뜨리면 모든 행에 적용됩니다.
- **JOIN + GROUP BY**: JOIN으로 나뉜 테이블을 연결하고, GROUP BY로 묶어서 셉니다. (Q09: 대여 + 회원 → 회원별 횟수)
- **INNER JOIN / LEFT JOIN**: INNER는 양쪽에 짝이 있는 행만, LEFT는 짝이 없는 왼쪽 행도 `NULL`로 남깁니다. (Q07, Q08)
- **인덱스**: 책의 찾아보기처럼 전체를 읽지 않고 필요한 행을 찾게 해 줍니다. `WHERE`나 `JOIN`에 자주 쓰는 컬럼에 적합하고, 대신 저장 공간과 쓰기 비용이 늘어납니다.

## 보너스 과제

### 1. JOIN과 서브쿼리 비교 ([SQL](bonus/bonus1_join_vs_subquery.sql))

"컴퓨터 분류의 책을 빌린 적 있는 회원"을 두 방식으로 구했고, 결과는 6명으로 같습니다. ([JOIN](results/B1-1.txt), [서브쿼리](results/B1-2.txt))

| | JOIN | 서브쿼리(IN) |
|---|---|---|
| 중복 | 대여 횟수만큼 행이 생겨 `DISTINCT` 필요 ([9행 → 6명](results/B1-3.txt)) | 중복 없음 |
| 적합한 경우 | 대여일, 책 제목 등 다른 테이블의 컬럼도 출력할 때 | 조건에 맞는지만 확인할 때 |

### 2. 데이터 정합성 깨뜨려 보기 ([SQL](bonus/bonus2_integrity_error.sql))

| 시도 | 결과 | 막히는 이유 | 해결 |
|---|---|---|---|
| [없는 회원 999로 대여 등록](results/B2-1.txt) | `FOREIGN KEY constraint failed` | 부모 테이블에 999번 회원이 없음 | 회원을 먼저 등록하거나 [존재하는 회원 번호 사용](results/B2-4.txt) |
| [대여 기록이 있는 회원 삭제](results/B2-2.txt) | `FOREIGN KEY constraint failed` | 삭제하면 대여 기록이 없는 회원을 가리키게 됨 | 삭제 대신 `is_active = 0`으로 변경 |
| [같은 이메일로 회원 추가](results/B2-3.txt) | `UNIQUE constraint failed` | 이메일은 중복될 수 없음 | 다른 이메일 사용 |

### 3. 미니 리포트: 핵심 지표 3개 ([SQL](bonus/bonus3_report.sql))

| 지표 | 결과 요약 |
|---|---|
| [월별 대여 건수](results/B3-1.txt) | 8월 4건 → 9월 5건 → 10월 6건 → 11월 6건 → 12월 7건(25일까지) |
| [인기 도서 TOP 5](results/B3-2.txt) | 1위 클린 코드(6회), 2위 어린 왕자(4회) |
| [회원별 연체율](results/B3-3.txt) | 박도윤·정하준 100%, 윤채원 50%, 나머지 회원은 연체 없음 |

회원과 대여 기록은 실습용으로 만든 가상 데이터입니다.
