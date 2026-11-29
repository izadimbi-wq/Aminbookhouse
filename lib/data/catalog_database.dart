
    
  
#!/usr/bin/env python3
"""
Apply the Aminbookhouse shared-summary correction to catalog_seed.json.

Run from the repository root:
    python tools/update_blood_and_heart_summaries.py
"""
import json
from pathlib import Path

SEED_PATH = Path("assets/data/catalog_seed.json")
TARGET_PERSIAN_TITLE = "خون دلی که لعل شد"
SUMMARY = (
    "خاطرات حضرت آیت‌الله العظمی شهید سیّد علی خامنه‌ای"
    "(قدس‌الله‌نفسه‌الزکیه) از زندانها و تبعید دوران مبارزات انقلاب اسلامی"
)

def main() -> None:
    if not SEED_PATH.is_file():
        raise SystemExit(f"فایل پیدا نشد: {SEED_PATH}")

    with SEED_PATH.open("r", encoding="utf-8") as file:
        catalog = json.load(file)

    records = catalog.get("records")
    if not isinstance(records, list):
        raise SystemExit("ساختار catalog_seed.json معتبر نیست: records باید آرایه باشد.")

    matches = [
        record for record in records
        if isinstance(record, dict)
        and (record.get("persianTitle") or "").strip() == TARGET_PERSIAN_TITLE
    ]

    if not matches:
        raise SystemExit(
            f'هیچ رکوردی با عنوان فارسی دقیق "{TARGET_PERSIAN_TITLE}" پیدا نشد.'
        )

    for record in matches:
        record["summaryText"] = SUMMARY

    temporary_path = SEED_PATH.with_suffix(".json.tmp")
    with temporary_path.open("w", encoding="utf-8", newline="\n") as file:
        json.dump(catalog, file, ensure_ascii=False, indent=2)
        file.write("\n")

    temporary_path.replace(SEED_PATH)
    print(f"انجام شد: خلاصه {len(matches)} رکورد به‌روزرسانی شد.")
    print(f"فایل اصلاح‌شده: {SEED_PATH}")
    print("رکوردهای دیگر و سایر فیلدها بدون تغییر باقی مانده‌اند.")

if __name__ == "__main__":
    main()

