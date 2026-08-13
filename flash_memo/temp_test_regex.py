import re
text = 'a. 干净的\nadv. 清洁地\nvt. 清理\nvi. 被搞干净\nn. 打扫'
print('text:', repr(text))
print('search:', re.search(r'\b(vi\.|vt\.|v\.)', text))
print('search2:', re.search(r'\bvt\.', text))
print('search3:', re.search(r'\bvi\.', text))
print('search4:', re.search(r'\bv\.', text))
