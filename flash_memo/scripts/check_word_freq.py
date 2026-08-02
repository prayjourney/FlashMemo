import csv

words = ['cannot', 'dvd', 'email', 't-shirt', 'based', 'smartphone', 'latest', 'located', 'old-fashioned', 'long-term']

with open('temp/ecdict.csv', 'r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    for row in reader:
        w = row.get('word', '').lower().strip()
        if w in words:
            print(f"{row.get('word')}: bnc={row.get('bnc')}, frq={row.get('frq')}, oxford={row.get('oxford')}, collins={row.get('collins')}")
