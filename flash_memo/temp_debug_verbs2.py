import csv, re

verbs_from_ecdict = set()
with open('temp_ecdict/ecdict.csv', 'r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    for row in reader:
        word = row['word'].strip().lower()
        if ' ' in word or '-' in word or "'" in word:
            continue
        trans = row.get('translation', '')
        defin = row.get('definition', '')
        if re.search(r'(?:^|\s)(vi\.|vt\.|v\.)', trans + defin):
            verbs_from_ecdict.add(word)

for w in ['clean', 'deal', 'dress', 'figure', 'find', 'log', 'rule', 'slow']:
    print(f'{w}: {w in verbs_from_ecdict}')

# 直接检查 clean 的文本
with open('temp_ecdict/ecdict.csv', 'r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    for row in reader:
        if row['word'] == 'clean':
            trans = row.get('translation', '')
            defin = row.get('definition', '')
            combined = trans + defin
            print(f'clean combined: {repr(combined[:100])}')
            print(f'has vt.: {"vt." in combined}')
            print(f'has vi.: {"vi." in combined}')
            print(f'result: {re.search(r"(?:^|\\s)(vi\\.|vt\\.|v\\.)", combined)}')
            break
