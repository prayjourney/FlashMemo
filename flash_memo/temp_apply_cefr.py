import sqlite3
from collections import Counter

db = sqlite3.connect('assets/dictionary.db')
c = db.cursor()

# 建立单词到 cefr_level 的映射
c.execute("SELECT word, cefr_level FROM dict WHERE word NOT LIKE '% %'")
word_cefr = {row[0].lower(): row[1] for row in c.fetchall()}

cefr_score = {'a1': 1, 'a2': 2, 'b1': 3, 'b2': 4, 'c1': 5, None: 0, '': 0}
score_name = {1: 'a1', 2: 'a2', 3: 'b1', 4: 'b2', 5: 'c1'}

# 常见虚词列表（不计入最高 cefr 计算）
function_words = {'to', 'of', 'in', 'on', 'at', 'for', 'with', 'by', 'from', 
                  'up', 'out', 'off', 'down', 'over', 'away', 'back', 'into', 
                  'about', 'as', 'through', 'around', 'across', 'along', 'against',
                  'without', 'within', 'under', 'above', 'below', 'between', 'among',
                  'and', 'or', 'but', 'nor', 'yet', 'so'}

def infer_cefr(word):
    """推断词组的 CEFR 等级"""
    parts = word.lower().replace("'", '').split()
    
    # 取实词（非虚词）的 cefr，如果没有实词则取全部
    scores = [cefr_score.get(word_cefr.get(p, None), 0) for p in parts if p not in function_words]
    if not scores:
        scores = [cefr_score.get(word_cefr.get(p, None), 0) for p in parts]
    
    max_score = max(scores) if scores else 0
    
    # 基础等级 = 最高单词等级 + 1
    base = max_score + 1 if max_score > 0 else 3  # 无数据默认 b1
    
    # 3 词以上再升一级
    if len(parts) >= 3:
        base += 1
    
    # 上限 c1
    base = min(base, 5)
    
    return score_name[base]

# 获取所有词组
c.execute("SELECT id, word, cefr_level, collins, oxford FROM dict WHERE word LIKE '% %'")
rows = c.fetchall()

updated = 0
preview = []
distribution = Counter()

for row_id, word, current_cefr, collins, oxford in rows:
    # 规则 1: oxford=1 或 collins=1 → b1
    if oxford == '1' or collins == '1':
        new_cefr = 'b1'
    # 规则 2: collins=2 → b2
    elif collins == '2':
        new_cefr = 'b2'
    # 规则 3: collins>=3 → c1
    elif collins and collins.isdigit() and int(collins) >= 3:
        new_cefr = 'c1'
    # 规则 4: 无 collins/oxford，推断
    else:
        new_cefr = infer_cefr(word)
    
    distribution[new_cefr] += 1
    
    if new_cefr != current_cefr:
        c.execute("UPDATE dict SET cefr_level = ? WHERE id = ?", (new_cefr, row_id))
        updated += 1
        if len(preview) < 20:
            preview.append(f'{word}: {current_cefr} → {new_cefr}')

db.commit()

print(f'更新 {updated} / {len(rows)} 个词组')
print('\n=== 新分布 ===')
for lvl in ['a1', 'a2', 'b1', 'b2', 'c1']:
    print(f'  {lvl}: {distribution[lvl]}')

print('\n=== 变更预览 ===')
for p in preview:
    print(f'  {p}')

db.close()
