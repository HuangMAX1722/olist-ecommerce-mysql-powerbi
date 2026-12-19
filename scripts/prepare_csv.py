"""把 data/raw 下的 Olist CSV 去掉表头，输出到 data/processed/。

为什么需要这一步：
    MySQL 8.4.9（Windows）实测 LOAD DATA LOCAL INFILE 搭配 IGNORE 1 ROWS 时，
    会把表头之后的第 1 行数据也一起跳过（每张表少 1 行），
    因此统一在这里用二进制方式去掉首行（保留原文件换行符与引号格式），
    sql/import.sql 中直接全量导入，不再使用 IGNORE。

用法：
    python scripts/prepare_csv.py
"""

from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RAW_DIR = ROOT / "data" / "raw"
PROCESSED_DIR = ROOT / "data" / "processed"


def main() -> None:
    PROCESSED_DIR.mkdir(parents=True, exist_ok=True)
    for src in sorted(RAW_DIR.glob("*.csv")):
        data = src.read_bytes()
        newline_pos = data.find(b"\n")
        if newline_pos == -1:
            raise ValueError(f"文件没有换行符，无法去表头: {src.name}")
        dst = PROCESSED_DIR / src.name
        dst.write_bytes(data[newline_pos + 1:])
        print(f"{src.name}: 已去表头 -> {dst.relative_to(ROOT)}")


if __name__ == "__main__":
    main()