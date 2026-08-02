import sqlite3
conn = sqlite3.connect('assets/dictionary.db')
cursor = conn.cursor()
cursor.execute("SELECT name FROM sqlite_master WHERE type='table'")
print('Tables:', cursor.fetchall())
cursor.execute('PRAGMA table_info(dict)')
cols = cursor.fetchall()
print('\nColumns in dict table:')
for c in cols:
    print(f'  {c[1]}: {c[2]}')

# Check if cefr_level exists and sample data
has_cefr = any(c[1] == 'cefr_level' for c in cols)
print(f'\nHas cefr_level column: {has_cefr}')
if has_cefr:
    cursor.execute("SELECT word, cefr_level FROM dict WHERE cefr_level IS NOT NULL AND cefr_level != '' LIMIT 5")
    print('Sample words with CEFR:')
    for row in cursor.fetchall():
        print(f'  {row[0]}: {row[1]}')
    cursor.execute("SELECT cefr_level, COUNT(*) FROM dict WHERE cefr_level IS NOT NULL AND cefr_level != '' GROUP BY cefr_level")
    print('\nCEFR distribution:')
    for row in cursor.fetchall():
        print(f'  {row[0]}: {row[1]}')
conn.close()
