import re
print('escape dot:', repr(re.escape(".")))
print('search escaped:', re.search(re.escape("."), "."))
print('search raw:', re.search(r"\.", "."))
print('pattern dot:', re.compile(r"\.").pattern)
print('flags:', re.compile(r"\.").flags)
