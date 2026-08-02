import requests, json

headers = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'}

test_words = ['hello', 'world', 'organise', 'criticise', 'emphasise', 'dvd', 'nhs', 'yeltsin', 'significantly']

for word in test_words:
    try:
        url = f'https://en.wiktionary.org/api/rest_v1/page/definition/{word}'
        resp = requests.get(url, headers=headers, timeout=10)
        if resp.status_code == 200:
            data = resp.json()
            print(f'\n{word}:')
            if 'en' in data:
                for item in data['en']:
                    if 'pronunciations' in item:
                        for p in item['pronunciations']:
                            if 'ipa' in p:
                                print(f'  IPA: {p["ipa"]}')
                    else:
                        print(json.dumps(data['en'][:1], indent=2)[:500])
                        break
        else:
            print(f'{word}: HTTP {resp.status_code}')
    except Exception as e:
        print(f'{word}: ERROR - {e}')
