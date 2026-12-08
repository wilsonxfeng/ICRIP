import ast, json, re, random, signal, builtins
from collections import Counter, defaultdict
from pathlib import Path

def restricted_import(name, *args, **kwargs):
    if name != 'collections': raise ValueError('Unapproved import')
    return __import__(name, *args, **kwargs)

safe_builtins = {n:getattr(builtins,n) for n in ('len','enumerate','range','int','str','float','min','max','sum','abs','list','dict','set','tuple','bool')}
safe_builtins['__import__'] = restricted_import
rng=random.Random(417)
rows=json.loads(Path('docs/gpt6-luna-benchmark.json').read_text())
for row in rows:
    if row['provider']!='Codex' or 'answer' not in row: continue
    code=re.search(r'```(?:python|py)\s*\n(.*?)```',row['answer'],re.S).group(1)
    tree=ast.parse(code)
    for node in ast.walk(tree):
        if isinstance(node,(ast.Import,ast.ClassDef,ast.Global,ast.Nonlocal,ast.With,ast.AsyncFunctionDef,ast.Lambda,ast.Try)):
            raise ValueError(f'Unsupported syntax {type(node).__name__}')
        if isinstance(node,ast.ImportFrom) and (node.module!='collections' or any(n.name not in ('Counter','defaultdict') for n in node.names)):
            raise ValueError('Unapproved import')
        if isinstance(node,ast.Attribute) and node.attr not in ('get','items','values','keys','append','copy','pop'):
            raise ValueError(f'Unapproved attribute {node.attr}')
        if isinstance(node,ast.Name) and node.id.startswith('__'): raise ValueError('Unapproved name')
        if isinstance(node,ast.Call) and isinstance(node.func,ast.Name) and node.func.id not in set(safe_builtins)|{'Counter','defaultdict','two_sum','count_subarrays','min_window'}:
            raise ValueError(f'Unapproved call {node.func.id}')
    namespace={'__builtins__':safe_builtins}
    signal.signal(signal.SIGALRM,lambda *_: (_ for _ in ()).throw(TimeoutError()))
    signal.alarm(5)
    exec(compile(tree,'synthetic-model-answer','exec'),namespace)
    checks=0
    if row['case']=='two-sum-image':
        for nums,target in [([3,3],6),([0,0],0),([-3,4,3,90],0),([2,7,11,15],9)]:
            i,j=namespace['two_sum'](nums,target)
            assert i!=j and 0<=i<len(nums) and 0<=j<len(nums) and nums[i]+nums[j]==target
            checks+=1
        for _ in range(500):
            nums=[rng.randint(-10,10) for _ in range(rng.randint(2,9))]; target=rng.randint(-15,15)
            pairs=[(i,j) for i in range(len(nums)) for j in range(i+1,len(nums)) if nums[i]+nums[j]==target]
            if len(pairs)!=1: continue
            i,j=namespace['two_sum'](nums,target)
            assert i!=j and 0<=i<len(nums) and 0<=j<len(nums) and nums[i]+nums[j]==target
            checks+=1
    elif row['case']=='prefix-negatives':
        for _ in range(400):
            nums=[rng.randint(-3,3) for _ in range(rng.randint(0,9))]; k=rng.randint(-6,6)
            expected=sum(sum(nums[i:j])==k for i in range(len(nums)) for j in range(i+1,len(nums)+1))
            assert namespace['count_subarrays'](nums,k)==expected,(nums,k,expected)
            checks+=1
    else:
        for s,t in [('ADOBECODEBANC','ABC'),('aa','aa'),('a','aa'),('abc',''),('','a'),('ééa','éa')]+[(''.join(rng.choices('ABC',k=rng.randint(0,10))),''.join(rng.choices('ABC',k=rng.randint(0,5)))) for _ in range(400)]:
            need=Counter(t)
            valid=[s[i:j] for i in range(len(s)) for j in range(i+1,len(s)+1) if not(need-Counter(s[i:j]))] if t else []
            expected=min(map(len,valid),default=0)
            got=namespace['min_window'](s,t)
            assert len(got)==expected and (not got or not(need-Counter(got))) and got in s,(s,t,got,expected)
            checks+=1
    signal.alarm(0)
    row['correctness_checks_passed']=checks
    print(row['model'],row['effort'],row['case'],checks,'passed')
Path('docs/gpt6-luna-benchmark.json').write_text(json.dumps(rows,indent=2,ensure_ascii=False)+'\n')
