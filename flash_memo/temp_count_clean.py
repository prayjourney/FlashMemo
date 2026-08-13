import csv
count = 0
for path in ['temp_ecdict/ecdict.csv', 'temp/ecdict.csv']:
    with open(path, 'r', encoding='utf-8') as f:
        reader = csv.DictReader(f)
        for row in reader:
            if row['word'] == 'clean':
                count += 1
                if count <= 3:
                    print(f'{path} #{count}: {row["word"]} -> {row["translation"][:40]}')
print(f'Total clean entries: {count}')
