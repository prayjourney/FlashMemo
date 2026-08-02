import csv

with open('temp/ecdict.csv', 'r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    for row in reader:
        w = row.get('word', '').lower().strip()
        if w == 'located':
            print(f"Found: word={row.get('word')}, bnc={repr(row.get('bnc'))}, frq={repr(row.get('frq'))}")
            bnc = int(row.get('bnc', '0') or '0')
            frq = int(row.get('frq', '0') or '0')
            print(f"  bnc_int={bnc}, frq_int={frq}, composite={(bnc+frq)//2}")
            break

# Count how many entries have composite <= 43452
entries = []
with open('temp/ecdict.csv', 'r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    for row in reader:
        w = row.get('word', '').strip()
        if not w or w.startswith('-') or w.startswith("'"):
            continue
        try:
            bnc = int(row.get('bnc', '0') or '0')
        except:
            bnc = 999999
        try:
            frq = int(row.get('frq', '0') or '0')
        except:
            frq = 999999
        if bnc == 0 and frq == 0:
            continue
        if bnc == 0:
            comp = frq
        elif frq == 0:
            comp = bnc
        else:
            comp = (bnc + frq) // 2
        entries.append((w.lower(), comp))

entries.sort(key=lambda x: x[1])
print(f"\nTotal valid entries: {len(entries)}")

# Find located's rank
for i, (w, comp) in enumerate(entries):
    if w == 'located':
        print(f"located rank: {i+1}, composite: {comp}")
        break

# Check threshold at rank 50000
if len(entries) >= 50000:
    print(f"Threshold at rank 50000: {entries[49999]}")
    print(f"Words just above threshold: {entries[50000:50005]}")
