"""성경 역본 JSON을 앱 형식(assets/bible/*.json)으로 변환합니다.

원본
  - https://github.com/thiagobodruk/bible (json/ 폴더)
      ko_krv.json : 개역한글 (Korean Revised Version, 1961)
      en_kjv.json : King James Version
  - https://ebible.org (퍼블릭 도메인, *_vpl.zip 안의 *_vpl.txt "GEN 1:1 본문" 형식)
      eng-web_vpl.txt : World English Bible
      eng-asv_vpl.txt : American Standard Version (1901)

앱 형식은 [{"abbrev", "name", "chapters": [[절, ...], ...]}, ...] 66권 배열입니다.
책 이름은 앱에서 한글 이름으로 통일하므로 여기서는 원본 값을 그대로 둡니다.

사용법:
  python3 tool/convert_bible.py <원본.json> <출력.json>
"""

import json
import sys


# eBible.org VPL 파일의 66권 코드 (외경 등 그 밖의 책은 건너뜀)
VPL_BOOKS = (
    "GEN EXO LEV NUM DEU JOS JDG RUT 1SA 2SA 1KI 2KI 1CH 2CH EZR NEH EST JOB "
    "PSA PRO ECC SOL ISA JER LAM EZE DAN HOS JOE AMO OBA JON MIC NAH HAB ZEP "
    "HAG ZEC MAL MAT MAR LUK JOH ACT ROM 1CO 2CO GAL EPH PHI COL 1TH 2TH 1TI "
    "2TI TIT PHM HEB JAM 1PE 2PE 1JO 2JO 3JO JUD REV"
).split()


def read_vpl(src_path: str) -> list:
    """VPL 텍스트를 thiagobodruk 형식(66권 배열)으로 읽는다. 빠진 절은 빈 문자열로 자리를 지킨다."""
    chapters = {code: {} for code in VPL_BOOKS}
    with open(src_path, encoding="utf-8-sig") as f:
        for line in f:
            head, _, text = line.rstrip("\n").partition(" ")
            if head not in chapters:
                continue
            ref, _, text = text.partition(" ")
            c, v = (int(n) for n in ref.split(":"))
            chapters[head].setdefault(c, {})[v] = text.strip()
    books = []
    for code in VPL_BOOKS:
        chs = chapters[code]
        books.append({
            "abbrev": code.lower(),
            "name": code,
            "chapters": [
                [chs[c].get(v, "") for v in range(1, max(chs[c]) + 1)]
                for c in range(1, max(chs) + 1)
            ],
        })
    return books


def convert(src_path: str, out_path: str) -> None:
    if src_path.endswith(".txt"):
        data = read_vpl(src_path)
    else:
        with open(src_path, encoding="utf-8-sig") as f:
            data = json.load(f)

    if not isinstance(data, list) or len(data) != 66:
        raise SystemExit(f"66권 배열이 아닙니다: {src_path}")

    books = []
    for i, book in enumerate(data):
        chapters = book.get("chapters")
        if not isinstance(chapters, list) or not chapters:
            raise SystemExit(f"{i + 1}번째 권에 장 데이터가 없습니다")
        books.append(
            {
                "abbrev": str(book.get("abbrev", "")),
                "name": str(book.get("name", "")),
                "chapters": [
                    [str(v or "").strip() for v in chapter] for chapter in chapters
                ],
            }
        )

    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(books, f, ensure_ascii=False, separators=(",", ":"))

    chapter_count = sum(len(b["chapters"]) for b in books)
    verse_count = sum(len(c) for b in books for c in b["chapters"])
    print(f"{out_path}: 66권, {chapter_count}장, {verse_count}절")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    convert(sys.argv[1], sys.argv[2])
