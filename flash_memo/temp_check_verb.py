import csv
words = ['clean', 'deal', 'dress', 'figure', 'find', 'log', 'rule', 'slow']
with open('temp_ecdict/ecdict.csv', 'r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    for row in reader:
        if row['word'] in words:
            print(f"word: {row['word']}")
            print(f"  trans: {row.get('translation','')[:100]}")
            print(f"  defin: {row.get('definition','')[:100]}")
            print()
