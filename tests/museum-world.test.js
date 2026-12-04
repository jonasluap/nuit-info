const test=require('node:test'),assert=require('node:assert/strict'),W=require('../public/js/museum-world-core.js'),M=require('../public/js/museum-rooms.js');const C=Array.from({length:12},(_,i)=>({id:i+13,kind:'test'})),rooms=W.layout(M,C);
test('six connected spaces, twelve physical pieces with no duplicates',()=>{assert.equal(rooms.length,6);assert.equal(new Set(rooms.flatMap(r=>r.exhibits.map(e=>e.id))).size,12);assert.equal(rooms.flatMap(r=>r.exhibits).length,12);assert.equal(rooms.at(-1).exhibits.length,4);assert(rooms.slice(1,-1).every(r=>r.exhibits.length===2))});
test('walls and outer limits block walking',()=>{assert(!W.canStand(rooms,7.5,0));assert(!W.canStand(rooms,0,-10));assert(!W.canStand(rooms,4,9));assert(W.canStand(rooms,0,9))});
test('doorways can be crossed, adjacent wall cannot',()=>{let p=W.move(rooms,{x:0,z:7},0,5);assert(p.z>9);p=W.move(rooms,{x:4,z:7},0,5);assert(p.z<9)});
test('pedestal collisions',()=>{const e=rooms[1].exhibits[0];assert(!W.canStand(rooms,e.x,e.z));assert(W.canStand(rooms,0,e.z))});
test('guided route reaches all twelve exhibits without wall collision',()=>{let p={x:0,z:-4};for(const e of rooms.slice(1).flatMap(r=>r.exhibits)){for(const wp of W.route(p,e)){p=W.move(rooms,p,wp.x-p.x,wp.z-p.z);assert(Math.hypot(p.x-wp.x,p.z-wp.z)<.01,JSON.stringify({p,wp,e:e.id}))}assert.equal(W.roomAt(rooms,p.z).id,e.room)}});
test('inspection requires distance and facing',()=>{let e=rooms[1].exhibits[0],p=W.viewPoint(e);assert.equal(W.nearest(rooms,p).id,e.id);assert.equal(W.nearest(rooms,{x:0,z:-4,yaw:0}),null)});
test('special exhibition retains ids and removes physical duplicates',()=>assert.deepEqual(rooms.at(-1).exhibits.map(e=>e.id),M.special.ids));

test('merged rooms contain their original two pieces',()=>{assert.deepEqual(rooms.find(r=>r.id==='mobility').exhibits.map(e=>e.id),[15,22]);assert.deepEqual(rooms.find(r=>r.id==='culture').exhibits.map(e=>e.id),[23,24]);});
