const c=require('./core.js');
const V=[['right-hand rule, crossing paths',false,false],['tile board',true,false],['final: left turns last',true,true]];
const N=['N','E','S','W'];
function a(h,t,s){c.set(t,s);const cars={};h.forEach((m,i)=>{if(m!=='X')cars[i]={m,t:1}});const e=[...c.entitledSet(cars,null)].map(i=>N[i]);return e.length?e.join('+'):'STANDOFF'}
for(const h of [['X','L','S','X'],['S','S','S','S'],['L','L','L','L'],['L','X','L','X'],['R','X','L','X'],['X','L','R','X'],['S','L','L','S'],['L','S','L','S']])console.log('N,E,S,W =',h.join(','),V.map(v=>v[0]+': '+a(h,v[1],v[2])).join(' | '));
const st={};for(const v of V){st[v[0]]=[];for(const n of 'LSR')for(const e of 'LSR')for(const s of 'LSR')for(const w of 'LSR')if(a([n,e,s,w],v[1],v[2])==='STANDOFF')st[v[0]].push(n+e+s+w)}console.log(st);
