import json
import requests
import time
import os
import sys

HEADERS = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'}
CHECKPOINT = 'temp/example_progress.json'
DATA_FILE = 'assets/data/default_words.json'
BATCH_SIZE = 50
DELAY = 0.3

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
                # 确保例句包含目标单词（不区分大小写）
                if en and cn and word.lower() in en.lower():
                    pairs.append({'en': en, 'cn': cn})
        return pairs
    except Exception as e:
        print(f"  Error fetching {word}: {e}")
        return []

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

def save_progress(progress, words):
    """保存进度和更新后的数据"""
    os.makedirs(os.path.dirname(CHECKPOINT), exist_ok=True)
    with open(CHECKPOINT, 'w', encoding='utf-8') as f:
        json.dump(progress, f, ensure_ascii=False)
    with open(DATA_FILE, 'w', encoding='utf-8') as f:
        json.dump(words, f, ensure_ascii=False, indent=2)

def main():
    print(f"Loading {DATA_FILE}...")
    with open(DATA_FILE, 'r', encoding='utf-8') as f:
        words = json.load(f)
    print(f"Total words: {len(words)}")

    # 加载进度
    progress = {}
    if os.path.exists(CHECKPOINT):
        with open(CHECKPOINT, 'r', encoding='utf-8') as f:
            progress = json.load(f)
        print(f"Resuming from checkpoint: {len(progress)} words already processed")

    updated = 0
    empty = 0
    start_time = time.time()

    for i, entry in enumerate(words):
        word = entry['term']

        # 跳过已处理的
        if word in progress:
            continue

        print(f"[{i+1}/{len(words)}] {word}...", end=' ', flush=True)
        pairs = fetch_youdao(word)

        if pairs:
            easy, medium, hard = classify_sentences(pairs)

            # 填充 example_sentence (medium 优先)
            if medium:
                entry['example_sentence'] = f"{medium[0]['en']}\n{medium[0]['cn']}"
            elif easy:
                entry['example_sentence'] = f"{easy[0]['en']}\n{easy[0]['cn']}"
            elif hard:
                entry['example_sentence'] = f"{hard[0]['en']}\n{hard[0]['cn']}"

            # 填充 example_easy
            if easy:
                entry['example_easy'] = f"{easy[0]['en']}\n{easy[0]['cn']}"

            # 填充 example_hard
            if hard:
                entry['example_hard'] = f"{hard[0]['en']}\n{hard[0]['cn']}"

            updated += 1
            progress[word] = {'status': 'ok', 'pairs': len(pairs), 'easy': len(easy), 'medium': len(medium), 'hard': len(hard)}
            print(f"OK ({len(pairs)} pairs)")
        else:
            empty += 1
            progress[word] = {'status': 'empty', 'pairs': 0}
            print("EMPTY")

        # 每 BATCH_SIZE 个保存一次
        if (i + 1) % BATCH_SIZE == 0:
            elapsed = time.time() - start_time
            rate = (i + 1) / elapsed if elapsed > 0 else 0
            remaining = (len(words) - i - 1) / rate if rate > 0 else 0
            save_progress(progress, words)
            print(f"  -> Checkpoint saved. Updated: {updated}, Empty: {empty}, Rate: {rate:.1f} words/s, ETA: {remaining/60:.1f} min")

        time.sleep(DELAY)

    # 最终保存
    save_progress(progress, words)

    total_processed = len(progress)
    print(f"\n{'='*50}")
    print(f"Done! Total processed: {total_processed}/{len(words)}")
    print(f"Updated with examples: {updated}")
    print(f"Empty (no examples): {empty}")
    print(f"Already existed (skipped): {total_processed - updated - empty}")
    print(f"{'='*50}")

if __name__ == '__main__':
    main()
