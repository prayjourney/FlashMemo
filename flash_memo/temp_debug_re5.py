import csv, re

with open('temp_ecdict/ecdict.csv', 'r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    for row in reader:
        if row['word'] == 'clean':
            trans = row.get('translation', '')
            defin = row.get('definition', '')
            combined = trans + defin
            print('test1:', re.search(r"(?:^|\s)(vi\.|vt\.|v\.)", combined))
            print('test2:', re.search(r"vt\.", combined))
            print('test3:', re.search(r"vi\.", combined))
            print('test4:', re.search(r"v\.", combined))
            print('test5:', re.search(r"vt.", combined))
            print('test6:', re.search(r"(?:^|\s)vt\.", combined))
            print('test7:', re.search(r"(?:^|\n)vt\.", combined))
            break
