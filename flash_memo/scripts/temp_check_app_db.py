import sqlite3
c = sqlite3.connect('assets/data/app.db')
print('tables:', [t[0] for t in c.execute("SELECT name FROM sqlite_master WHERE type='table'").fetchall()])
c.close()
