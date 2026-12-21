"""Reporte dans index.html les portraits, les idées fortes et les objets (heros.py, portraits.py, objets.py)."""
import os, re, sys, json, subprocess
ICI = os.path.dirname(os.path.abspath(__file__)); C = os.path.dirname(ICI)
sys.dont_write_bytecode = True
sys.path[:0] = [ICI, C]
import heros, portraits
subprocess.run([sys.executable, '-B', os.path.join(C, 'objets.py')], check=True, stdout=subprocess.DEVNULL)
p = os.path.join(C, 'index.html')
s = open(p, encoding='utf8').read()
for h in heros.H:
    nom, idee = h[0], h[4].replace("'", '’')
    s, n = re.subn(r"(\n\['" + nom + r"',.*?\n \[.*?\],\n )'<.*?>'(?:,'[^'\n]*')?\]", lambda m: m.group(1) + "'" + portraits.P[nom] + "','" + idee + "']", s, count=1, flags=re.S)
    assert n == 1, nom
data = open(os.path.join(C, 'objets.json'), encoding='utf8').read()
s, n = re.subn(r'const DB=.*?;\n', lambda m: 'const DB=' + data + ';\n', s, count=1)
assert n == 1
if 'h[6]' not in s:
    a = '<p>${h[2]}</p>'
    assert s.count(a) == 1
    s = s.replace(a, a + '<p>${h[6]}</p>')
open(p, 'w', encoding='utf8', newline='\n').write(s)
print('page alignée')
