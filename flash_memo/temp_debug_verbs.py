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
        if re.search(r'\b(vi\.|vt\.|v\.)', trans + defin):
            verbs_from_ecdict.add(word)

print(f'Total verbs: {len(verbs_from_ecdict)}')
print(f'clean in set: {"clean" in verbs_from_ecdict}')
print(f'deal in set: {"deal" in verbs_from_ecdict}')
print(f'dress in set: {"dress" in verbs_from_ecdict}')
print(f'find in set: {"find" in verbs_from_ecdict}')
print(f'log in set: {"log" in verbs_from_ecdict}')
print(f'rule in set: {"rule" in verbs_from_ecdict}')
print(f'slow in set: {"slow" in verbs_from_ecdict}')
