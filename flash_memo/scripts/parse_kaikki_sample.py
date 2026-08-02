import json

lines = []
with open('temp/kaikki_sample.jsonl', 'r', encoding='utf-8') as f:
    content = f.read()
    # 按换行分割，跳过最后一行（可能不完整）
    raw_lines = content.strip().split('\n')
    for line in raw_lines[:-1]:
        line = line.strip()
        if line:
            lines.append(line)

for i, line in enumerate(lines):
    try:
        data = json.loads(line)
    except json.JSONDecodeError:
        continue
    word = data.get('word', '')
    if i < 3:
        print(f'\n{"="*60}')
        print(f'ENTRY {i+1}: {word}')
        print(f'{"="*60}')
        print(json.dumps(data, ensure_ascii=False, indent=2))
    sounds = data.get('sounds', [])
    if sounds:
        ipas = [(s.get('ipa'), s.get('tags', [])) for s in sounds if 'ipa' in s]
        if ipas:
            print(f'\n  {word} -> sounds: {ipas[:3]}')
