import csv, re

with open('temp_ecdict/ecdict.csv', 'r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    for row in reader:
        if row['word'] == 'clean':
            trans = row.get('translation', '')
            defin = row.get('definition', '')
            combined = trans + defin
            print('char at 30-35:', repr(combined[30:36]))
            print('char 32:', repr(combined[32]))
            print('char 33:', repr(combined[33]))
            print('is 32 wordchar:', combined[32].isalnum())
            print('is 33 wordchar:', combined[33].isalnum())
            print('search vt:', re.search(r'vt\.', combined))
            print('search bvt:', re.search(r'\bvt\.', combined))
            print('search bvi:', re.search(r'\bvi\.', combined))
            print('search bv:', re.search(r'\bv\.', combined))
            print('search group:', re.search(r'\b(vi\.|vt\.|v\.)', combined))
            break
