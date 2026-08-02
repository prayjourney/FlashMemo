import csv
import os

CSV_PATH = 'temp/ecdict.csv'

if not os.path.exists(CSV_PATH):
    print(f'File not found: {CSV_PATH}')
    exit(1)

print('Analyzing ECDICT...')

total = 0
has_phonetic = 0
has_definition = 0
has_translation = 0
has_pos = 0
has_collins = 0
has_oxford = 0
has_tag = 0
has_bnc = 0
has_frq = 0
has_exchange = 0

collins_dist = {}
tag_dist = {}
oxford_count = 0
bnc_values = []
frq_values = []

sample_rows = []

with open(CSV_PATH, 'r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    for row in reader:
        total += 1
        if row.get('phonetic', '').strip(): has_phonetic += 1
        if row.get('definition', '').strip(): has_definition += 1
        if row.get('translation', '').strip(): has_translation += 1
        if row.get('pos', '').strip(): has_pos += 1
        if row.get('collins', '').strip(): has_collins += 1
        if row.get('oxford', '').strip(): has_oxford += 1
        if row.get('tag', '').strip(): has_tag += 1
        if row.get('bnc', '').strip(): has_bnc += 1
        if row.get('frq', '').strip(): has_frq += 1
        if row.get('exchange', '').strip(): has_exchange += 1

        if row.get('oxford', '').strip() == '1':
            oxford_count += 1

        c = row.get('collins', '').strip()
        if c:
            collins_dist[c] = collins_dist.get(c, 0) + 1

        t = row.get('tag', '').strip()
        if t:
            for tag in t.split():
                tag_dist[tag] = tag_dist.get(tag, 0) + 1

        try:
            bnc = int(row.get('bnc', '0') or '0')
            if bnc > 0:
                bnc_values.append(bnc)
        except:
            pass

        try:
            frq = int(row.get('frq', '0') or '0')
            if frq > 0:
                frq_values.append(frq)
        except:
            pass

        if total <= 5:
            sample_rows.append(row)

        if total % 50000 == 0:
            print(f'  Processed {total} rows...')

print(f'\n=== Total Rows: {total} ===')
print(f'Has phonetic: {has_phonetic} ({has_phonetic/total*100:.1f}%)')
print(f'Has definition: {has_definition} ({has_definition/total*100:.1f}%)')
print(f'Has translation: {has_translation} ({has_translation/total*100:.1f}%)')
print(f'Has pos: {has_pos} ({has_pos/total*100:.1f}%)')
print(f'Has collins: {has_collins} ({has_collins/total*100:.1f}%)')
print(f'Has oxford: {has_oxford} ({has_oxford/total*100:.1f}%)')
print(f'  Oxford=1: {oxford_count}')
print(f'Has tag: {has_tag} ({has_tag/total*100:.1f}%)')
print(f'Has bnc: {has_bnc} ({has_bnc/total*100:.1f}%)')
print(f'Has frq: {has_frq} ({has_frq/total*100:.1f}%)')
print(f'Has exchange: {has_exchange} ({has_exchange/total*100:.1f}%)')

print(f'\n=== Collins Distribution ===')
for k in sorted(collins_dist.keys(), key=lambda x: int(x) if x.isdigit() else 0):
    print(f'  {k} star: {collins_dist[k]}')

print(f'\n=== Tag Distribution (top 20) ===')
for k, v in sorted(tag_dist.items(), key=lambda x: -x[1])[:20]:
    print(f'  {k}: {v}')

if bnc_values:
    bnc_values.sort()
    print(f'\n=== BNC Frequency ===')
    print(f'  Min: {bnc_values[0]}, Max: {bnc_values[-1]}')
    print(f'  Median: {bnc_values[len(bnc_values)//2]}')
    print(f'  Top 10000 threshold: {bnc_values[9999] if len(bnc_values) > 9999 else "N/A"}')
    print(f'  Top 50000 threshold: {bnc_values[49999] if len(bnc_values) > 49999 else "N/A"}')

if frq_values:
    frq_values.sort()
    print(f'\n=== FRQ Frequency ===')
    print(f'  Min: {frq_values[0]}, Max: {frq_values[-1]}')
    print(f'  Median: {frq_values[len(frq_values)//2]}')
    print(f'  Top 10000 threshold: {frq_values[9999] if len(frq_values) > 9999 else "N/A"}')
    print(f'  Top 50000 threshold: {frq_values[49999] if len(frq_values) > 49999 else "N/A"}')

print(f'\n=== Sample Rows ===')
for row in sample_rows[:3]:
    print(f'  word={row.get("word")}, phonetic={row.get("phonetic")[:30] if row.get("phonetic") else ""}, translation={row.get("translation")[:60] if row.get("translation") else ""}, collins={row.get("collins")}, oxford={row.get("oxford")}, tag={row.get("tag")}, bnc={row.get("bnc")}, frq={row.get("frq")}')
