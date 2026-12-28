import re,base64,sys
b=[];on=False
for l in open(sys.argv[1],errors='replace'):
    l=l.strip()
    if not on:
        i=l.find('iVBOR')
        if i<0: continue
        l=l[i:];on=True
    if not re.fullmatch(r'[A-Za-z0-9+/=]+',l): break
    b.append(l)
open(sys.argv[2],'wb').write(base64.b64decode(''.join(b)))
