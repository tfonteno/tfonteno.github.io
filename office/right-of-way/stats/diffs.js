const c=require('./core.js');const go=(x,t,s)=>{c.set(t,s);return[...c.entitledSet(x,null)].sort().join('')};
let r={hands:0,lastRuleChanged:0,wasStandoffNowMoves:0,differentCarGoes:0,vsRightHand_bothMoveButDifferent:0};
(function rec(i,x){if(i===4){if(Object.keys(x).length<2)return;r.hands++;const p=go(x,false,false),t=go(x,true,false),f=go(x,true,true);if(t!==f){r.lastRuleChanged++;if(!t)r.wasStandoffNowMoves++;else r.differentCarGoes++;}if(p&&f&&p!==f)r.vsRightHand_bothMoveButDifferent++;return}for(const m of 'LSRX')rec(i+1,m==='X'?x:{...x,[i]:{m,t:1}})})(0,{});console.log(r)
