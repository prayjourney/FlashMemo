import requests
import json

HEADERS = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'}

# 测试几个词
test_words = ['hello', 'world', 'beautiful', 'apple', 'knitted']

for word in test_words:
    # 爱词霸 suggest API
    url = f"https://dict-mobile.iciba.com/interface/index.php?c=word&m=getsuggest&nums=1&is_need_mean=1&word={word}"
    try:
        resp = requests.get(url, headers=HEADERS, timeout=10)
        data = resp.json()
        print(f"\n{word}:")
        print(json.dumps(data, ensure_ascii=False, indent=2)[:800])
    except Exception as e:
        print(f"{word}: ERROR - {e}")
