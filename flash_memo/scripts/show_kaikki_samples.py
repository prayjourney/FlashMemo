import requests
import json

url = 'https://kaikki.org/dictionary/English/kaikki.org-dictionary-English.jsonl'

target_words = {'hello', 'world', 'organise', 'criticise', 'emphasise', 'significantly', 'dvd', 'nhs'}
found = {}

print('Fetching sample entries from kaikki...')
resp = requests.get(url, stream=True, timeout=60)

for line in resp.iter_lines():
    if not line:
        continue
    data = json.loads(line.decode('utf-8'))
    word = data.get('word', '')
    if word.lower() in target_words and word.lower() not in found:
        found[word.lower()] = data
        print(f'\n{"="*60}')
        print(f'WORD: {word}')
        print(f'{"="*60}')
        # 只打印关键字段
        slim = {
            'word': data.get('word'),
            'pos': data.get('pos'),
            'sounds': data.get('sounds', [])[:5],
            'etymology_text': data.get('etymology_text', '')[:100] if data.get('etymology_text') else None,
        }
        print(json.dumps(slim, ensure_ascii=False, indent=2))
        if len(found) >= len(target_words):
            break

print(f'\nFound {len(found)} words')
