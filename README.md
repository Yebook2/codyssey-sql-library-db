# 도서 대여 DB

작은 도서관에서 책을 빌려주고 돌려받는 상황을 SQLite로 만들어 본 과제다. 백엔드 없이 테이블 설계부터 데이터 입력, 조회까지 전부 SQL로 했다.

도서 대여를 고른 이유는 회원, 책, 대여 기록이 자연스럽게 나뉘고 연체나 인기 도서처럼 뽑아 볼 만한 게 많아서다. DB는 서버를 따로 띄울 필요가 없는 SQLite를 썼다.

## 파일

```
sql/01_schema.sql      테이블 만들기
sql/02_seed.sql        샘플 데이터
sql/03_queries.sql     쿼리 15개
results/               쿼리 실행 결과 (텍스트)
results/screenshots/   실행 화면 캡처
bonus/                 보너스 과제
docs/erd.png           ERD
run_all.py             위 SQL을 순서대로 실행하고 결과를 저장하는 스크립트
```

## 실행하기

```bash
python run_all.py        # 전부 실행해서 results/에 저장
python run_all.py Q05    # Q05 결과를 화면에도 출력
```

sqlite3가 깔려 있으면 이렇게 해도 된다.

```bash
sqlite3 library.db ".read sql/01_schema.sql" ".read sql/02_seed.sql"
sqlite3 -header -column library.db ".read sql/03_queries.sql"
```

DBeaver에서는 SQLite로 연결하고 01, 02, 03 순서로 실행하면 된다.

Q13과 Q14는 데이터를 실제로 바꾼다. 그래서 03만 두 번 돌리면 두 번째에는 결과가 다르게 나온다. 처음 결과를 다시 보고 싶으면 01부터 실행해야 한다. `run_all.py`는 매번 DB를 새로 만들기 때문에 신경 쓰지 않아도 된다.

"최근 30일"이나 "연체" 같은 쿼리는 실행하는 날에 따라 결과가 달라진다. 저장해 둔 결과와 맞아야 해서 오늘을 2026-12-25로 정해 놓고 썼다.

## 테이블

![ERD](docs/erd.png)

| 테이블 | 내용 | 행 수 |
|---|---|---|
| category | 책 분류 | 10 |
| member | 회원 | 12 |
| book | 책 (한 행이 실제 책 한 권) | 15 |
| rental | 대여 기록 | 28 |

PK는 네 테이블 모두 `id`다. 이름이나 제목은 겹칠 수 있어서 PK로 쓰기 어렵다. 예를 들어 `member.id = 1`은 김민준 한 명만 가리키고, 나중에 같은 이름의 회원이 가입해도 헷갈리지 않는다.

### 관계

1:N 관계는 세 개다. FK는 모두 N쪽 테이블에 있다.

- 분류 하나에 책이 여러 권 있다. `book.category_id`가 `category.id`를 가리킨다. 소설 분류에는 어린 왕자, 데미안, 1984가 들어 있다.
- 회원 한 명이 여러 번 빌릴 수 있다. `rental.member_id`가 `member.id`를 가리킨다. 김민준은 대여 기록이 5건이다.
- 책 한 권도 여러 번 대여된다. `rental.book_id`가 `book.id`를 가리킨다. 클린 코드는 6번 나갔다.

회원과 책만 놓고 보면 서로 여러 개씩 연결되는 N:M 관계다. 이건 FK 하나로 표현할 수 없어서 가운데에 `rental`을 뒀다. 대여일과 반납일도 회원이나 책의 정보가 아니라 "빌린 일"에 대한 정보라서 `rental`에 있는 게 맞다.

### 왜 나눠서 저장했나

한 테이블에 다 넣으면 김민준이 5번 빌릴 때 이름과 이메일도 5번 저장된다. 이메일이 바뀌었을 때 5줄 중 하나라도 빠뜨리면 어느 게 맞는 이메일인지 알 수 없게 된다. 나눠 두면 `member`에서 한 줄만 고치면 된다. 정규화에서 말하는 중복 제거가 이런 뜻이다.

### 컬럼 타입을 고른 이유

| 컬럼 | 타입 | 이유 |
|---|---|---|
| 각 테이블의 `id`, FK 컬럼 | INTEGER | 번호로 구분하고 비교만 하면 된다. FK는 가리키는 PK와 타입을 맞췄다. SQLite에서는 `INTEGER PRIMARY KEY`로 두면 번호도 자동으로 붙는다. |
| `name`, `title`, `author`, `email` | VARCHAR | 길이가 제각각인 글자다. 이름은 30, 제목은 100처럼 들어갈 내용에 맞춰 길이를 다르게 잡았다. |
| `book_code` | VARCHAR(10) | `B-0001`처럼 문자가 섞여 있다. 숫자만 저장하면 앞의 0도 사라진다. |
| `published_year` | INTEGER | 연도만 필요하다. DATE로 하면 모르는 월, 일까지 채워야 한다. |
| `joined_at`, `rented_at`, `due_date`, `returned_at` | DATE | 기한이 지났는지 비교하고 며칠 빌렸는지 계산해야 한다. 하루 단위로 빌려주니까 시각까지 저장하는 DATETIME은 필요 없다. |
| `late_fee` | INTEGER | 하루 100원씩이라 소수점이 없고, SUM으로 더해야 해서 숫자여야 한다. |
| `is_active` | INTEGER | SQLite에는 BOOLEAN이 따로 없어서 0과 1로 저장했다. 다른 숫자는 CHECK로 막았다. |
| `status` | VARCHAR(10) | RENTED, RETURNED, OVERDUE 중 하나다. 숫자로 하면 1이 뭔지 따로 외워야 해서 글자로 했고, 오타가 들어가지 않게 CHECK를 걸었다. |

SQLite는 다른 DB와 다른 점이 있다. DATE라고 써도 날짜 전용 타입이 있는 게 아니라 `'2026-12-25'` 같은 글자로 저장된다. 그래도 연-월-일 순서에 자릿수까지 맞춰 쓰면 글자로 비교해도 날짜 순서와 같아서 `due_date < '2026-12-25'`가 제대로 동작한다. VARCHAR(30)의 30도 SQLite는 검사하지 않는다. 50글자를 넣어 봤더니 그대로 들어갔다. 길이는 MySQL 같은 다른 DB로 옮길 때를 생각해서 적어 뒀다.

### 제약조건

- `NOT NULL`: 꼭 있어야 하는 값에 걸었다. `returned_at`만 예외인데, 비어 있으면 아직 안 돌려줬다는 뜻으로 쓴다.
- `UNIQUE`: 분류 이름, 회원 이메일, 책 코드
- `CHECK`: 반납일이 대여일보다 빠르거나, 반납일이 있는데 상태가 RENTED로 남아 있는 경우를 막는다.
- `FOREIGN KEY`: 없는 회원이나 없는 책으로는 대여 기록을 만들 수 없다. `ON DELETE RESTRICT`라서 대여 기록이 남은 회원도 지울 수 없다.

## 쿼리 15개

| 번호 | 유형 | 내용 | 결과 | 화면 |
|---|---|---|---|---|
| Q01 | 기본 조회 | 2010년 이후에 나온 책 | [텍스트](results/Q01.txt) | [캡처](results/screenshots/Q01.png) |
| Q02 | 기본 조회 | 저자 이름으로 검색 | [텍스트](results/Q02.txt) | [캡처](results/screenshots/Q02.png) |
| Q03 | 기본 조회 | 최근 30일 대여 기록 | [텍스트](results/Q03.txt) | [캡처](results/screenshots/Q03.png) |
| Q04 | 기본 조회 | 최근 가입한 회원 5명 | [텍스트](results/Q04.txt) | [캡처](results/screenshots/Q04.png) |
| Q05 | INNER JOIN | 아직 반납 안 된 책과 빌린 사람 | [텍스트](results/Q05.txt) | [캡처](results/screenshots/Q05.png) |
| Q06 | INNER JOIN | 김민준 회원의 대여 이력 | [텍스트](results/Q06.txt) | [캡처](results/screenshots/Q06.png) |
| Q07 | LEFT JOIN | 한 번도 안 빌려 간 책 | [텍스트](results/Q07.txt) | [캡처](results/screenshots/Q07.png) |
| Q08 | LEFT JOIN | 분류별 책 목록 (책 없는 분류 포함) | [텍스트](results/Q08.txt) | [캡처](results/screenshots/Q08.png) |
| Q09 | 집계 (COUNT) | 3번 이상 빌린 회원 | [텍스트](results/Q09.txt) | [캡처](results/screenshots/Q09.png) |
| Q10 | 집계 (SUM) | 회원별 연체료 합계 | [텍스트](results/Q10.txt) | [캡처](results/screenshots/Q10.png) |
| Q11 | 집계 (AVG) | 분류별 평균 대여 일수 | [텍스트](results/Q11.txt) | [캡처](results/screenshots/Q11.png) |
| Q12 | 서브쿼리 | 빌린 적 없는 회원 | [텍스트](results/Q12.txt) | [캡처](results/screenshots/Q12.png) |
| Q13 | UPDATE | 기한 지난 대여를 연체로 변경 | [텍스트](results/Q13.txt) | [캡처](results/screenshots/Q13.png) |
| Q14 | DELETE | 탈퇴 신청한 회원 삭제 | [텍스트](results/Q14.txt) | [캡처](results/screenshots/Q14.png) |
| Q15 | 인덱스 | `rental.member_id` 인덱스 | [텍스트](results/Q15.txt) | [캡처](results/screenshots/Q15.png) |

실행 화면 예시 (Q05)

![Q05 실행 화면](results/screenshots/Q05.png)

## 복잡한 쿼리 풀어서 보기

SQL은 SELECT부터 쓰지만 처리되는 순서는 다르다. FROM/JOIN, WHERE, GROUP BY, HAVING, SELECT, ORDER BY 순서로 생각하면 긴 쿼리도 읽을 만하다.

### Q11. 분류별 평균 대여 일수 (JOIN + 집계)

1. **필요한 기록만 남긴다.** 아직 안 돌려준 책은 며칠 빌렸는지 알 수 없다. `WHERE r.returned_at IS NOT NULL`로 거르면 28건 중 21건이 남는다.
2. **분류를 알아낸다.** `rental`에는 책 번호만 있고 분류가 없다. 그래서 `book`을 거쳐 `category`까지 JOIN한다. 이 단계에서는 줄 수가 21건 그대로고, 옆에 분류 이름이 붙는다.
3. **분류별로 묶는다.** `GROUP BY c.id, c.name`을 하면 21건이 8묶음이 된다. 예술은 책이 대여된 적이 없고 여행은 책 자체가 없어서 빠진다.
4. **묶음마다 평균을 낸다.** 역사는 17일, 12일, 18일, 11일이라 58 ÷ 4 = 14.5일이다. [결과](results/Q11.txt)의 역사 줄과 같다.
5. **정렬한다.** 평균이 긴 분류부터 보여준다.

### Q12. 빌린 적 없는 회원 (서브쿼리)

```sql
SELECT m.id, m.name, m.joined_at, m.is_active
FROM member m
WHERE NOT EXISTS (
    SELECT 1 FROM rental r WHERE r.member_id = m.id
)
ORDER BY m.id;
```

1. 바깥 쿼리가 `member`에서 회원을 한 명씩 꺼낸다.
2. 안쪽 쿼리가 그 회원 번호로 된 대여 기록을 찾는다. 안쪽에서 바깥의 `m.id`를 쓰고 있어서 회원마다 조건이 달라진다.
3. 1번 회원은 기록이 있으니 `NOT EXISTS`가 거짓이 되어 빠진다. 9번까지 모두 마찬가지다.
4. 10, 11, 12번은 안쪽 결과가 비어 있어서 참이 되고, 이 세 명이 결과로 나온다.

`SELECT 1`이라고 쓴 건 값이 필요한 게 아니라 줄이 있는지만 보면 되기 때문이다.

### B3-3. 회원별 연체율 (CASE + 집계)

연체는 늦게 반납한 경우와 기한이 지났는데 아직 안 돌려준 경우 두 가지다. 이 둘을 한 번에 처리하려고 식이 길어졌다.

1. `COALESCE(r.returned_at, '2026-12-25')`는 반납일이 NULL이면 오늘 날짜를 대신 쓴다.
2. `CASE WHEN ... > r.due_date THEN 1 ELSE 0 END`로 연체면 1, 아니면 0을 만든다.
3. `SUM`으로 1을 다 더하면 연체 횟수가 된다.
4. 연체 횟수를 `COUNT(*)`로 나누고 100을 곱한다. 정수끼리 나누면 소수점이 잘리기 때문에 `100.0`을 곱했다.

윤채원은 대여가 2건이다. 하나는 기한 하루 전에 반납해서 0, 다른 하나는 12월 16일이 기한인데 아직 안 돌려줘서 1이다. 그래서 1 ÷ 2 = 50%가 된다.

## 공부한 내용

### 엑셀이랑 뭐가 다른가

엑셀도 표를 여러 개 만들 수 있지만 표 사이의 규칙을 지켜 주지는 않는다. 대여 시트에 없는 회원 번호 999를 적어도 그냥 저장되고, 회원 시트에서 김민준을 지워도 대여 시트에는 1번이 그대로 남는다. 날짜 칸에 "다음 주"라고 써도 막지 않는다. DB에서는 앞의 두 가지가 FK에 걸려서 에러가 난다. 직접 해 본 결과는 아래 보너스 2번에 있다.

### PK와 FK

PK는 그 테이블에서 한 줄을 콕 집어낼 때 쓰는 값이라 겹치면 안 된다. FK는 다른 테이블의 PK를 적어 둔 값이고 겹쳐도 된다. `rental`에 `member_id = 1`이 다섯 줄 있는 것처럼, FK가 여러 번 나올 수 있어서 1:N이 된다.

### SELECT, INSERT, UPDATE, DELETE

SELECT는 보기만 하고 나머지 셋은 데이터를 바꾼다. 책을 빌리면 `rental`에 INSERT, 반납하면 그 줄의 반납일을 UPDATE, 탈퇴한 회원을 지울 때 DELETE를 쓴다. UPDATE와 DELETE는 WHERE를 빼먹으면 모든 줄에 적용된다. 그래서 Q13과 Q14는 앞뒤로 SELECT를 넣어 뭐가 바뀌었는지 볼 수 있게 했다.

### INNER JOIN과 LEFT JOIN

INNER JOIN은 양쪽에 다 있는 것만 나온다. LEFT JOIN은 왼쪽 테이블은 전부 나오고, 오른쪽에 짝이 없으면 NULL이 붙는다.

[Q08](results/Q08.txt)을 보면 맨 끝에 `여행 | NULL`이 있다. 여행 분류에 책이 없어서 그렇고, INNER JOIN으로 바꾸면 이 줄은 사라진다. [Q07](results/Q07.txt)은 이 NULL을 거꾸로 이용했다. 책에 대여 기록을 LEFT JOIN한 다음 `r.id IS NULL`만 남기면 한 번도 안 빌려 간 책(이기적 유전자, 데미안, 서양미술사)이 나온다.

### GROUP BY와 집계 함수

GROUP BY는 같은 값을 가진 줄끼리 묶고, 집계 함수는 묶음마다 값을 하나씩 계산한다.

- COUNT는 줄 수를 센다. `COUNT(*)`는 전부 세고 `COUNT(컬럼)`은 NULL을 빼고 센다. `rental`에서 `COUNT(*)`는 28, `COUNT(returned_at)`은 21이다.
- SUM은 값을 더한다. Q10에서 연체료 합계를 낼 때 썼다.
- AVG는 평균이다. Q11에서 대여 일수에 썼다.

WHERE는 묶기 전에 줄을 거르고 HAVING은 묶은 다음에 거른다. "3번 이상 빌린 회원"은 세어 봐야 알 수 있어서 Q09에서 HAVING을 썼다.

### 인덱스

책 뒤에 있는 찾아보기와 비슷하다. 없으면 처음부터 끝까지 넘겨 봐야 하고, 있으면 해당하는 쪽으로 바로 갈 수 있다.

`rental.member_id`에 만든 이유는 회원별 대여 기록을 찾거나 JOIN할 때 계속 쓰이는 컬럼이고, 대여 기록이 네 테이블 중 가장 빨리 늘어날 테이블이라서다. PK와 UNIQUE 컬럼은 SQLite가 알아서 빨리 찾게 해 주지만 FK는 직접 만들어야 한다.

| 1번 회원 찾기 | 실행 계획 | 확인하는 대여 기록 |
|---|---|---|
| 만들기 전 | `SCAN rental` | 28건 전부 |
| 만든 후 | `SEARCH rental USING INDEX idx_rental_member_id` | 1번 회원의 5건 |

지금은 28건밖에 없어서 속도 차이를 느낄 정도는 아니다. 대신 데이터가 늘어날수록 차이가 커진다. 그렇다고 모든 컬럼에 만들면 INSERT나 UPDATE를 할 때마다 인덱스도 같이 고쳐야 해서 오히려 느려질 수 있다.

## 막히기 쉬운 부분과 해결

**FK를 걸었는데도 없는 회원이 들어간다.** SQLite는 예전 버전과의 호환 때문에 FK 검사가 기본으로 꺼져 있다. 끈 상태에서 999번 회원으로 대여를 넣어 보면 에러 없이 들어간다. 테이블에 FOREIGN KEY라고 써 놔서 될 줄 알기 쉬운데, `PRAGMA foreign_keys = ON;`을 접속할 때마다 실행해야 한다. 그래서 모든 SQL 파일 맨 위에 넣었다.

**쿼리를 다시 돌리면 결과가 달라진다.** Q13에서 이미 OVERDUE로 바꾸고 Q14에서 회원을 지웠기 때문이다. 스키마 파일 앞에 `DROP TABLE IF EXISTS`를 넣어 처음부터 다시 만들 수 있게 했다. 지울 때도 FK 때문에 `rental`부터 지워야 한다.

**미반납과 연체를 구분해야 한다.** 반납일이 NULL이라고 다 연체는 아니다. 7건이 미반납이지만 기한이 지난 건 3건이다. Q13의 WHERE에 `returned_at IS NULL`과 `due_date < 오늘`을 같이 넣어야 3건만 바뀐다.

## 보너스

### 1. JOIN과 서브쿼리로 같은 문제 풀기

컴퓨터 책을 빌린 적 있는 회원을 두 가지로 찾아봤다. ([SQL](bonus/bonus1_join_vs_subquery.sql), [JOIN 결과](results/B1-1.txt), [서브쿼리 결과](results/B1-2.txt))

둘 다 6명으로 같다. 다만 JOIN은 대여 기록마다 한 줄씩 나와서 DISTINCT를 빼면 [9줄](results/B1-3.txt)이 된다. 김민준은 컴퓨터 책을 세 번 빌려서 세 줄, 이서연은 두 번이라 두 줄이 나오는 식이다. 서브쿼리는 목록에 있는지만 확인하니까 중복이 없다.

빌린 날짜나 책 제목까지 같이 보여줘야 하면 JOIN이 낫고, 회원만 필요하면 서브쿼리가 읽기 편하다.

### 2. 일부러 에러 내 보기

([SQL](bonus/bonus2_integrity_error.sql))

| 해 본 것 | 나온 에러 | 이유 | 고치는 방법 | 화면 |
|---|---|---|---|---|
| [999번 회원으로 대여 등록](results/B2-1.txt) | `FOREIGN KEY constraint failed` | `member`에 999번이 없다 | 회원을 먼저 등록하거나 [있는 번호로 바꾼다](results/B2-4.txt) | [캡처](results/screenshots/B2-1.png) |
| [대여 기록이 있는 1번 회원 삭제](results/B2-2.txt) | `FOREIGN KEY constraint failed` | 지우면 대여 기록 5건의 주인이 없어진다 | 지우지 말고 `is_active`를 0으로 바꾼다 | [캡처](results/screenshots/B2-2.png) |
| [이미 있는 이메일로 가입](results/B2-3.txt) | `UNIQUE constraint failed: member.email` | 이메일은 겹칠 수 없다 | 다른 이메일을 쓴다 | [캡처](results/screenshots/B2-3.png) |

FK 에러 메시지에는 어느 FK가 문제인지 나오지 않는다. FK가 두 개인 `rental`에서는 회원 번호와 책 번호를 둘 다 확인해 봐야 한다.

### 3. 지표 3개

([SQL](bonus/bonus3_report.sql))

- [월별 대여 건수](results/B3-1.txt): 8월 4건, 9월 5건, 10월 6건, 11월 6건, 12월 7건. 12월은 25일까지만 센 숫자다.
- [많이 빌려 간 책 TOP 5](results/B3-2.txt): 클린 코드가 6번으로 가장 많고 어린 왕자가 4번으로 그다음이다. 인기 있는 책을 더 살지 정할 때 쓸 수 있다.
- [회원별 연체율](results/B3-3.txt): 박도윤과 정하준은 빌릴 때마다 늦어서 100%, 윤채원은 50%다. 반납 알림을 누구에게 먼저 보낼지 정할 때 쓸 수 있다.

## 참고한 자료

- [SQLite 데이터 타입](https://www.sqlite.org/datatype3.html)
- [SQLite 외래 키](https://www.sqlite.org/foreignkeys.html)
- [SQL 논리적 실행 순서 (velog)](https://velog.io/@gggggeun1/SQL-기초3-쿼리-실행-순서)

회원 이름, 이메일, 대여 기록은 연습용으로 지어낸 것이다.
