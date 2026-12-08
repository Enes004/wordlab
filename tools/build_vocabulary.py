"""Build offline assets from two OLP CSV files and the Kaikki English JSONL gzip.

Usage: python3 tools/build_vocabulary.py /path/to/downloads
See docs/VOCABULARY.md for sources and the coverage methodology.
"""
import csv
import gzip
import hashlib
import json
import re
import sys
import xml.etree.ElementTree as ET
from collections import Counter, defaultdict
from pathlib import Path

INPUT = Path(sys.argv[1])
OUTPUT = Path(__file__).resolve().parents[1] / "assets" / "vocabulary"
SOURCES = {
    "cefrj": "cefrj-vocabulary-profile-1.5.csv",
    "octanove": "octanove-vocabulary-profile-c1c2-1.0.csv",
}
POS = {
    "adjective": {"adj"}, "adverb": {"adv"}, "conjunction": {"conj"},
    "determiner": {"det", "article"}, "interjection": {"intj"},
    "noun": {"noun", "name"}, "number": {"num"}, "preposition": {"prep", "postp"},
    "pronoun": {"pron"}, "verb": {"verb"}, "modal auxiliary": {"verb"},
    "be-verb": {"verb"}, "do-verb": {"verb"}, "have-verb": {"verb"},
    "infinitive-to": {"particle"}, "vern": {"verb"},
}
# Original Turkish equivalents for a few common function words and source senses.
with (Path(__file__).with_name("vocabulary_overrides.tsv")).open(encoding="utf-8") as stream:
    OVERRIDES = {
        (row["headword"], row["pos"], row["sense"]): row["turkish"]
        for row in csv.DictReader(stream, delimiter="\t")
    }


def normalize(text):
    return " ".join(text.casefold().split())


def valid_translation(text):
    return bool(re.fullmatch(r"[A-Za-zÇĞİÖŞÜçğıöşüÂÎÛâîû]+(?:[ ’'-][A-Za-zÇĞİÖŞÜçğıöşüÂÎÛâîû]+)*", text))


def kenet_index(wanted):
    """Map the first Princeton sense of a headword to Turkish synonym lemmas."""
    literals = defaultdict(list)
    for _, element in ET.iterparse(INPUT / "turkish_wordnet.xml", events=("end",)):
        if element.tag != "SYNSET":
            continue
        words = [node.text.strip() for node in element.findall("./SYNONYM/LITERAL")
                 if node.text and valid_translation(node.text.strip())]
        for link in element.findall("ILR"):
            if link.findtext("TYPE") == "SYNONYM" and link.text.startswith("ENG31-"):
                literals[link.text.strip()].extend(words)
        element.clear()

    index = {}
    for name in ("noun", "verb", "adj", "adv"):
        with (INPUT / "WordNet-3.1" / "dict" / f"index.{name}").open() as stream:
            for line in stream:
                if line.startswith(" "):
                    continue
                fields = line.split()
                word = fields[0].replace("_", " ")
                if word not in wanted:
                    continue
                offset = fields[6 + int(fields[3])]
                part = fields[1]
                matches = literals.get(f"ENG31-{offset}-{part}")
                if not matches and part == "a":
                    matches = literals.get(f"ENG31-{offset}-s")
                if matches:
                    index[word, name] = matches[0]
    return index


def main():
    files = {}
    wanted = set()
    for source, filename in SOURCES.items():
        with (INPUT / filename).open(encoding="utf-8-sig", newline="") as stream:
            files[source] = list(csv.DictReader(stream))
        for row in files[source]:
            wanted.update(normalize(x) for x in row["headword"].split("/"))

    kenet = kenet_index(wanted)
    candidates = defaultdict(list)
    with gzip.open(INPUT / "en.jsonl.gz", "rb") as stream:
        for line in stream:
            # Kaikki writes the word near the start, but field order is unrestricted.
            if b'"lang_code": "tr"' not in line and b'"code": "tr"' not in line and b'"code":"tr"' not in line:
                continue
            item = json.loads(line)
            word = normalize(item.get("word", ""))
            if item.get("lang_code") != "en" or word not in wanted:
                continue
            translations = list(item.get("translations", []))
            for sense in item.get("senses", []):
                note = next(iter(sense.get("glosses", [])), "")
                translations.extend({**t, "sense": t.get("sense") or note}
                                    for t in sense.get("translations", []))
            for translation in translations:
                text = " ".join(translation.get("word", "").split())
                tags = set(translation.get("tags", []))
                if (translation.get("code") == "tr" and valid_translation(text)
                        and not tags.intersection({"obsolete", "archaic", "rare", "dialectal", "misspelling"})):
                    candidates[word, item.get("pos")].append(
                        (text, normalize(translation.get("sense") or ""))
                    )

    for source, rows in files.items():
        result = []
        seen = set()
        raw, duplicates, translated, manual = (Counter() for _ in range(4))
        for row in rows:
            head, pos, level = (row[k].strip() for k in ("headword", "pos", "CEFR"))
            note = row.get("notes", "").strip()
            raw[level] += 1
            identity = normalize(head), pos, normalize(note)
            key = (*identity, level)
            if key in seen:
                duplicates[level] += 1
                continue
            seen.add(key)
            meaning = OVERRIDES.get(identity)
            kind = "original" if meaning else None
            english = head.split("/")[0].strip()
            if meaning:
                manual[level] += 1
            else:
                for spelling in head.split("/"):
                    matches = [
                        text for part in sorted(POS.get(pos, ()))
                        for text, gloss in candidates[normalize(spelling), part]
                        if not note or gloss == normalize(note)
                    ]
                    if matches:
                        english, meaning, kind = spelling.strip(), matches[0], "wiktionary"
                        break
            if not meaning and not note:
                for spelling in head.split("/"):
                    matches = [kenet[normalize(spelling), part] for part in sorted(POS.get(pos, ()))
                               if (normalize(spelling), part) in kenet]
                    if matches:
                        english, meaning, kind = spelling.strip(), matches[0], "kenet"
                        break
            if meaning:
                translated[level] += 1
            stable = hashlib.sha256(json.dumps(key, ensure_ascii=False).encode()).hexdigest()
            result.append({
                "key": f"{source}:{stable}", "headword": head, "english": english,
                "turkish": meaning, "level": level, "pos": pos, "sense": note,
                "translationSource": kind,
            })
        with (OUTPUT / f"{source}.json").open("w", encoding="utf-8") as stream:
            stream.write("[\n")
            stream.write(",\n".join(json.dumps(row, ensure_ascii=False, separators=(",", ":")) for row in result))
            stream.write("\n]\n")
        for level in sorted(raw):
            print(level, "raw", raw[level], "duplicates", duplicates[level],
                  "translated", translated[level], "original", manual[level])


if __name__ == "__main__":
    main()
