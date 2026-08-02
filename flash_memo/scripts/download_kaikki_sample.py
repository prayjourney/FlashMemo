import requests, json

url = 'https://kaikki.org/dictionary/English/kaikki.org-dictionary-English.jsonl'

print('Downloading first 5 lines of kaikki data...')
resp = requests.get(url, stream=True, timeout=30)
lines = []
for chunk in resp.iter_lines():
    if chunk:
        lines.append(chunk.decode('utf-8'))
        if len(lines) >= 5:
            break

for i, line in enumerate(lines):
    data = json.loads(line)
    word = data.get('word', '?')
    sounds = data.get('sounds', [])
    ipas = [(s.get('ipa', '?'), s.get('tags', [])) for s in sounds if 'ipa' in s]
    print(f'\n{word}: {ipas[:5]}')
