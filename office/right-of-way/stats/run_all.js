const c=require('./core.js'),fs=require('fs');const out={};
const B1={go:1,steal:1,caught:-2,crash:-5,victim:-2,police:-6,pedPen:-6,guard:1,brakes:2,rounds:10,forfeit:false,timid:.3,sneaky:.3,guardAcc:.8,startChips:0,cars:14,arr:3,empty:0,ped:0,patrol:0,adapt:.08};
const B2={...B1,go:2,caught:-4,crash:-10,victim:-2,police:-12,pedPen:-12,startChips:30,forfeit:true};
const FOUR=['lawful','timid','bully','sneaky'],LAW=['lawful','lawful','lawful','lawful'];
const pc=(a,b)=>+(100*a/b).toFixed(1);
function bots(P,seats=FOUR,n=20000){c.seed(7);const S=c.newStats(),d=c.buildDeck(P);for(let i=0;i<n;i++)c.playGame({...P,seats},S,d);const w={};for(const k of new Set(seats))w[k]=pc(S.wins[k]||0,S.games);return{wins:w,standoffRounds:pc(S.deadlock,S.rounds),reveals:+(S.phases/S.rounds).toFixed(2),crashesPerGame:+(S.crash/S.games).toFixed(2),full:pc(S.full,S.rounds),drv:Object.fromEntries(Object.keys(S.drvRounds).map(k=>[k,+(S.drvPts[k]/S.drvRounds[k]).toFixed(2)])),guard:Object.fromEntries(Object.keys(S.guardRounds).map(k=>[k,+(S.guardPts[k]/S.guardRounds[k]).toFixed(2)]))};}
function kids(P,G=5,n=3000){c.seed(11);const T=G*P.rounds,Tr=c.newTraj(T),d=c.buildDeck(P);for(let i=0;i<n;i++)c.addSession(Tr,c.playSession(P,G,d));const r={};for(const a of c.AK)r[a]={steal:[pc(Tr[a].b[0],n),pc(Tr[a].b[T-1],n)],hesitate:[pc(Tr[a].h[0],n),pc(Tr[a].h[T-1],n)],reads:[pc(Tr[a].k[0],n),pc(Tr[a].k[T-1],n)],top:pc(Tr.top[a]||0,n),suspended:pc((Tr.susp||{})[a]||0,n),stealCurve:Array.from(Tr[a].b,x=>+(100*x/n).toFixed(1)),hesCurve:Array.from(Tr[a].h,x=>+(100*x/n).toFixed(1))};return r;}
// 1 exact standoffs
function exact(tiles,sf,arr,X){c.set(tiles,sf);let dl=0,tot=0;const ms=X?['L','S','R','X']:['L','S','R'];const rec=(i,cars)=>{if(i===4){if(!Object.keys(cars).length)return;tot++;if(!c.entitledSet(cars,null).size)dl++;return;}for(const m of ms){if(m==='X'){rec(i+1,cars);continue;}for(let t=1;t<=arr;t++)rec(i+1,{...cars,[i]:{m,t}});}};rec(0,{});return{standoffs:dl,hands:tot,pct:pc(dl,tot)};}
out.exactStandoffs={paths_noNumbers:exact(false,false,1),paths_1to3:exact(false,false,3),tiles_noNumbers:exact(true,false,1),tiles_final:exact(true,true,1)};
out.step1_waitingFree=bots(B1);out.step1_waitingCosts=bots({...B1,forfeit:true});
out.step1_bullyVs3Timid=bots({...B1,forfeit:true},['bully','timid','timid','timid']).wins;
out.step1_sneakyVs3Lawful=bots({...B1,forfeit:true},['sneaky','lawful','lawful','lawful']).wins;
const D={empty:6,ped:3,patrol:3};
out.step2_fullDeck=bots({...B1,...D,forfeit:true});
out.step3_kids=kids({...B1,...D,forfeit:true});
out.step3_harsher=kids({...B1,...D,forfeit:true,crash:-10,caught:-4}).thrill.steal;out.step3_noReward=kids({...B1,...D,forfeit:true,steal:0}).thrill.steal;
out.step4_doubled=bots({...B2,...D,steal:2,victim:-4});out.step4_tuned=bots({...B2,...D});out.step4_kidsTuned=kids({...B2,...D});out.step4_kidsDoubled=kids({...B2,...D,steal:2,victim:-4});
for(const [n,o] of Object.entries({paths_1to3:{},tiles_1to3:{tiles:true},tiles_1to4:{tiles:true,arr:4},tiles_1to5:{tiles:true,arr:5}}))out['step5_'+n]=bots({...B2,...o,cars:15},LAW);
const T={...B2,cars:15,tiles:true};
out.step6_tieAfter_1to5=bots({...T,arr:5,tieAfter:true},LAW);out.step6_tieAfter_1to3=bots({...T,tieAfter:true},LAW);
const Q={...T,tieAfter:true};
for(const [n,o] of Object.entries({loseTwo:{},pay1:{forfeit:false,hesPen:-1},pay2:{forfeit:false,hesPen:-2},pay1AndLose:{hesPen:-1}}))out['step7_'+n]={...bots({...Q,...o}),worrier:kids({...Q,...o}).worry.suspended};
const F={...Q,forfeit:false,hesPen:-1,straightFirst:true};
out.step8_final=bots(F);out.step8_finalLaw=bots(F,LAW);out.step8_kids=kids(F);
// NEW questions
out.new_sneakyVs3Lawful_final=bots(F,['sneaky','lawful','lawful','lawful']).wins;
// NEW: hands with a different answer under right-hand rule (paths) vs final game
function ans(cars,tiles,sf){c.set(tiles,sf);const e=c.entitledSet(cars,null),n=Object.keys(cars).length;return !e.size?'standoff':[...e].sort().join('');}
function compare(minCars){let tot=0,diff=0,wrongGo=0,st=0;const ex=[];const rec=(i,cars)=>{if(i===4){const n=Object.keys(cars).length;if(n<minCars)return;tot++;const a=ans(cars,false,false),b=ans(cars,true,true),t=ans(cars,true,false);if(a!==b){diff++;if(a==='standoff')st++;}if(t!==b)wrongGo++;return;}for(const m of ['L','S','R','X'])rec(i+1,m==='X'?cars:{...cars,[i]:{m,t:1}});};rec(0,{});return{hands:tot,differ:diff,pct:pc(diff,tot),ofWhichRightHandRuleSaysStandoff:st,changedByLastRuleAlone:wrongGo};}
out.new_vsRightHandRule_allHands=compare(2);
const pair=[];for(const b of [0,1,3])for(const m of 'LSR')for(const mb of 'LSR'){const cars={2:{m,t:1},[b]:{m:mb,t:1}};const a=ans(cars,false,false),z=ans(cars,true,true),t=ans(cars,true,false);if(a!==z)pair.push({you:m,other:{0:'across',1:'right',3:'left'}[b]+':'+mb,rightHandRule:a,tilesOnly:t,finalGame:z});}
out.new_twoCarHandsThatDiffer=pair;
// NEW: flip-and-call shortcut: 'if exactly some left turner exists call them'
function drill(sf){let tot=0,L=0,Lany=0,one=0,types={wait:0,standoff:0,none:0};const p={X:.2,L:.8/3,S:.8/3,R:.8/3};const rec=(i,cars,pr)=>{if(i===4){const ids=Object.keys(cars).map(Number);if(!ids.length)return;tot+=pr;c.set(true,sf);const e=c.entitledSet(cars,null);const w=ids.filter(k=>!e.has(k));const ty=!e.size?'standoff':w.length?'wait':'none';types[ty]+=pr;const lefts=ids.filter(k=>cars[k].m==='L');if(lefts.length){Lany+=pr;if(ty==='wait')L+=pr*lefts.filter(k=>w.includes(k)).length/lefts.length;}return;}for(const m of 'XLSR')rec(i+1,m==='X'?cars:{...cars,[i]:{m,t:1}},pr*p[m]);};rec(0,{},1);return{waitPct:pc(types.wait,tot),standoffPct:pc(types.standoff,tot),nobodyPct:pc(types.none,tot),handsWithALeft:pc(Lany,tot),callALeft_correctWhenThereIsOne:pc(L,Lany)};}
out.new_drill_before=drill(false);out.new_drill_final=drill(true);
// NEW: value of a steal when three others play by the rules, first reveal and overall, by brute simulation
fs.writeFileSync('results.json',JSON.stringify(out,null,1));
const show=o=>JSON.stringify(o,(k,v)=>k.endsWith('Curve')?undefined:v);for(const k in out)console.log(k,show(out[k]));
