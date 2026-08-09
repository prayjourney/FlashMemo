import sqlite3
c = sqlite3.connect('assets/dictionary.db')
r = c.execute("SELECT word, phonetic, definition, translation, example, cefr_level FROM dict WHERE word='trousers'").fetchone()
print('Result:', r)
c.close()
