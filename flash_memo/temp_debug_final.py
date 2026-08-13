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
        combined = trans + defin
        if re.search(r'(?:^|\s)(vi\.|vt\.|v\.)', combined):
            verbs_from_ecdict.add(word)
        if word == 'clean':
            print(f'clean combined repr: {repr(combined[:80])}')
            print(f'clean in verbs: {word in verbs_from_ecdict}')
            print(f'result: {re.search(r"(?:^|\s)(vi\.|vt\.|v\.)", combined)}')

print(f'Total verbs: {len(verbs_from_ecdict)}')
print(f'clean in set: {"clean" in verbs_from_ecdict}')
