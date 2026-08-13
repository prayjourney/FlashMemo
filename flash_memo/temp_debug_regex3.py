import re
s = 'a. 干净的\nadv. 清洁地\nvt. 清理\nvi. 被搞干净\nn. 打扫'
print('correct:', re.search(r'(?:^|\s)(vi\.|vt\.|v\.)', s))
print('wrong:', re.search(r'(?:^|\\s)(vi\\.|vt\\.|v\\.)', s))
print('has vt:', 'vt.' in s)
