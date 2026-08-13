import requests, os

url = 'https://downloads.tatoeba.org/exports/links.csv.bz2'
out = r'C:\Users\zgy-io\Desktop\2\links.csv.bz2'

headers = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'}

print('Checking URL...')
resp = requests.head(url, headers=headers, timeout=30, allow_redirects=True)
print(f'Status: {resp.status_code}')
print(f'Content-Length: {resp.headers.get("content-length")}')
print(f'Content-Type: {resp.headers.get("content-type")}')

if resp.status_code == 200:
    size = int(resp.headers.get('content-length', 0))
    print(f'Expected size: {size/1024/1024:.1f} MB')
    print('Downloading...')
    resp = requests.get(url, headers=headers, stream=True, timeout=300)
    with open(out, 'wb') as f:
        downloaded = 0
        for chunk in resp.iter_content(chunk_size=8192):
            if chunk:
                f.write(chunk)
                downloaded += len(chunk)
                if downloaded % (50*1024*1024) == 0:
                    print(f'  {downloaded/1024/1024:.0f} MB / {size/1024/1024:.0f} MB')
    print(f'Done: {os.path.getsize(out)/1024/1024:.1f} MB')
else:
    print('Download failed')
