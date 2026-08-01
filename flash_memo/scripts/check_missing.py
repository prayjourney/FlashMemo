import json

words = ['cake', 'correct', 'decide', 'the', 'golf', 'herself', 'lab', 'lady', 'noisy', 'ship', 'skin', 'prisoner', 'seed', 'union', 'scream']
with open('assets/data/default_words.json', 'r', encoding='utf-8') as f:
    data = json.load(f)
word_map = {w['term'].lower(): w for w in data}
for w in words:
    entry = word_map.get(w.lower(), {})
    ex = entry.get('example_sentence', '')
    easy = entry.get('example_easy', '')
    hard = entry.get('example_hard', '')
    status = f"sentence={'有' if ex else '无'}, easy={'有' if easy else '无'}, hard={'有' if hard else '无'}"
    print(f"{w}: {status}")

# 统计当前example_hard覆盖率
total = len(data)
has_hard = sum(1 for w in data if w.get('example_hard', '').strip())
has_easy = sum(1 for w in data if w.get('example_easy', '').strip())
has_sentence = sum(1 for w in data if w.get('example_sentence', '').strip())
print(f"\n总计: {total}")
print(f"example_sentence: {has_sentence} ({has_sentence/total*100:.1f}%)")
print(f"example_easy: {has_easy} ({has_easy/total*100:.1f}%)")
print(f"example_hard: {has_hard} ({has_hard/total*100:.1f}%)")
