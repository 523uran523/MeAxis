import glob
files = glob.glob('lib/features/**/*.dart', recursive=True)
nosafe=[]
for f in files:
    s=open(f,encoding='utf-8').read()
    if 'ListView(' in s or 'SingleChildScrollView(' in s:
        if 'SafeArea' not in s:
            nosafe.append(f)
print('count no SafeArea:', len(nosafe))
for f in nosafe:
    print(f)