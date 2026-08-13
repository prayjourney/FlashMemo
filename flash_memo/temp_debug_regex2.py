import re
s = 'a. 干净的\nadv. 清洁地\nvt. 清理\nvi. 被搞干净\nn. 打扫'
print('vt:', re.search(r'\bvt\.', s))
print('vi:', re.search(r'\bvi\.', s))
print('v:', re.search(r'\bv\.', s))
print('alt:', re.search(r'(?:^|\s)(vi\.|vt\.|v\.)', s))
