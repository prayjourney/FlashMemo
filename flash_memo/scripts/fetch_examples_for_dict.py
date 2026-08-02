import sqlite3
import requests
import time
import os
import json
from concurrent.futures import ThreadPoolExecutor, as_completed
from queue import Queue
import threading

DB_PATH = 'assets/dictionary.db'
CHECKPOINT = 'temp/dict_example_progress.json'
MAX_WORKERS = 10
DELAY_PER_THREAD = 0.4
HEADERS = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'}


def fetch_youdao(word):
    """从有道词典获取例句（只取英文）"""
    url = f"https://dict.youdao.com/jsonapi?q={word}"
    try:
        resp = requests.get(url, headers=HEADERS, timeout=10)
        data = resp.json()
        if 'blng_sents_part' in data and 'sentence-pair' in data['blng_sents_part']:
            for p in data['blng_sents_part']['sentence-pair']:
                en = p.get('sentence', '').strip()
                if en and word.lower() in en.lower():
                    return word, en
        return word, None
    except Exception:
        return word, None


def get_pending_words():
    """从数据库获取缺例句的词，按优先级排序"""
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    cursor.execute('''
        SELECT word FROM dict 
        WHERE example IS NULL OR example = ''
        ORDER BY 
            CASE cefr_level 
                WHEN 'a1' THEN 1
                WHEN 'a2' THEN 2
                WHEN 'b1' THEN 3
                WHEN 'b2' THEN 4
                WHEN 'c1' THEN 5
                ELSE 6
            END,
            frequency DESC
    ''')
    words = [row[0] for row in cursor.fetchall()]
    conn.close()
    return words


def db_writer(queue, progress, total_target):
    """后台线程：从队列取结果写入数据库"""
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    batch = []
    last_save = time.time()

    while True:
        item = queue.get()
        if item is None:  # 结束信号
            break
        word, example = item
        batch.append((example, word))
        progress[word] = {'status': 'ok' if example else 'empty'}

        # 每 50 条写入一次
        if len(batch) >= 50:
            cursor.executemany('UPDATE dict SET example = ? WHERE word = ?', batch)
            conn.commit()
            batch = []

        # 每 30 秒保存 checkpoint
        if time.time() - last_save > 30:
            if batch:
                cursor.executemany('UPDATE dict SET example = ? WHERE word = ?', batch)
                conn.commit()
                batch = []
            with open(CHECKPOINT, 'w', encoding='utf-8') as f:
                json.dump(progress, f, ensure_ascii=False)
            last_save = time.time()

    # 收尾
    if batch:
        cursor.executemany('UPDATE dict SET example = ? WHERE word = ?', batch)
        conn.commit()
    with open(CHECKPOINT, 'w', encoding='utf-8') as f:
        json.dump(progress, f, ensure_ascii=False)
    conn.close()


def main():
    # 加载进度
    progress = {}
    if os.path.exists(CHECKPOINT):
        with open(CHECKPOINT, 'r', encoding='utf-8') as f:
            progress = json.load(f)
        print(f"从断点恢复: {len(progress)} 个词已处理")

    # 获取待处理词
    all_pending = get_pending_words()
    pending = [w for w in all_pending if w not in progress]
    print(f"总缺例句词: {len(all_pending)}, 待处理: {len(pending)}")

    if not pending:
        print("所有词已处理完毕!")
        return

    # 启动数据库写入线程
    result_queue = Queue()
    writer_thread = threading.Thread(target=db_writer, args=(result_queue, progress, len(pending)))
    writer_thread.start()

    updated = 0
    empty = 0
    processed = 0
    total_pending = len(pending)
    start_time = time.time()
    print_lock = threading.Lock()

    def process_word(word):
        nonlocal updated, empty, processed
        time.sleep(DELAY_PER_THREAD)
        word, example = fetch_youdao(word)

        result_queue.put((word, example))

        with print_lock:
            processed += 1
            if example:
                updated += 1
            else:
                empty += 1

            if processed % 100 == 0:
                elapsed = time.time() - start_time
                rate = processed / elapsed if elapsed > 0 else 0
                remaining = (total_pending - processed) / rate if rate > 0 else 0
                print(f"  [{processed}/{total_pending}] 成功: {updated}, 无例句: {empty}, "
                      f"速率: {rate:.1f}词/秒, 预计剩余: {remaining/60:.1f}分钟")

    print(f"启动 {MAX_WORKERS} 线程, 每线程间隔 {DELAY_PER_THREAD}秒...")

    with ThreadPoolExecutor(max_workers=MAX_WORKERS) as executor:
        futures = [executor.submit(process_word, word) for word in pending]
        for future in as_completed(futures):
            try:
                future.result()
            except Exception as e:
                print(f"线程错误: {e}")

    # 通知写入线程结束
    result_queue.put(None)
    writer_thread.join()

    # 最终统计
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    cursor.execute("SELECT COUNT(*) FROM dict WHERE example IS NOT NULL AND example != ''")
    total_with_example = cursor.fetchone()[0]
    conn.close()

    print(f"\n{'='*50}")
    print(f"完成! 本次处理: {processed}")
    print(f"成功获取例句: {updated}")
    print(f"无例句: {empty}")
    print(f"数据库中共有例句: {total_with_example}")
    print(f"{'='*50}")


if __name__ == '__main__':
    main()
