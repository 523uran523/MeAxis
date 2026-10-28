import re
p=r"C:\Users\523ur\Documents\MyProjects\MeAxis\lib\app\root_shell.dart"
data=open(p,"rb").read()
pattern=br"    _RootDestination\(\r\n      icon: CupertinoIcons\.alarm,\r\n      label: '.*?',\r\n      screen: TodayScreen\(\),\r\n    \),\r\n"
repl=b""
newdata,newcount=re.subn(pattern,repl,data,count=1)
print("removed",newcount)
if newcount:
    open(p,"wb").write(newdata)
