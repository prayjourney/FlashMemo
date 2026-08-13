import sqlite3
db = sqlite3.connect('assets/dictionary.db')
c = db.cursor()
c.execute("SELECT word, translation FROM dict WHERE word = 'clean up'")
print(c.fetchone())
db.close()

import csv
with open('temp_ecdict/ecdict.csv', 'r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    for row in reader:
        if row['word'] == 'clean':
            print('clean in ecdict')
            break
