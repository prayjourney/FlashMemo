import requests
import json
import time

missing = ['a','accuse','advertise','annoy','attach','biscuit','careless','carrot','cheerful','circumstance','cite','confuse','cooker','criterion','criticize','cupboard','curly','decorate','disadvantage','dishonest','downstairs','downwards','eighty','emphasize','enquiry','fashionable','fasten','feather','firstly','folding','frighten','frightened','frightening','glove','govern','grandparent','greet','humorous','i','illustrate','impatient','indoors','ingredient','injure','insect','interrupt','invent','jewellery','kilometre','listener','lorry','maths','multiply','nineteen','ninety','noisy','offend','organizer','outdoors','petrol','poisonous','policeman','practise','pronounce','quotation','recycle','remark','revise','similarity','sock','stair','statistic','summarize','symptom','thirsty','tidy','traveller','trousers','tyre','upwards','waiter','whisper']

results = {}
headers = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'}

for word in missing:
    try:
        url = f"http://dict.iciba.com/dictionary/word/suggestion?word={word}&nums=1"
        resp = requests.get(url, headers=headers, timeout=5)
        data = resp.json()
        
        phonetic = ""
        translation = ""
        
        if data.get('message') and len(data['message']) > 0:
            item = data['message'][0]
            phonetic = item.get('symbol', '')
            means = item.get('means', [])
            if means:
                translation = '; '.join([m.get('part', '') + ' ' + m.get('means', '') for m in means[:2]])
        
        results[word] = {'phonetic': phonetic, 'translation': translation}
        print(f"{word}: {phonetic} | {translation[:40] if translation else 'N/A'}")
        time.sleep(0.2)
    except Exception as e:
        print(f"{word}: ERROR - {e}")
        results[word] = {'phonetic': '', 'translation': ''}

with open('missing_words_iciba.json', 'w', encoding='utf-8') as f:
    json.dump(results, f, ensure_ascii=False, indent=2)

print(f"\nFetched {len([v for v in results.values() if v['translation']])}/{len(missing)} words")
