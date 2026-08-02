import requests
import json

url = 'https://kaikki.org/dictionary/English/kaikki.org-dictionary-English.jsonl'
resp = requests.get(url, stream=True, timeout=60)

lines = []
for line in resp.iter_lines():
    if line:
        lines.append(line.decode('utf-8'))
        if len(lines) >= 5:
            break

for i, line in enumerate(lines):
    data = json.loads(line)
    word = data.get('word', '')
    print(f'\n{"="*60}')
    print(f'ENTRY {i+1}: {word}')
    print(f'{"="*60}')
    # 精简输出关键字段
    slim = {
        'word': data.get('word'),
        'pos': data.get('pos'),
        'sounds': data.get('sounds', [])[:5],
        'forms': data.get('forms', [])[:3],
        'etymology_text': data.get('etymology_text', '')[:80] if data.get('etymology_text') else None,
    }
    print(json.dumps(slim, ensure_ascii=False, indent=2))
