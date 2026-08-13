import requests, os

dst = r'C:\Users\zgy-io\Desktop\2'
files = [
    ('https://downloads.tatoeba.org/exports/per_language/eng/eng_sentences.tsv.bz2', 'eng_sentences.tsv.bz2'),
    ('https://downloads.tatoeba.org/exports/per_language/cmn/cmn_sentences.tsv.bz2', 'cmn_sentences.tsv.bz2'),
    ('https://downloads.tatoeba.org/exports/per_language/cmn/cmn-eng_links.tsv.bz2', 'cmn-eng_links.tsv.bz2'),
]

headers = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'}

for url, filename in files:
    out = os.path.join(dst, filename)
    if os.path.exists(out) and os.path.getsize(out) > 1000:
        print(f'{filename}: {os.path.getsize(out)/1024:.1f} KB (exists)')
        continue
    print(f'Downloading {filename}...')
    resp = requests.get(url, headers=headers, stream=True, timeout=120)
    with open(out, 'wb') as f:
        for chunk in resp.iter_content(chunk_size=8192):
            if chunk:
                f.write(chunk)
    print(f'  Done: {os.path.getsize(out)/1024:.1f} KB')

print('All done')
