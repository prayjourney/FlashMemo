import csv, re

with open('temp_ecdict/ecdict.csv', 'r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    for row in reader:
        if row['word'] == 'clean':
            trans = row.get('translation', '')
            defin = row.get('definition', '')
            combined = trans + defin
            idx = combined.find('vt.')
            print(f'vt. at index: {idx}')
            if idx > 0:
                print(f'char before: {repr(combined[idx-1])}')
                print(f'char before is space: {combined[idx-1].isspace()}')
                print(f'char before is newline: {combined[idx-1] == chr(10)}')
                print(f'char before ord: {ord(combined[idx-1])}')
            idx2 = combined.find('vi.')
            print(f'vi. at index: {idx2}')
            if idx2 > 0:
                print(f'char before: {repr(combined[idx2-1])}')
                print(f'char before ord: {ord(combined[idx2-1])}')
            
            # 测试不同正则
            print(f'search1: {re.search(r"vt\\.", combined)}')
            print(f'search2: {re.search(r"\\nvt\\.", combined)}')
            print(f'search3: {re.search(r"(?:^|\\s)vt\\.", combined)}')
            print(f'search4: {re.search(r"(?:^|\\n)vt\\.", combined)}')
            break
