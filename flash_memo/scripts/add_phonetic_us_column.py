import sqlite3

conn = sqlite3.connect('assets/dictionary.db')
cursor = conn.cursor()

# 检查是否已有 phonetic_us
cursor.execute("PRAGMA table_info(dict)")
cols = [c[1] for c in cursor.fetchall()]

if 'phonetic_us' not in cols:
    cursor.execute('ALTER TABLE dict ADD COLUMN phonetic_us TEXT')
    conn.commit()
    print('Added phonetic_us column')
else:
    print('phonetic_us already exists')

# 验证
cursor.execute("PRAGMA table_info(dict)")
for c in cursor.fetchall():
    if c[1] in ('phonetic', 'phonetic_us'):
        print(f'  {c[1]}: {c[2]}')

conn.close()
