import csv

with open('temp_ecdict/ecdict.csv', 'r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    for row in reader:
        if row['word'] == 'clean':
            trans = row.get('translation', '')
            defin = row.get('definition', '')
            combined = trans + defin
            idx = combined.find('vt.')
            print(f'idx: {idx}')
            print(f'chars at idx: {repr(combined[idx:idx+10])}')
            for i in range(idx, idx+5):
                print(f'  [{i}] = {repr(combined[i])} ord={ord(combined[i])}')
            break
