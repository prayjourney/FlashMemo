import requests

url = 'https://downloads.tatoeba.org/exports/sentences.csv.bz2'
print(f'HEAD {url}')
resp = requests.head(url, timeout=15)
print(f'Status: {resp.status_code}')
print(f'Content-Length: {resp.headers.get("content-length", "?")}')
print(f'Content-Type: {resp.headers.get("content-type", "?")}')

# 尝试下载前 1KB
print('\nDownloading first 1KB...')
resp = requests.get(url, stream=True, timeout=30)
chunk = next(resp.iter_content(1024))
print(f'First chunk size: {len(chunk)} bytes')
print(f'First 50 bytes: {chunk[:50]}')
