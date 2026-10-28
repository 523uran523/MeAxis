import re
p=r"C:\Users\523ur\Documents\MyProjects\MeAxis\lib\app\root_shell.dart"
data=open(p,"rb").read()
pattern=br"    _RootDestination\(\n      icon: CupertinoIcons\.alarm,\n      label: '.*?',\n      screen: TodayScreen\(\),\n    \),\n"
new=b""
newdata,newcount=re.subn(pattern,new,data,count=1)
print("removed",newcount)
if newcount:
    open(p,"wb").write(newdata)
