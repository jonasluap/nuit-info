const assert=require('node:assert/strict'),A=require('../public/js/autonomy-core'),E=require('../public/js/detective-engine'),base=require('../data/inventions.json');
let count=0;function test(name,fn){fn();count++;console.log('PASS',name)}function at(k,n){let s=A.initial(k);for(let i=0;i<n;i++)s=A.step(s);return s}
for(const k of Object.keys(A.names))test(k+' advances automatically',()=>{let a=at(k,1),b=at(k,12);assert.equal(b.t,12);assert.notDeepEqual(a,b);assert.ok(Number.isFinite(b.value));assert.ok(b.action)});
test('heart responds to changing target',()=>{assert.ok(at('heart',10).value>at('heart',4).value);assert.ok(at('heart',15).value<at('heart',10).value)});
test('car reroutes on obstacle',()=>assert.match(at('car',6).action,/corridor B/));
test('cards play legal moves and win',()=>{let s=A.initial('cards');for(let i=0;i<4;i++){const prior=s.card;s=A.step(s);assert.ok(prior.c===s.card.c||prior.n===s.card.n)}assert.equal(s.hand.length,0);assert.equal(s.moves,4)});
test('unvisited objects preferred',()=>{const c=[{id:1,category:'x'},{id:2,category:'x'},{id:3,category:'y'}];assert.equal(A.pick(c,new Set([1,2]),{x:2},1).id,3)});
test('all safe incidents can be repaired, unknown retained',()=>{let rows=E.clone(base);for(let n=0;n<4;n++){rows=A.incident(rows,base,E,n).rows;let issue;while(issue=E.inspect(rows,base).find(x=>x.safe)){rows=E.fix(rows,issue,base)}}assert.ok(rows.some(x=>x.id>=9000));assert.equal(E.stats(rows,base).safe,0);assert.ok(E.stats(rows,base).errors>0);assert.equal(base.length,24)});
console.log(count+' autonomy tests passed');
