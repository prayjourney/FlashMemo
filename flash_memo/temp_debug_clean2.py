import csv, re

with open('temp_ecdict/ecdict.csv', 'r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    for row in reader:
        if row['word'] == 'clean':
            trans = row.get('translation', '')
            defin = row.get('definition', '')
            combined = trans + defin
            print('combined:', repr(combined[:200]))
            print('search result:', re.search(r'\b(vi\.|vt\.|v\.)', combined))
            print('search vt:', re.search(r'vt\.', combined))
            print('search vi:', re.search(r'vi\.', combined))
            break
