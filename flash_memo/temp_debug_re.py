import csv, re

with open('temp_ecdict/ecdict.csv', 'r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    for row in reader:
        if row['word'] == 'clean':
            trans = row.get('translation', '')
            defin = row.get('definition', '')
            combined = trans + defin
            idx = combined.find('vt.')
            substring = combined[idx:idx+3]
            print(f'substring: {repr(substring)}')
            print(f'search vt\\.: {re.search(r"vt\\.", substring)}')
            print(f'search vt\\. in combined: {re.search(r"vt\\.", combined)}')
            print(f'search . in combined: {re.search(r"vt.", combined)}')
            print(f'search v t .: {re.search(r"v t \\.", combined)}')
            break
