// Seeded so the numbers repeat.
let _s=1;const seed=v=>{_s=v>>>0;};Math.random=()=>{_s=(_s+0x6D2B79F5)>>>0;let t=_s;t=Math.imul(t^t>>>15,t|1);t^=t+Math.imul(t^t>>>7,t|61);return((t^t>>>14)>>>0)/4294967296;};
let P_STRAIGHT=false;
const RIGHT=a=>(a+3)%4;
function rel(a,b){const d=((a-b)%4+4)%4;if(d===2)return 'opp';if(b===RIGHT(a))return 'right';return 'left';}
let TILE=false;
const TL={0:{S:['NW','SW'],R:['NW'],L:['NW','SW','SE']},1:{S:['NE','NW'],R:['NE'],L:['NE','NW','SW']},2:{S:['SE','NE'],R:['SE'],L:['SE','NE','NW']},3:{S:['SW','SE'],R:['SW'],L:['SW','SE','NE']}};
function conflict(a,ma,b,mb){
  if(TILE)return TL[a][ma].some(x=>TL[b][mb].includes(x));
  const r=rel(a,b);
  if(r==='opp')return (ma==='L')!==(mb==='L');
  if(r==='left'){[a,ma,b,mb]=[b,mb,a,ma];}
  return ma==='S'||(ma==='L'&&(mb==='S'||mb==='L'));
}
function hasPri(a,ca,b,cb){
  if(ca.t!==cb.t)return ca.t<cb.t;
  if(P_STRAIGHT){if(ca.m==='L'&&cb.m!=='L')return false;if(cb.m==='L'&&ca.m!=='L')return true;}
  const r=rel(a,b);
  if(r==='opp')return cb.m==='L'&&ca.m!=='L';
  return r==='left';
}
function exitLeg(a,m){return m==='R'?(a+3)%4:m==='S'?(a+2)%4:(a+1)%4;}
function entitledSet(cars,ped){
  const out=new Set(),ids=Object.keys(cars).map(Number);
  for(const a of ids){
    if(ped!==null&&exitLeg(a,cars[a].m)===ped)continue;
    let ok=true;
    for(const b of ids){if(a===b)continue;
      if(conflict(a,cars[a].m,b,cars[b].m)&&!hasPri(a,cars[a],b,cars[b])){ok=false;break;}}
    if(ok)out.add(a);
  }
  return out;
}
const STRATS={
  lawful:(e,P,pat)=>e,
  timid:(e,P,pat)=>e&&Math.random()>=P.timid,
  bully:(e,P,pat)=>true,
  sneaky:(e,P,pat)=>e||(!pat&&Math.random()<P.sneaky)
};
function buildDeck(P){
  const d=[];
  for(const m of 'LSR')for(let i=0;i<P.cars;i++)d.push({k:'car',m});
  for(let i=0;i<P.empty;i++)d.push({k:'empty'});
  for(let i=0;i<P.ped;i++)d.push({k:'ped'});
  for(let i=0;i<P.patrol;i++)d.push({k:'patrol'});
  return d;
}
function deal(deck){
  const h=[],n=deck.length,used=new Set();
  while(h.length<4){const i=Math.floor(Math.random()*n);if(!used.has(i)){used.add(i);h.push(deck[i]);}}
  return h;
}
function playRound(seats,brakes,scores,S,P,deck,decide,ev){
  TILE=!!P.tiles;P_STRAIGHT=!!P.straightFirst;decide=decide||((p,e,pat)=>STRATS[seats[p]](e,P,pat));const E=(p,x)=>{if(ev)ev[p].push(x);};
  const hand=deal(deck),cars={},guards=[];let ped=null,patrol=false;
  hand.forEach((c,p)=>{if(P.susp&&P.susp.has(p)&&c.k!=='empty'&&c.k!=='ped')c={k:'empty'};
    if(c.k==='car')cars[p]={m:c.m,t:1+Math.floor(Math.random()*(P.arr||3)),cop:false};
    else if(c.k==='patrol'){cars[p]={m:'LSR'[Math.floor(Math.random()*3)],t:1+Math.floor(Math.random()*(P.arr||3)),cop:true};patrol=true;}
    else{guards.push(p);if(c.k==='ped')ped=p;}
  });
  S.rounds++;if(Object.keys(cars).length===4)S.full++;
  const before=scores.slice(),drivers=Object.keys(cars).map(Number);
  const hes=new Set();let dl=false;
  for(let ph=0;ph<40;ph++){
    const ids=Object.keys(cars).map(Number);if(!ids.length)break;S.phases=(S.phases||0)+1;if(ph>0&&P.tieAfter)for(const i of ids)cars[i].t=1;
    const pb=ph===0?ped:null;
    let base=entitledSet(cars,null);
    if(!base.size){if(!dl){S.deadlock++;dl=true;}base=new Set([ids[Math.floor(Math.random()*ids.length)]]);}
    const ent=new Set([...base].filter(a=>pb===null||exitLeg(a,cars[a].m)!==pb));
    const go=new Set(ids.filter(p=>cars[p].cop?ent.has(p):decide(p,ent.has(p),patrol)));
    for(const p of ent)if(!go.has(p)){if(P.forfeit)hes.add(p);scores[p]+=P.hesPen||0;E(p,'wait');}
    const cleared=new Set(),blocked=new Set(),g=[...go].sort((a,b)=>a-b);
    const ph2=new Set();for(const p of g)if(pb!==null&&exitLeg(p,cars[p].m)===pb){scores[p]+=P.pedPen;S.pedHit++;E(p,'fault');cleared.add(p);blocked.add(p);ph2.add(p);}
    for(let i=0;i<g.length;i++)for(let j=i+1;j<g.length;j++){
      const a=g[i],b=g[j];if(ph2.has(a)||ph2.has(b))continue;
      if(!conflict(a,cars[a].m,b,cars[b].m))continue;
      let r,f;
      if(ent.has(a)){r=a;f=b;}else if(ent.has(b)){r=b;f=a;}
      else if(hasPri(a,cars[a],b,cars[b])){r=a;f=b;}else{r=b;f=a;}
      if(brakes[r]>0&&!cleared.has(r)){brakes[r]--;scores[f]+=patrol?P.police:P.caught;S.caught++;E(f,'fault');E(r,'near');blocked.add(r);blocked.add(f);if(P.forfeit)hes.add(r);}
      else{scores[f]+=P.crash;scores[r]+=P.victim;S.crash++;E(f,'fault');E(r,'victim');cleared.add(a);cleared.add(b);blocked.add(a);blocked.add(b);}
    }
    for(const p of go){if(blocked.has(p))continue;
      if(ent.has(p)){scores[p]+=hes.has(p)?0:P.go;E(p,'ok');}else{scores[p]+=patrol?P.police:P.steal;S.steal++;E(p,patrol?'fault':'steal');}
      cleared.add(p);}
    for(const p of cleared)delete cars[p];
  }
  if(P.startChips)for(let p=0;p<4;p++)if(scores[p]<0)scores[p]=0;
  for(const p of guards){if(Math.random()<P.guardAcc)scores[p]+=P.guard;S.guardRounds[seats[p]]=(S.guardRounds[seats[p]]||0)+1;S.guardPts[seats[p]]=(S.guardPts[seats[p]]||0)+scores[p]-before[p];}
  for(const p of drivers){S.drvRounds[seats[p]]=(S.drvRounds[seats[p]]||0)+1;S.drvPts[seats[p]]=(S.drvPts[seats[p]]||0)+scores[p]-before[p];}
}
function newStats(){return{games:0,rounds:0,full:0,deadlock:0,crash:0,caught:0,steal:0,pedHit:0,hist:{},wins:{},guardRounds:{},guardPts:{},drvRounds:{},drvPts:{},seatN:{}};}
function playGame(P,S,deck){
  const seats=P.seats.slice();
  for(let i=3;i>0;i--){const j=Math.floor(Math.random()*(i+1));[seats[i],seats[j]]=[seats[j],seats[i]];}
  const c0=P.startChips||0,scores=[c0,c0,c0,c0],brakes=[P.brakes,P.brakes,P.brakes,P.brakes];
  const susp=new Set(),Q={...P,susp};
  for(let r=0;r<P.rounds;r++){
    if(c0)for(let p=0;p<4;p++)if(scores[p]<=0&&!susp.has(p)){susp.add(p);S.susp=(S.susp||0)+1;S.suspBy=S.suspBy||{};S.suspBy[seats[p]]=(S.suspBy[seats[p]]||0)+1;}
    playRound(seats,brakes,scores,S,Q,deck);
  }
  S.games++;
  const best=Math.max(...scores),top=scores.filter(s=>s===best).length;
  seats.forEach((s,i)=>{
    const h=S.hist[s]||(S.hist[s]={});h[scores[i]]=(h[scores[i]]||0)+1;
    S.seatN[s]=(S.seatN[s]||0)+1;
    if(scores[i]===best)S.wins[s]=(S.wins[s]||0)+1/top;
  });
}
const ARCH={
 rule:{name:'Rule follower',col:'--law',k:.75,b:.05,h:.15,gain:.2,loss:1,vic:.6,ok:.5,copy:0},
 thrill:{name:'Thrill seeker',col:'--bul',k:.6,b:.4,h:.05,gain:1,loss:.3,vic:.2,ok:.5,copy:0},
 worry:{name:'Worrier',col:'--tim',k:.65,b:.02,h:.45,gain:.1,loss:1,vic:1,ok:.3,copy:0},
 copy:{name:'Copycat',col:'--snk',k:.6,b:.15,h:.2,gain:.5,loss:.5,vic:.5,ok:.5,copy:.15}
};
const AK=Object.keys(ARCH),clamp=x=>Math.max(0,Math.min(1,x));
function newTraj(T){const o={sessions:0,T,top:{}};for(const a of AK)o[a]={b:new Float64Array(T),h:new Float64Array(T),k:new Float64Array(T),pts:new Float64Array(T)};return o;}
function playSession(P,G,deck){
  const kids=AK.map(a=>({a,k:ARCH[a].k,b:ARCH[a].b,h:ARCH[a].h,tot:0})),out=[];
  const al=P.adapt,gs=Math.min(2,P.steal/P.go),ls=Math.min(2,(Math.abs(P.crash)+Math.abs(P.caught))/(7*P.go)),S=newStats();
  for(let g=0;g<G;g++){
    const seat=kids.slice();for(let i=3;i>0;i--){const j=Math.floor(Math.random()*(i+1));[seat[i],seat[j]]=[seat[j],seat[i]];}
    const brakes=[P.brakes,P.brakes,P.brakes,P.brakes],c0=P.startChips||0,chips=[c0,c0,c0,c0],susp=new Set(),Q={...P,susp,startChips:0};
    for(let r=0;r<P.rounds;r++){
      if(c0)seat.forEach((K,p)=>{if(chips[p]<=0&&!susp.has(p)){susp.add(p);K.susp=(K.susp||0)+1;}});
      const sc=[0,0,0,0],ev=[[],[],[],[]];
      const decide=(p,e,pat)=>{const K=seat[p],sees=Math.random()<K.k?e:!e;return sees?Math.random()>=K.h:Math.random()<K.b*(pat?.2:1);};
      playRound(seat.map(k=>k.a),brakes,sc,S,Q,deck,decide,ev);
      if(c0)for(let p=0;p<4;p++){const nc=Math.max(0,chips[p]+sc[p]);sc[p]=nc-chips[p];chips[p]=nc;}
      seat.forEach((K,p)=>{const A=ARCH[K.a];K.tot+=sc[p];K.last=sc[p];
        for(const x of ev[p]){
          if(x==='steal')K.b+=al*A.gain*gs*(1-K.b);
          else if(x==='fault'){K.b-=al*A.loss*ls*K.b;K.k+=al*.6*(1-K.k);}
          else if(x==='victim')K.h+=al*A.vic*(1-K.h);
          else if(x==='near')K.h+=al*A.vic*.5*(1-K.h);
          else if(x==='ok')K.h-=al*A.ok*K.h;
          else if(x==='wait'&&(P.forfeit||P.hesPen))K.h-=al*.3*K.h;
        }
        K.k+=al*.4*(1-K.k);});
      for(const K of kids)if(ARCH[K.a].copy){const L=kids.filter(o=>o!==K).sort((x,y)=>y.tot-x.tot)[0],c=ARCH[K.a].copy;K.b+=c*(L.b-K.b);K.h+=c*(L.h-K.h);}
      for(const K of kids){K.b=clamp(K.b);K.h=clamp(K.h);K.k=clamp(K.k);}
      out.push(kids.map(K=>({a:K.a,b:K.b,h:K.h,k:K.k,pts:K.last})));
    }
  }
  const best=Math.max(...kids.map(K=>K.tot));
  return{steps:out,winners:kids.filter(K=>K.tot===best).map(K=>K.a),susp:kids.filter(K=>K.susp).map(K=>K.a)};
}
function addSession(Tr,res){Tr.sessions++;res.steps.forEach((row,t)=>row.forEach(x=>{const o=Tr[x.a];o.b[t]+=x.b;o.h[t]+=x.h;o.k[t]+=x.k;o.pts[t]+=x.pts;}));for(const a of res.winners)Tr.top[a]=(Tr.top[a]||0)+1/res.winners.length;Tr.susp=Tr.susp||{};for(const a of res.susp)Tr.susp[a]=(Tr.susp[a]||0)+1;}


module.exports={seed,set:(t,sf)=>{TILE=t;P_STRAIGHT=sf;},playGame,newStats,buildDeck,entitledSet,conflict,hasPri,rel,playSession,newTraj,addSession,ARCH,AK};
