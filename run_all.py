"""SQL을 처음부터 전부 실행하고 결과를 results/ 폴더에 저장한다.

python run_all.py        전체 실행
python run_all.py Q05    전체를 실행하고 Q05 결과를 화면에도 출력
"""
import re
import sqlite3
import sys
import unicodedata
from pathlib import Path

ROOT = Path(__file__).resolve().parent
DB = ROOT / "library.db"
RESULTS = ROOT / "results"


def width(text):
    """한글처럼 폭이 넓은 글자는 2칸으로 센다."""
    return sum(2 if unicodedata.east_asian_width(c) in "WF" else 1 for c in text)


def table(cursor):
    rows = [["NULL" if v is None else str(v) for v in row] for row in cursor]
    head = [d[0] for d in cursor.description]
    sizes = [max(width(r[i]) for r in [head] + rows) for i in range(len(head))]

    def line(row):
        return " | ".join(v + " " * (s - width(v)) for v, s in zip(row, sizes)).rstrip()

    body = [line(head), "-+-".join("-" * s for s in sizes)] + [line(r) for r in rows]
    return "\n".join(body + [f"({len(rows)}행)"])


def statements(sql):
    """SQL 텍스트를 문장 단위로 나눈다."""
    buffer = ""
    for text in sql.splitlines(keepends=True):
        buffer += text
        if sqlite3.complete_statement(buffer):
            yield buffer.strip()
            buffer = ""


def run_block(conn, sql):
    out = []
    for stmt in statements(sql):
        out.append(stmt)
        try:
            cur = conn.execute(stmt)
            if cur.description:
                out.append("\n[실행 결과]\n" + table(cur))
            elif cur.rowcount >= 0:
                out.append(f"\n[실행 결과] {cur.rowcount}행 변경됨")
            else:
                out.append("\n[실행 결과] 완료")
        except sqlite3.IntegrityError as error:
            out.append(f"\n[에러 발생] {error}")
        out.append("")
    return "\n".join(out).rstrip() + "\n"


def main():
    target = sys.argv[1] if len(sys.argv) > 1 else None
    DB.unlink(missing_ok=True)
    RESULTS.mkdir(exist_ok=True)
    conn = sqlite3.connect(DB, isolation_level=None)
    for name in ("01_schema.sql", "02_seed.sql"):
        conn.executescript((ROOT / "sql" / name).read_text(encoding="utf-8"))

    counts = [f"{t}: {conn.execute(f'SELECT COUNT(*) FROM {t}').fetchone()[0]}행"
              for t in ("category", "member", "book", "rental")]
    (RESULTS / "00_row_counts.txt").write_text(
        "샘플 데이터 입력 직후 테이블별 행 수\n" + "\n".join(counts) + "\n", encoding="utf-8")

    files = [ROOT / "sql" / "03_queries.sql", *sorted((ROOT / "bonus").glob("*.sql"))]
    for path in files:
        # '-- [Q01]' 같은 표시를 기준으로 쿼리를 나눈다.
        parts = re.split(r"(?m)^(?=-- \[(?:Q|B)\d)", path.read_text(encoding="utf-8"))
        for block in parts[1:]:
            name = re.match(r"-- \[([^\]]+)\]", block).group(1)
            block = re.split(r"(?m)^-- -{5,}", block)[0]  # 다음 구역 제목은 제외
            result = run_block(conn, block)
            (RESULTS / f"{name}.txt").write_text(result, encoding="utf-8")
            if target is None:
                print(f"{name} 저장")
            elif target == name:
                print(result)
    conn.close()


if __name__ == "__main__":
    main()
