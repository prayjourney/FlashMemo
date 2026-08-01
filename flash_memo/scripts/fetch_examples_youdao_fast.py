import json
import requests
import time
import os
import sys
import threading
from concurrent.futures import ThreadPoolExecutor, as_completed

HEADERS = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'}
CHECKPOINT = 'temp/example_progress.json'
DATA_FILE = 'assets/data/default_words.json'
MAX_WORKERS = 10
DELAY_PER_THREAD = 0.4  # 每个线程请求间隔

def fetch_youdao(word):
    """从有道词典获取例句对"""
    url = f"https://dict.youdao.com/jsonapi?q={word}"
    try:
        resp = requests.get(url, headers=HEADERS, timeout=10)
        data = resp.json()
        pairs = []
        if 'blng_sents_part' in data and 'sentence-pair' in data['blng_sents_part']:
            for p in data['blng_sents_part']['sentence-pair']:
                en = p.get('sentence', '').strip()
                cn = p.get('sentence-translation', '').strip()
                if en and cn and word.lower() in en.lower():
                    pairs.append({'en': en, 'cn': cn})
        return word, pairs
    except Exception as e:
        return word, []

def classify_sentences(pairs):
    """按英文句子长度分类"""
    easy, medium, hard = [], [], []
    for p in pairs:
        wcount = len(p['en'].split())
        if wcount <= 8:
            easy.append(p)
        elif wcount >= 15:
            hard.append(p)
        else:
            medium.append(p)
    return easy, medium, hard

def main():
    print(f"Loading {DATA_FILE}...")
    with open(DATA_FILE, 'r', encoding='utf-8') as f:
        words = json.load(f)
    print(f"Total words: {len(words)}")

    # 构建 word -> entry 映射
    word_map = {entry['term']: entry for entry in words}

    # 加载进度
    progress = {}
    if os.path.exists(CHECKPOINT):
        with open(CHECKPOINT, 'r', encoding='utf-8') as f:
            progress = json.load(f)
        print(f"Resuming from checkpoint: {len(progress)} words already processed")

    # 筛选待处理的词
    pending_words = [entry['term'] for entry in words if entry['term'] not in progress]
    print(f"Pending words: {len(pending_words)}")

    if not pending_words:
        print("All words already processed!")
        return

    updated = 0
    empty = 0
    processed = 0
    total_pending = len(pending_words)
    start_time = time.time()
    lock = threading.Lock()
    last_save = time.time()

    def process_word(word):
        nonlocal updated, empty, processed, last_save
        time.sleep(DELAY_PER_THREAD)
        word, pairs = fetch_youdao(word)

        entry = word_map[word]
        with lock:
            processed += 1
            if pairs:
                easy, medium, hard = classify_sentences(pairs)

                if medium:
                    entry['example_sentence'] = f"{medium[0]['en']}\n{medium[0]['cn']}"
                elif easy:
                    entry['example_sentence'] = f"{easy[0]['en']}\n{easy[0]['cn']}"
                elif hard:
                    entry['example_sentence'] = f"{hard[0]['en']}\n{hard[0]['cn']}"

                if easy:
                    entry['example_easy'] = f"{easy[0]['en']}\n{easy[0]['cn']}"

                if hard:
                    entry['example_hard'] = f"{hard[0]['en']}\n{hard[0]['cn']}"

                updated += 1
                progress[word] = {'status': 'ok', 'pairs': len(pairs)}
            else:
                empty += 1
                progress[word] = {'status': 'empty', 'pairs': 0}

            # 每 100 个保存一次
            if processed % 100 == 0 or time.time() - last_save > 30:
                elapsed = time.time() - start_time
                rate = processed / elapsed if elapsed > 0 else 0
                remaining = (total_pending - processed) / rate if rate > 0 else 0
                print(f"  [{processed}/{total_pending}] Updated: {updated}, Empty: {empty}, Rate: {rate:.1f} words/s, ETA: {remaining/60:.1f} min")

                os.makedirs(os.path.dirname(CHECKPOINT), exist_ok=True)
                with open(CHECKPOINT, 'w', encoding='utf-8') as f:
                    json.dump(progress, f, ensure_ascii=False)
                with open(DATA_FILE, 'w', encoding='utf-8') as f:
                    json.dump(words, f, ensure_ascii=False, indent=2)
                last_save = time.time()

    print(f"Starting with {MAX_WORKERS} workers, delay {DELAY_PER_THREAD}s per thread...")

    with ThreadPoolExecutor(max_workers=MAX_WORKERS) as executor:
        futures = [executor.submit(process_word, word) for word in pending_words]
        for future in as_completed(futures):
            try:
                future.result()
            except Exception as e:
                print(f"Thread error: {e}")

    # 最终保存
    os.makedirs(os.path.dirname(CHECKPOINT), exist_ok=True)
    with open(CHECKPOINT, 'w', encoding='utf-8') as f:
        json.dump(progress, f, ensure_ascii=False)
    with open(DATA_FILE, 'w', encoding='utf-8') as f:
        json.dump(words, f, ensure_ascii=False, indent=2)

    total_processed = len(progress)
    print(f"\n{'='*50}")
    print(f"Done! Total processed: {total_processed}/{len(words)}")
    print(f"Updated with examples: {updated}")
    print(f"Empty (no examples): {empty}")
    print(f"Already existed (skipped): {total_processed - updated - empty}")
    print(f"{'='*50}")

if __name__ == '__main__':
    main()
