import requests
import json
import time
import sqlite3

missing = ['a','accuse','advertise','annoy','attach','biscuit','careless','carrot','cheerful','circumstance','cite','confuse','cooker','criterion','criticize','cupboard','curly','decorate','disadvantage','dishonest','downstairs','downwards','eighty','emphasize','enquiry','fashionable','fasten','feather','firstly','folding','frighten','frightened','frightening','glove','govern','grandparent','greet','humorous','i','illustrate','impatient','indoors','ingredient','injure','insect','interrupt','invent','jewellery','kilometre','listener','lorry','maths','multiply','nineteen','ninety','noisy','offend','organizer','outdoors','petrol','poisonous','policeman','practise','pronounce','quotation','recycle','remark','revise','similarity','sock','stair','statistic','summarize','symptom','thirsty','tidy','traveller','trousers','tyre','upwards','waiter','whisper']

results = {}
headers = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'}

for word in missing:
    try:
        url = f"https://dict.youdao.com/jsonapi?q={word}"
        resp = requests.get(url, headers=headers, timeout=10)
        data = resp.json()
        
        phonetic = ""
        translation = ""
        
        # 尝试提取音标
        if 'ec' in data and 'word' in data['ec'] and data['ec']['word']:
            wdata = data['ec']['word'][0]
            if 'phone' in wdata:
                phonetic = wdata['phone']
            elif 'ukphone' in wdata:
                phonetic = wdata['ukphone']
        
        # 尝试提取中文释义
        if 'ec' in data and 'word' in data['ec'] and data['ec']['word']:
            trs = []
            for w in data['ec']['word']:
                if 'trs' in w:
                    for tr in w['trs']:
                        if 'tr' in tr and isinstance(tr['tr'], list):
                            for t in tr['tr']:
                                if 'l' in t and 'i' in t['l']:
                                    trs.append(t['l']['i'][0] if isinstance(t['l']['i'], list) else t['l']['i'])
            if trs:
                translation = '; '.join(trs[:3])
        
        # 备用：从 simple 字段提取
        if not translation and 'simple' in data and 'word' in data['simple']:
            translation = '; '.join(data['simple']['word'][:3])
        
        results[word] = {'phonetic': phonetic, 'translation': translation}
        print(f"{word}: {phonetic} | {translation[:50] if translation else 'N/A'}")
        time.sleep(0.3)
    except Exception as e:
        print(f"{word}: ERROR - {e}")
        results[word] = {'phonetic': '', 'translation': ''}

with open('missing_words_youdao.json', 'w', encoding='utf-8') as f:
    json.dump(results, f, ensure_ascii=False, indent=2)

print(f"\nFetched {len([v for v in results.values() if v['translation']])}/{len(missing)} words")
