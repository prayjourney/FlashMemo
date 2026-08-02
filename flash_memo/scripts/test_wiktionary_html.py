import requests, re

headers = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'}

test_words = ['hello', 'world', 'organise', 'criticise', 'emphasise', 'dvd', 'nhs', 'yeltsin', 'significantly']

for word in test_words:
    try:
        url = f'https://en.wiktionary.org/wiki/{word}'
        resp = requests.get(url, headers=headers, timeout=10)
        if resp.status_code == 200:
            html = resp.text
            # 找 IPA
            ipas = re.findall(r'<span class="IPA">([^<]+)</span>', html)
            # 找英音/美音标识
            uk_match = re.search(r'British.*?<span class="IPA">([^<]+)</span>', html, re.S|re.I)
            us_match = re.search(r'American.*?<span class="IPA">([^<]+)</span>', html, re.S|re.I)
            print(f'{word}:')
            print(f'  all IPAs: {ipas[:5]}')
            print(f'  UK hint: {uk_match.group(1) if uk_match else None}')
            print(f'  US hint: {us_match.group(1) if us_match else None}')
        else:
            print(f'{word}: HTTP {resp.status_code}')
    except Exception as e:
        print(f'{word}: ERROR - {e}')
