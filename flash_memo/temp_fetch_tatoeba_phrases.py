import sqlite3, bz2, re, time
from collections import defaultdict

DB_PATH = 'assets/dictionary.db'
DATA_DIR = r'C:\Users\zgy-io\Desktop\2'

function_words = {'to', 'of', 'in', 'on', 'at', 'for', 'with', 'by', 'from',
                  'up', 'out', 'off', 'down', 'over', 'away', 'back', 'into',
                  'about', 'as', 'through', 'around', 'across', 'along', 'against',
                  'without', 'within', 'under', 'above', 'below', 'between', 'among',
                  'and', 'or', 'but', 'the', 'a', 'an'}

def get_first_keyword(phrase):
    """获取词组的首个实词作为索引键"""
    for w in phrase.lower().replace("'", '').split():
        if w not in function_words:
            return w
    return phrase.lower().split()[0]

# 1. 从数据库读取词组
print('Loading phrases from database...')
db = sqlite3.connect(DB_PATH)
c = db.cursor()
c.execute("SELECT word FROM dict WHERE word LIKE '% %'")
phrases = [row[0] for row in c.fetchall()]
print(f'Total phrases: {len(phrases)}')

# 2. 建立首词索引
keyword_index = defaultdict(list)
for phrase in phrases:
    kw = get_first_keyword(phrase)
    keyword_index[kw].append(phrase)

print(f'Unique keywords: {len(keyword_index)}')

# 3. 读取 cmn-eng links: eng_id -> cmn_id
print('Loading cmn-eng links...')
eng_to_cmn = {}
with bz2.open(f'{DATA_DIR}/cmn-eng_links.tsv.bz2', 'rt', encoding='utf-8') as f:
    for line in f:
        parts = line.strip().split('\t')
        if len(parts) >= 2:
            cmn_id, eng_id = parts[0], parts[1]
            if eng_id not in eng_to_cmn:
                eng_to_cmn[eng_id] = cmn_id

print(f'Links loaded: {len(eng_to_cmn)}')

# 4. 读取 cmn sentences: cmn_id -> text
print('Loading cmn sentences...')
cmn_text = {}
with bz2.open(f'{DATA_DIR}/cmn_sentences.tsv.bz2', 'rt', encoding='utf-8') as f:
    for line in f:
        parts = line.strip().split('\t')
        if len(parts) >= 3:
            cmn_text[parts[0]] = parts[2]

print(f'CMN sentences: {len(cmn_text)}')

# 5. 预编译词组正则
phrase_patterns = {}
for phrase in phrases:
    phrase_patterns[phrase] = re.compile(r'\b' + re.escape(phrase.lower()) + r'\b')

# 6. 遍历 eng sentences，匹配词组
print('Scanning eng sentences...')
phrase_to_best = {}  # phrase -> (eng_text, cmn_text, len)

word_regex = re.compile(r"[a-zA-Z']+")
start = time.time()
total = 0
matched_any = 0

with bz2.open(f'{DATA_DIR}/eng_sentences.tsv.bz2', 'rt', encoding='utf-8') as f:
    for line in f:
        total += 1
        parts = line.strip().split('\t')
        if len(parts) < 3:
            continue
        eng_id, eng_text = parts[0], parts[2]

        # 提取句子中的单词
        words = set(word_regex.findall(eng_text.lower()))

        found = False
        for word in words:
            if word not in keyword_index:
                continue
            for phrase in keyword_index[word]:
                pattern = phrase_patterns[phrase]
                if pattern.search(eng_text.lower()):
                    # 找到匹配，获取中文
                    cmn_id = eng_to_cmn.get(eng_id)
                    if cmn_id and cmn_id in cmn_text:
                        cn = cmn_text[cmn_id]
                        plen = len(eng_text)
                        if phrase not in phrase_to_best or plen < phrase_to_best[phrase][2]:
                            phrase_to_best[phrase] = (eng_text, cn, plen)
                        found = True
                        break  # 一个句子只匹配一个词组（取最短）
            if found:
                break

        if found:
            matched_any += 1

        if total % 200000 == 0:
            elapsed = time.time() - start
            print(f'  {total:,} sentences, {matched_any:,} matched, {len(phrase_to_best)} phrases covered, {elapsed:.0f}s')

print(f'\nDone scanning: {total:,} sentences, {matched_any:,} matched')
print(f'Phrases with examples: {len(phrase_to_best)} / {len(phrases)}')

# 7. 更新数据库
print('Updating database...')
updated = 0
for phrase, (eng, cn, _) in phrase_to_best.items():
    example = f"{eng}\n{cn}"
    c.execute("UPDATE dict SET example = ? WHERE word = ?", (example, phrase))
    updated += 1

db.commit()

# 8. 统计
c.execute("SELECT COUNT(*) FROM dict WHERE word LIKE '% %' AND example IS NOT NULL AND example != ''")
with_ex = c.fetchone()[0]
print(f'Updated: {updated}')
print(f'Total phrases with example: {with_ex} / {len(phrases)}')

db.close()
