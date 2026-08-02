import requests

url_gb = 'https://raw.githubusercontent.com/open-dict-data/ipa-dict/master/data/en_GB.txt'
url_us = 'https://raw.githubusercontent.com/open-dict-data/ipa-dict/master/data/en_US.txt'

print('Checking if ipa-dict is accessible...')
resp = requests.head(url_gb, timeout=10)
print(f'en_GB.txt: HTTP {resp.status_code}, size={resp.headers.get("content-length", "?")}')

resp = requests.head(url_us, timeout=10)
print(f'en_US.txt: HTTP {resp.status_code}, size={resp.headers.get("content-length", "?")}')
