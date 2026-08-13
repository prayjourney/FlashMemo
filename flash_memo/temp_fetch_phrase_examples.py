import sqlite3, requests, time, json, os
from collections import Counter

DB_PATH = 'assets/dictionary.db'
CHECKPOINT = 'temp/phrase_example_progress.json'
HEADERS = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'}
DELAY = 0.35

def fetch_youdao(word):
    """从有道获取双语例句"""
    url = f"https://dict.youdao.com/jsonapi?q={word.replace(' ', '+')}"
    try:
        resp = requests.get(url, headers=HEADERS, timeout=10)
        data = resp.json()
        pairs = []
        if 'blng_sents_part' in data and 'sentence-pair' in data['blng_sents_part']:
            for p in data['blng_sents_part']['sentence-pair']:
                en = p.get('sentence', '').strip()
                cn = p.get('sentence-translation', '').strip()
                # 确保包含完整词组
                if en and cn and word.lower() in en.lower():
                    pairs.append((en, cn))
        return pairs
    except Exception as e:
        return []

def select_best(pairs, word):
    """选最短且包含词组的例句"""
    best = None
    best_len = float('inf')
    for en, cn in pairs:
        if len(en) < best_len:
            best_len = len(en)
            best = (en, cn)
    return best

def main(batch_size=500):
    db = sqlite3.connect(DB_PATH)
    c = db.cursor()

    # 加载进度
    progress = {}
    if os.path.exists(CHECKPOINT):
        with open(CHECKPOINT, 'r', encoding='utf-8') as f:
            progress = json.load(f)
        print(f'恢复进度: {len(progress)} 个已处理')

    # 获取待处理的词组（按优先级排序）
    c.execute("""
        SELECT id, word, cefr_level, collins, oxford
        FROM dict
        WHERE word LIKE '% %'
          AND (example IS NULL OR example = '')
        ORDER BY
          CASE WHEN collins = '1' OR oxford = '1' THEN 0 ELSE 1 END,
          CASE cefr_level
            WHEN 'a2' THEN 0
            WHEN 'b1' THEN 1
            WHEN 'b2' THEN 2
            WHEN 'c1' THEN 3
            ELSE 4
          END,
          CASE WHEN collins IS NOT NULL AND collins != '' THEN 0 ELSE 1 END
    """)
    rows = c.fetchall()
    
    # 过滤掉已处理的
    todo = [(id_, word, cefr, collins, oxford) for id_, word, cefr, collins, oxford in rows if word not in progress]
    print(f'待处理: {len(todo)} / {len(rows)}')

    updated = 0
    empty = 0
    start = time.time()

    for i, (row_id, word, cefr, collins, oxford) in enumerate(todo[:batch_size]):
        pairs = fetch_youdao(word)
        best = select_best(pairs, word) if pairs else None

        if best:
            en, cn = best
            example = f"{en}\n{cn}"
            c.execute("UPDATE dict SET example = ? WHERE id = ?", (example, row_id))
            updated += 1
            progress[word] = {'status': 'ok', 'pairs': len(pairs)}
        else:
            empty += 1
            progress[word] = {'status': 'empty', 'pairs': 0}

        if (i + 1) % 50 == 0:
            db.commit()
            elapsed = time.time() - start
            rate = (i + 1) / elapsed
            print(f'  [{i+1}/{min(batch_size, len(todo))}] OK:{updated} Empty:{empty} Rate:{rate:.1f}/s')

        time.sleep(DELAY)

    db.commit()

    # 保存进度
    with open(CHECKPOINT, 'w', encoding='utf-8') as f:
        json.dump(progress, f, ensure_ascii=False)

    # 统计
    c.execute("SELECT COUNT(*) FROM dict WHERE word LIKE '% %' AND example IS NOT NULL AND example != ''")
    total_with_ex = c.fetchone()[0]
    db.close()

    print(f'\n本批完成: {batch_size} 个')
    print(f'  成功: {updated}, 无例句: {empty}')
    print(f'  词组累计有例句: {total_with_ex} / 8028')
    print(f'  耗时: {time.time()-start:.0f}s')

if __name__ == '__main__':
    import sys
    batch = int(sys.argv[1]) if len(sys.argv) > 1 else 500
    main(batch)
