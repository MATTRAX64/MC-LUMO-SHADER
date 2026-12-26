# credits : un seul bloc de texte, une ligne d'ecran par option, toutes de la meme largeur
import sys
# largeur de chaque caractere dans la police du jeu, en pixels (le gras ajoute 1)
_W={c:w for w,t in {2: "!',.:;i|", 3: '`l', 4: ' "()*I[]t{}', 5: '<>fk', 6: '#$%&+-/0123456789=?ABCDEFGHJKLMNOPQRSTUVWXYZ\\^_abcdeghjmnopqrsuvwxyzàèé', 7: '@~'}.items() for c in t}
def larg(s):
    n=0; gras=False; i=0
    while i<len(s):
        if s[i]=='§' and i+1<len(s): gras=s[i+1]=='l' or gras and s[i+1] in'kmno'; i+=2; continue
        n+=_W.get(s[i],6)+(gras and s[i]!=' '); i+=1
    return n
FR=["§6§lMC LUMO SHADERS §e{V}","",
"Ce shader a été imaginé, choisi et testé en jeu par §e§lMATTRAX§f.","Il a été créé avec §aClaude, l'IA d'Anthropic§f, qui a écrit le code,","et avec §bVS (Visual Studio)§f.","",
"Il s'inspire de §dComplementary Reimagined§f, pour son ambiance","proche de Minecraft, et de §bMinecraft RTX§f sur Bedrock, pour ses lumières","et ses reflets.","",
"Il est compatible avec les §apacks de ressources en 3D§f,","les §aanimations§f des créatures et les §amods§f.","",
"Merci à §6Iris§f, §6Sodium§f et §6Distant Horizons§f, qui le font tourner. Bon jeu !"]
EN=["§6§lMC LUMO SHADERS §e{V}","",
"This shader was imagined, chosen and tested in game by §e§lMATTRAX§f.","It was made with §aClaude, the AI by Anthropic§f, which wrote the code,","and with §bVS (Visual Studio)§f.","",
"It is inspired by §dComplementary Reimagined§f, for its mood close","to Minecraft, and by §bMinecraft RTX§f on Bedrock, for its lights","and reflections.","",
"It works with §a3D resource packs§f,","creature §aanimations§f and §amods§f.","",
"Thanks to §6Iris§f, §6Sodium§f and §6Distant Horizons§f, which make it run. Have fun!"]
def couper(P,V,L=380):
    o=[]
    for p in P:
        p=p.replace('{V}',V); cur=''; et='§f'
        for m in p.split(' '):
            if cur and larg(et0+cur+' '+m)>L: o.append(et0+cur); cur=''
            if not cur: et0=et; cur=m
            else: cur+=' '+m
            i=0
            while i<len(m)-1: # couleur en cours, pour la ligne suivante
                if m[i]=='§': et=et+m[i:i+2] if m[i+1]=='l' else m[i:i+2]; i+=2
                else: i+=1
        o.append((et0 if cur else '§f')+cur)
    return o
def pleine(s,T=382): # espaces des deux cotes : le cadre prend toute la largeur
    n=max((T-larg(s))//4,0); return '§f'+' '*(n//2)+s+'§f'+' '*(n-n//2)
def lignes(V):
    a,b=couper(FR,V),couper(EN,V); n=max(len(a),len(b)); a+=['§f']*(n-len(a)); b+=['§f']*(n-len(b)); return [(pleine(x),pleine(y)) for x,y in zip(a,b)]
if __name__=='__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    for x,y in lignes('2.0'): print(larg(x),larg(y),x)
