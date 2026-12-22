"""Builds core.js from the published simulator page, then applies the four later edits exactly as they appear in the design chat."""
import re
h=open('../originals/simulator.html').read()
i=h.index("const RIGHT=a=>(a+3)%4;"); j=h.index("const NAMES={lawful:'Lawful'")
s=h[i:j]
def R(a,b,n=1):
    global s
    assert s.count(a)>=1,a[:60]; s=s.replace(a,b)
R("    const ids=Object.keys(cars).map(Number);if(!ids.length)break;","    const ids=Object.keys(cars).map(Number);if(!ids.length)break;S.phases=(S.phases||0)+1;if(ph>0&&P.tieAfter)for(const i of ids)cars[i].t=1;")
R("for(const p of ent)if(!go.has(p)){if(P.forfeit)hes.add(p);E(p,'wait');}","for(const p of ent)if(!go.has(p)){if(P.forfeit)hes.add(p);scores[p]+=P.hesPen||0;E(p,'wait');}")
R("else if(x==='wait'&&P.forfeit)","else if(x==='wait'&&(P.forfeit||P.hesPen))")
R("""  const r=rel(a,b);
  if(r==='opp')return cb.m==='L'&&ca.m!=='L';""","""  if(P_STRAIGHT){if(ca.m==='L'&&cb.m!=='L')return false;if(cb.m==='L'&&ca.m!=='L')return true;}
  const r=rel(a,b);
  if(r==='opp')return cb.m==='L'&&ca.m!=='L';""")
R("TILE=!!P.tiles;","TILE=!!P.tiles;P_STRAIGHT=!!P.straightFirst;")
s="// Seeded so the numbers repeat.\nlet _s=1;const seed=v=>{_s=v>>>0;};Math.random=()=>{_s=(_s+0x6D2B79F5)>>>0;let t=_s;t=Math.imul(t^t>>>15,t|1);t^=t+Math.imul(t^t>>>7,t|61);return((t^t>>>14)>>>0)/4294967296;};\nlet P_STRAIGHT=false;\n"+s
s+="\nmodule.exports={seed,set:(t,sf)=>{TILE=t;P_STRAIGHT=sf;},playGame,newStats,buildDeck,entitledSet,conflict,hasPri,rel,playSession,newTraj,addSession,ARCH,AK};\n"
open('core.js','w').write(s)
