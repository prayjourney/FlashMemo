import requests, json, re

headers = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'}

# Wiktionary API 获取页面 wikitext
test_words = ['hello', 'world', 'organise', 'criticise', 'dvd', 'nhs', 'significantly']

for word in test_words:
    try:
        url = f'https://en.wiktionary.org/w/api.php?action=parse&page={word}&prop=wikitext&format=json'
        resp = requests.get(url, headers=headers, timeout=10)
        data = resp.json()
        wikitext = data.get('parse', {}).get('wikitext', {}).get('*', '')

        # 提取 IPA
        # Wiktionary 格式: {{IPA|en|/ipa/}} 或 {{IPA|en|/ipa/|/ipa2/}}
        ipas = re.findall(r'\{\{IPA\|en\|([^}]+)\}\}', wikitext)

        # 也找 {{a|UK}} {{IPA|...}} 格式
        uk_ipas = re.findall(r'\{\{a\|UK\}\}.*?\{\{IPA\|en\|([^}]+)\}\}', wikitext, re.S)
        us_ipas = re.findall(r'\{\{a\|US\}\}.*?\{\{IPA\|en\|([^}]+)\}\}', wikitext, re.S)

        print(f'{word}:')
        print(f'  all IPAs: {ipas}')
        print(f'  UK: {uk_ipas}')
        print(f'  US: {us_ipas}')
    except Exception as e:
        print(f'{word}: ERROR - {e}')
