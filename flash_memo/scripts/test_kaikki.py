import requests

# kaikki.org 提供从 Wiktionary 提取的 JSON lines 数据
url = 'https://kaikki.org/dictionary/English/kaikki.org-dictionary-English.jsonl'

print('Checking kaikki English dictionary...')
resp = requests.head(url, timeout=15)
print(f'HTTP {resp.status_code}')
print(f'Content-Length: {resp.headers.get("content-length", "?")} bytes')
print(f'Content-Type: {resp.headers.get("content-type", "?")}')
