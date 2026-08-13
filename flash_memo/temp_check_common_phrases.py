import csv
import re

ECDICT_CSV = 'temp/ecdict.csv'

# 常见词组列表（手动整理的常用搭配）
common_phrases = [
    # Phrasal verbs
    'give up', 'take off', 'turn on', 'turn off', 'look after', 'look for',
    'look forward to', 'get up', 'get on', 'get off', 'put on', 'put off',
    'take care of', 'come back', 'go away', 'sit down', 'stand up',
    'wake up', 'grow up', 'pick up', 'set up', 'break down', 'catch up',
    'check in', 'check out', 'clean up', 'come across', 'come up with',
    'cut down', 'deal with', 'die out', 'do away with', 'dress up',
    'drop off', 'eat out', 'fall behind', 'fall out', 'figure out',
    'fill in', 'fill out', 'find out', 'get along', 'get away',
    'get back', 'get by', 'get in', 'get into', 'get out',
    'get over', 'get rid of', 'get through', 'give away', 'give back',
    'give in', 'give out', 'go ahead', 'go back', 'go by',
    'go down', 'go off', 'go on', 'go out', 'go over',
    'go through', 'hand in', 'hand out', 'hang on', 'hang up',
    'head for', 'hold on', 'hurry up', 'join in', 'keep on',
    'keep up', 'kick out', 'lay off', 'leave out', 'let down',
    'lie down', 'live on', 'log in', 'log on', 'look into',
    'look out', 'look over', 'look up', 'make out', 'make up',
    'mix up', 'move in', 'move out', 'pay back', 'pay off',
    'point out', 'pull over', 'put away', 'put back', 'put down',
    'put on', 'put out', 'put up', 'put up with', 'reach out',
    'ring up', 'rule out', 'run away', 'run into', 'run out',
    'run out of', 'send back', 'send out', 'set off', 'set out',
    'set up', 'show off', 'show up', 'shut down', 'shut up',
    'sit down', 'slow down', 'sort out', 'speak up', 'split up',
    'stand for', 'stand out', 'stay up', 'step up', 'switch off',
    'switch on', 'take away', 'take back', 'take down', 'take in',
    'take off', 'take on', 'take out', 'take over', 'take up',
    'talk over', 'tear down', 'tell off', 'think over', 'throw away',
    'try on', 'try out', 'turn around', 'turn away', 'turn back',
    'turn down', 'turn into', 'turn off', 'turn on', 'turn out',
    'turn over', 'turn up', 'use up', 'wait for', 'wake up',
    'walk away', 'walk out', 'warm up', 'wash up', 'watch out',
    'wear out', 'work out', 'write down', 'write out',
    # Common collocations
    'make sure', 'make sense', 'make money', 'make friends', 'make progress',
    'take place', 'take part', 'take action', 'take advantage', 'take risk',
    'take responsibility', 'pay attention', 'pay visit', 'have fun',
    'have look', 'have try', 'have chance', 'have idea', 'have trouble',
    'have difficulty', 'have problem', 'have conversation', 'have relationship',
    'do homework', 'do research', 'do business', 'do favor',
    'break law', 'break record', 'break promise', 'break heart',
    'catch cold', 'catch bus', 'catch train', 'catch eye',
    'keep promise', 'keep secret', 'keep balance', 'keep mind',
    'lose weight', 'lose temper', 'lose control', 'lose interest',
    'save money', 'save time', 'save life', 'save energy',
    'spend time', 'spend money', 'waste time', 'waste money',
    'meet need', 'meet demand', 'meet requirement', 'meet standard',
    'face problem', 'face challenge', 'face difficulty', 'face reality',
    # Common idioms
    'break ice', 'hit road', 'piece cake', 'spill beans', 'let cat out',
]

english_only_pattern = re.compile(r'^[a-zA-Z\s]+$')

# 加载所有ECDICT词组
ecdict_phrases = {}
with open(ECDICT_CSV, 'r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    for row in reader:
        word = row.get('word', '').strip()
        if ' ' not in word:
            continue
        if not english_only_pattern.match(word):
            continue
        ecdict_phrases[word.lower()] = {
            'word': word,
            'translation': row.get('translation', ''),
            'phonetic': row.get('phonetic', ''),
        }

print('=== 检查常见词组是否在 ECDICT 中 ===')
found = []
missing = []
for phrase in common_phrases:
    if phrase.lower() in ecdict_phrases:
        found.append(phrase)
        info = ecdict_phrases[phrase.lower()]
        print(f"  ✓ {phrase} -> {info['translation'][:50]}")
    else:
        missing.append(phrase)

print()
print(f"找到: {len(found)}/{len(common_phrases)}")
print(f"缺失: {len(missing)}")
print()
print('缺失的常见词组:')
for m in missing[:30]:
    print(f"  ✗ {m}")
if len(missing) > 30:
    print(f"  ... 还有 {len(missing)-30} 个")
