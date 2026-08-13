import json

# 读取现有 default_words
with open('assets/data/default_words.json', 'r', encoding='utf-8') as f:
    existing = json.load(f)

print(f'Existing words: {len(existing)}')

# 读取新词组
with open('temp_phrases_for_default.json', 'r', encoding='utf-8') as f:
    phrases = json.load(f)

print(f'New phrases: {len(phrases)}')

# 合并
existing.extend(phrases)

print(f'Total after merge: {len(existing)}')

# 写回
with open('assets/data/default_words.json', 'w', encoding='utf-8') as f:
    json.dump(existing, f, ensure_ascii=False, indent=2)

print('Done.')
