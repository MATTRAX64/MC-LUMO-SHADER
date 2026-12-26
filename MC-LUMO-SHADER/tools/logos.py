# logos 12x12 dessines a la main : contour sombre et relief automatiques
import os,json
PAL=dict(k=(24,24,32),w=(255,255,255),g=(198,200,208),G=(136,140,152),d=(84,88,104),r=(236,72,64),R=(160,34,40),o=(255,154,46),O=(196,98,26),y=(255,224,72),Y=(224,164,32),l=(116,220,72),L=(56,142,50),c=(96,228,236),C=(30,156,170),b=(80,134,255),B=(44,72,190),p=(255,140,208),P=(200,72,196),v=(142,96,255),V=(82,48,164),n=(170,114,62),N=(108,68,34),s=(240,200,150),e=(218,168,92))
def lire():
    A={}; S={}; k=None
    for l in open(os.path.dirname(os.path.abspath(__file__))+'/logos.txt',encoding='utf-8'):
        l=l.rstrip('\n')
        if not l or l[0]=='#': continue
        if l[0]=='=':
            q=l[1:].split('|',1); k=q[0]; q=q[1:]
            if q[0][:1]=='=' : S[k]=S[q[0][1:]]; continue
            q=q[0].split('|'); S[k]=q[0]; mir=len(q)>1 and q[1]=='m'
            if len(q)>1 and q[1][0]=='@':
                a,*m=q[1][1:].split(); T=str.maketrans({x[0]:x[2] for x in m}); A[k]=[r.translate(T) for r in A[a]]
            else: A[k]=[]
        else:
            assert len(l)==(5 if mir else 10),(k,l); A[k].append(l+l[::-1] if mir else l)
    for k,a in A.items(): assert len(a)==10,(k,len(a)); assert all(c in PAL or c=='.' for r in a for c in r),k
    assert len({S[k] for k in A})==len(A),[x for x in A if list(S[y] for y in A).count(S[x])>1]
    return A,S
def pix(a):
    # a : 10 lignes -> 144 pixels rgba
    g=lambda x,y:a[y-1][x-1] if 1<=x<=10 and 1<=y<=10 else '.'
    o=[]
    for y in range(12):
        for x in range(12):
            c=g(x,y)
            if c!='.':
                p=PAL[c]; f=1.0
                if c!='k':
                    if g(x,y-1)=='.' or g(x-1,y)=='.': f=1.14
                    elif g(x,y+1)=='.' or g(x+1,y)=='.': f=.80
                o.append(tuple(min(255,int(v*f)) for v in p)+(255,))
            elif any(g(x+i,y+j)!='.' for i,j in((1,0),(-1,0),(0,1),(0,-1))):
                q=next(g(x+i,y+j) for i,j in((0,-1),(-1,0),(1,0),(0,1)) if g(x+i,y+j)!='.'); o.append(tuple(int(v*.22)+6 for v in PAL[q])+(255,))
            else: o.append((0,0,0,0))
    return o
def atlas(A,cols=16):
    K=list(A); n=(len(K)+cols-1)//cols; w,h=cols*12,n*12; px=[(0,0,0,0)]*(w*h)
    for i,k in enumerate(K):
        for j,p in enumerate(pix(A[k])): px[(i//cols*12+j//12)*w+i%cols*12+j%12]=p
    return K,w,h,px
def verif(A,S,U):
    mal=[]
    for k,a in A.items():
        P={(i%12,i//12) for i,p in enumerate(pix(a)) if p[3]}; xs=[x for x,_ in P]; ys=[y for _,y in P]; L=max(xs)-min(xs)+1; H=max(ys)-min(ys)+1; C=set()
        for x,y in P:
            q=[(x+i,y+j) for i in range(3) for j in range(3)]
            if all(z in P for z in q): C|=set(q)
        e=len(C)/len(P)
        if max(L,H)<11 or min(L,H)<8 or len(P)<64 or e<.88: mal.append(f'{k} {L}x{H} {len(P)}px epais {e:.0%}')
        if any(hex(ord(c)) not in U for c in S[k]) or len(S[k])!=1: mal.append(f'{k} symbole {S[k]} absent')
    return mal
if __name__=='__main__':
    import sys,drapeaux as D
    sys.stdout.reconfigure(encoding='utf-8'); A,S=lire(); print(len(A),'logos,',len(S),'boutons'); print('a revoir :',verif(A,S,json.load(open('glyphes.json'))))
    K,w,h,px=atlas(A); z=6; W=w+16*2+2; H=h+h//12*2+2; im=[(52,54,62,255)]*(W*H)
    for y in range(h):
        for x in range(w):
            p=px[y*w+x]
            if p[3]: im[(y+y//12*2+2)*W+x+x//12*2+2]=p
    D.png(sys.argv[1],W*z,H*z,[im[y//z*W+x//z] for y in range(H*z) for x in range(W*z)])
