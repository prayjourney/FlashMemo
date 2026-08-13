import json

with open('assets/data/default_words.json', 'r', encoding='utf-8') as f:
    data = json.load(f)

print(f'Total items: {len(data)}')

# 统计词组数量
phrases = [d for d in data if ' ' in d['term']]
print(f'Phrases: {len(phrases)}')

# 按级别分布
from collections import Counter
levels = Counter(d['cefr_level'] for d in phrases)
print(f'Phrase levels: {dict(levels)}')

# 按词性分布
pos = Counter()
for d in phrases:
    trans = d['definition']
    if trans.startswith('v. '):
        pos['v.'] += 1
    elif trans.startswith('n. '):
        pos['n.'] += 1
    elif trans.startswith('adv. '):
        pos['adv.'] += 1
    elif trans.startswith('prep. '):
        pos['prep.'] += 1
    elif trans.startswith('adj. '):
        pos['adj.'] += 1
    elif trans.startswith('phr. '):
        pos['phr.'] += 1
    else:
        pos['other'] += 1
print(f'Phrase POS: {dict(pos)}')

# 有例句的词组
with_ex = [d for d in phrases if d.get('example_sentence')]
print(f'Phrases with example: {len(with_ex)}')

# 抽样
import random
print('\n=== 抽样20个词组 ===')
for d in random.sample(phrases, 20):
    ex = d.get('example_sentence', '')
    print(f"  {d['term']} ({d['cefr_level']}) — {d['definition'][:40]}... | ex: {ex[:50]}...")
