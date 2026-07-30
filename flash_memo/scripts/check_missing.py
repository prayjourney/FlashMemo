import sqlite3
conn = sqlite3.connect('../assets/dictionary.db')
cursor = conn.cursor()

missing = ['a','accuse','advertise','annoy','attach','biscuit','careless','carrot','cheerful','circumstance','cite','confuse','cooker','criterion','criticize','cupboard','curly','decorate','disadvantage','dishonest','downstairs','downwards','eighty','emphasize','enquiry','fashionable','fasten','feather','firstly','folding','frighten','frightened','frightening','glove','govern','grandparent','greet','humorous','i','illustrate','impatient','indoors','ingredient','injure','insect','interrupt','invent','jewellery','kilometre','listener','lorry','maths','multiply','nineteen','ninety','noisy','offend','organizer','outdoors','petrol','poisonous','policeman','practise','pronounce','quotation','recycle','remark','revise','similarity','sock','stair','statistic','summarize','symptom','thirsty','tidy','traveller','trousers','tyre','upwards','waiter','whisper']

for w in missing:
    cursor.execute('SELECT word FROM dict WHERE word = ? COLLATE NOCASE', (w,))
    row = cursor.fetchone()
    if row:
        print(f'FOUND: {w} -> {row[0]}')
    else:
        cursor.execute('SELECT word FROM dict WHERE word LIKE ?', (w + '%',))
        rows = cursor.fetchall()
        if rows:
            print(f'MISSING: {w} -> similar: {[r[0] for r in rows[:3]]}')
        else:
            print(f'MISSING: {w}')

conn.close()
