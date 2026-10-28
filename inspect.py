p=r"C:\Users\523ur\Documents\MyProjects\MeAxis\lib\app\root_shell.dart"
data=open(p,"rb").read()
i=data.find(b"TodayScreen()")
print(repr(data[i-100:i+120]))
