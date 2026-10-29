p=r"C:\Users\523ur\Documents\MyProjects\MeAxis\lib\features\meaxis\meaxis_dashboard_screen.dart"
s=open(p,encoding="utf-8").read()
s=s.replace("import '../../state/finance_store.dart';","import '../../state/finance_store.dart';\nimport '../../state/focus_store_today.dart';\nimport '../../core/utils/app_utils.dart';",1)
s=s.replace("                Text(subtitle, style: CupertinoTheme.of(context).textTheme.caption1),","                Text(subtitle, style: const TextStyle(fontSize: 12)),",1)
open(p,"w",encoding="utf-8").write(s)
print("done")
