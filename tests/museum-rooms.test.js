const assert=require('node:assert/strict'),fs=require('node:fs'),vm=require('node:vm'),M=require('../public/js/museum-rooms'),base=require('../data/inventions.json');const ctx={window:{}};vm.runInNewContext(fs.readFileSync(require.resolve('../public/js/future-catalog.js'),'utf8'),ctx);const C=ctx.window.FutureCatalog;let count=0;function test(n,f){f();count++;console.log('PASS',n)}
test('four permanent rooms and one temporary exhibition partition twelve existing exhibits',()=>{assert.equal(M.rooms.length,4);assert(M.rooms.every(r=>r.ids.length===2));const ids=[...M.rooms,M.special].flatMap(r=>r.ids);assert.equal(ids.length,12);assert.equal(new Set(ids).size,12);assert.deepEqual([...ids].sort((a,b)=>a-b),Array.from(C,x=>x.id).sort((a,b)=>a-b))});
for(const r of M.rooms)test('room filter '+r.id,()=>assert.deepEqual(Array.from(M.select(C,r.id),x=>x.id),r.ids));
test('thematic guided tour contains all twelve once',()=>assert.deepEqual(Array.from(M.select(C,null,'thematic'),x=>x.id),[...M.rooms,M.special].flatMap(r=>r.ids)));
test('temporary collection holds four exclusive exhibits',()=>assert.deepEqual(Array.from(M.select(C,'insolite'),x=>x.id),[14,17,16,20]));
test('default gallery preserved',()=>assert.deepEqual(Array.from(M.select(C),x=>x.id),Array.from(C,x=>x.id)));
test('unknown room safely falls back',()=>assert.equal(M.select(C,'not-found').length,12));
test('chronology covers 2006 to 2046 and retains all entries',()=>{const t=M.timeline(base);assert.equal(t.length,24);assert.equal(t[0].year,2006);assert.equal(t.at(-1).year,2046);assert.equal(t.filter(r=>r.type==='historique').length,8)});
test('context links preserve room and object',()=>assert.equal(M.galleryHref('insolite',17),'future-2045.html?room=insolite&exhibit=17'));
test('former room links still resolve',()=>{assert.equal(M.byId('habitat').id,'mobility');assert.equal(M.byId('ocean').id,'culture');assert.equal(M.galleryHref('ocean',24),'future-2045.html?room=culture&exhibit=24')});
test('all twelve works resolve to their unique actual location',()=>{for(const r of [...M.rooms,M.special])for(const id of r.ids)assert.equal(M.roomFor(id).id,r.id)});
console.log(count+' room tests passed');
