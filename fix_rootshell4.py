import re
p=r"C:\Users\523ur\Documents\MyProjects\MeAxis\lib\app\root_shell.dart"
data=open(p,"rb").read()
pattern=br"_RootDestination\(\\n.*?TodayScreen\(\),\\n    \),\\n    _RootDestination\(\n      icon: CupertinoIcons.chart_bar,"
repl_str="""    _RootDestination(
      icon: CupertinoIcons.alarm,
      label: 'Фокус',
      screen: TodayScreen(),
    ),
    _RootDestination(
      icon: CupertinoIcons.chart_bar,"""
repl=repl_str.encode('utf-8')
newdata,newcount=re.subn(pattern,repl,data,flags=re.DOTALL)
print("count",newcount)
if newcount>0:
    open(p,"wb").write(newdata)
PY
# remove trailing (script runner would see) no matter.
