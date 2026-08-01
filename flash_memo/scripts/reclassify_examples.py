import json

DATA_FILE = 'assets/data/default_words.json'

def main():
    with open(DATA_FILE, 'r', encoding='utf-8') as f:
        words = json.load(f)

    added_hard = 0
    added_easy = 0

    for entry in words:
        ex = entry.get('example_sentence', '').strip()
        if not ex:
            continue

        en_part = ex.split('\n')[0].strip()
        wcount = len(en_part.split())

        # 新阈值: easy <= 8, hard >= 12
        if wcount >= 12 and not entry.get('example_hard', '').strip():
            entry['example_hard'] = ex
            added_hard += 1

        if wcount <= 8 and not entry.get('example_easy', '').strip():
            entry['example_easy'] = ex
            added_easy += 1

    with open(DATA_FILE, 'w', encoding='utf-8') as f:
        json.dump(words, f, ensure_ascii=False, indent=2)

    # 统计
    total = len(words)
    has_sentence = sum(1 for w in words if w.get('example_sentence', '').strip())
    has_easy = sum(1 for w in words if w.get('example_easy', '').strip())
    has_hard = sum(1 for w in words if w.get('example_hard', '').strip())

    print(f"Reclassification done!")
    print(f"  Added to example_hard: {added_hard}")
    print(f"  Added to example_easy: {added_easy}")
    print(f"\nFinal stats:")
    print(f"  example_sentence: {has_sentence} ({has_sentence/total*100:.1f}%)")
    print(f"  example_easy: {has_easy} ({has_easy/total*100:.1f}%)")
    print(f"  example_hard: {has_hard} ({has_hard/total*100:.1f}%)")

if __name__ == '__main__':
    main()
