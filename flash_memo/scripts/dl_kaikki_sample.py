import requests

url = 'https://kaikki.org/dictionary/English/kaikki.org-dictionary-English.jsonl'
resp = requests.get(url, stream=True, timeout=30)
with open('temp/kaikki_sample.jsonl', 'wb') as f:
    for chunk in resp.iter_content(chunk_size=8192):
        f.write(chunk)
        if f.tell() > 50000:
            break
    size = f.tell()
print('Downloaded', size, 'bytes')
