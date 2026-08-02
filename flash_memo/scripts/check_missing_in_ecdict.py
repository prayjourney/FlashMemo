import csv

missing = ['cannot', 'dvd', 'email', 't-shirt', 'based', 'smartphone', 'latest', 'located', 'old-fashioned', 'long-term']

print('=== Checking missing words in ECDICT ===')
found = set()

with open('temp/ecdict.csv', 'r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    for row in reader:
        w = row.get('word', '').lower().strip()
        for m in missing:
            if w == m:
                found.add(m)
                print(f'  {m}: FOUND as "{row.get("word")}"')

for m in missing:
    if m not in found:
        print(f'  {m}: NOT FOUND')

# Check variations
print('\n=== Searching for variations ===')
with open('temp/ecdict.csv', 'r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    for row in reader:
        w = row.get('word', '').lower().strip()
        for m in missing:
            if m not in found:
                variations = [
                    m.replace('-', ''),
                    m.replace('-', ' '),
                    m + 's',
                    m.replace('-', '') + 's',
                ]
                if w in variations:
                    print(f'  {m} -> found as "{row.get("word")}" (freq={row.get("bnc")}/{row.get("frq")})')
                    found.add(m)
