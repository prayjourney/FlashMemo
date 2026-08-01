import json
import requests
import time
import os

HEADERS = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'}
DATA_FILE = 'assets/data/default_words.json'

# 15个缺失例句的单词
MISSING_WORDS = ['cake', 'correct', 'decide', 'the', 'golf', 'herself', 'lab', 'lady', 'noisy', 'ship', 'skin', 'prisoner', 'seed', 'union', 'scream']

# 手动补充4个API确实无返回的词
MANUAL_EXAMPLES = {
    'the': {
        'en': 'The sun rises in the east.',
        'cn': '太阳从东方升起。'
    },
    'skin': {
        'en': 'She has sensitive skin.',
        'cn': '她的皮肤很敏感。'
    },
    'prisoner': {
        'en': 'The prisoner was released after ten years.',
        'cn': '那名囚犯在十年后获释。'
    },
    'union': {
        'en': 'The workers formed a union to protect their rights.',
        'cn': '工人们组成工会来保护自己的权益。'
    }
}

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
        return pairs
    except Exception as e:
        print(f"  Error fetching {word}: {e}")
        return []

def classify_sentences(pairs):
    """按英文句子长度分类: easy<=8, hard>=12, medium=9-11"""
    easy, medium, hard = [], [], []
    for p in pairs:
        wcount = len(p['en'].split())
        if wcount <= 8:
            easy.append(p)
        elif wcount >= 12:
            hard.append(p)
        else:
            medium.append(p)
    return easy, medium, hard

def main():
    print(f"Loading {DATA_FILE}...")
    with open(DATA_FILE, 'r', encoding='utf-8') as f:
        words = json.load(f)
    word_map = {entry['term']: entry for entry in words}

    updated = 0
    manual = 0

    for word in MISSING_WORDS:
        entry = word_map[word]
        pairs = fetch_youdao(word)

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

            print(f"{word}: OK ({len(pairs)} pairs, easy={len(easy)}, medium={len(medium)}, hard={len(hard)})")
            updated += 1
        elif word in MANUAL_EXAMPLES:
            # 使用手动例句
            ex = MANUAL_EXAMPLES[word]
            entry['example_sentence'] = f"{ex['en']}\n{ex['cn']}"
            wcount = len(ex['en'].split())
            if wcount <= 8:
                entry['example_easy'] = f"{ex['en']}\n{ex['cn']}"
            elif wcount >= 12:
                entry['example_hard'] = f"{ex['en']}\n{ex['cn']}"
            print(f"{word}: MANUAL ({wcount} words)")
            manual += 1
        else:
            print(f"{word}: STILL EMPTY")

        time.sleep(0.5)

    # 保存
    with open(DATA_FILE, 'w', encoding='utf-8') as f:
        json.dump(words, f, ensure_ascii=False, indent=2)

    print(f"\nDone! Updated from API: {updated}, Manual: {manual}")

if __name__ == '__main__':
    main()
