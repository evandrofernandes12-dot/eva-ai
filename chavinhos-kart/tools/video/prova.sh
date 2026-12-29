# prova.sh nome... : folha de contato (6 quadros) de cada tomada em tomadas.txt
cd /tmp/claude-0/s/364289346320/scratchpad
for n in "$@"; do L=$(grep "^$n " tomadas.txt); op=$(cut -d' ' -f2 <<<"$L"); s=$(cut -d' ' -f3 <<<"$L"); echo "$n|$op|$s"; done | xargs -P4 -d'\n' -I{} bash -c 'IFS="|" read n op s <<<"{}"; timeout 105 node filma.js $n "$op" $s 270 480 30 ${P:-6} 2>&1 | tail -4'
python3 - "$@" <<'P'
import sys,glob
from PIL import Image
R=[]
for n in sys.argv[1:]:
    f=sorted(glob.glob(f'filme/{n}/*.jpg'));m=len(f)
    if m: R.append([f[round(i*(m-1)/6)] for i in range(7)])
W=Image.new('RGB',(7*270,480*len(R)))
for y,r in enumerate(R):
    for x,f in enumerate(r): W.paste(Image.open(f),(x*270,y*480))
W.save('prova.png')
P
