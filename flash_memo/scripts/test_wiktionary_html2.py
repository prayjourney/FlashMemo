import requests, re

headers = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'}

url = 'https://en.wiktionary.org/wiki/hello'
resp = requests.get(url, headers=headers, timeout=10)
html = resp.text

# 找所有包含 /.../ 的 span 标签
matches = re.findall(r'<span[^>]*>([^<]*\[[^\]]+\][^<]*)</span>', html)
print('Bracket matches:', matches[:10])

# 找 /phonetic/ 格式
matches2 = re.findall(r'<span[^>]*>(/[^/]+/)</span>', html)
print('Slash matches:', matches2[:10])

# 看实际的 pronunciation 部分
prons = re.findall(r'Pronunciation.*?(?=<h2|<h3)', html, re.S)
if prons:
    print('Pronunciation section:', prons[0][:1000])
