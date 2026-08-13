import re
print('test1:', re.search(r"vt\\.", "vt."))
print('test2:', re.search(r"\\.", "."))
print('test3:', re.search(r"\\.", "x."))
print('test4:', re.search(r"\\.", ".x"))
print('test5:', re.search(r"\\.", ".") is None)
print('test6:', re.search(r"\\.", chr(46)))
print('test7:', re.search(r"\\.", "\u002e"))
