/* Native spatial layout and movement, shared by renderer and tests. */
(function(root,factory){const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.MuseumWorldCore=api})(globalThis,()=>{
'use strict';const W=7.6,L=18,DOOR=2.65,R=.34,HEIGHT=5.5,clamp=(n,a,b)=>Math.max(a,Math.min(b,n));
function layout(rooms,catalog){const all=[{id:'hall',n:'00',title:'Le grand hall',short:'Accueil',description:'Quatre salles, une exposition temporaire. Un futur à questionner.',accent:'#d9bd87',ids:[]},...rooms.rooms,rooms.special];const loans=new Set(rooms.special.ids),seen=new Set();return all.map((r,i)=>({...r,i,z:i*L,exhibits:r.ids.filter(id=>{if(i>0&&i<all.length-1&&loans.has(id))return false;if(seen.has(id))return false;seen.add(id);return true}).map((id,j)=>({id,room:r.id,key:r.id+'-'+id,x:(j%2===0?-1:1)*4.4,z:i*L+[-4,0,4,5][j],product:catalog.find(p=>p.id===id)}))}));}
function roomAt(rooms,z){return rooms[clamp(Math.floor((z+L/2)/L),0,rooms.length-1)];}
function canStand(rooms,x,z){if(Math.abs(x)>W-R||z< -L/2+R||z>rooms.at(-1).z+L/2-R)return false;for(let i=1;i<rooms.length;i++){if(Math.abs(z-(rooms[i].z-L/2))<.32+R&&Math.abs(x)>DOOR-R)return false;}if([-4.6,4.6].some(hx=>Math.hypot(x-hx,z-2)<1.30+R))return false;for(const room of rooms){if(Math.abs(z-room.z)>L)continue;for(const e of room.exhibits){if(Math.hypot(x-e.x,z-e.z)<1.46+R)return false;}}return true;}
function move(rooms,p,dx,dz){const steps=Math.max(1,Math.ceil(Math.hypot(dx,dz)/.15));let x=p.x,z=p.z;for(let i=0;i<steps;i++){const nx=x+dx/steps,nz=z+dz/steps;if(canStand(rooms,nx,z))x=nx;if(canStand(rooms,x,nz))z=nz;}return {...p,x,z};}
function angleDiff(a,b){return Math.atan2(Math.sin(b-a),Math.cos(b-a));}
function lookAt(p,x,z){return Math.atan2(x-p.x,z-p.z);}
function viewPoint(e){const x=e.x<0?-.75:.75,z=e.z-3.25;return {x,z,yaw:Math.atan2(e.x-x,e.z-z),pitch:.035};}
function route(p,e){const v=viewPoint(e);return [{x:0,z:p.z},{x:0,z:v.z},{x:v.x,z:v.z},v].filter((v,i,a)=>i===0?Math.hypot(v.x-p.x,v.z-p.z)>.03:Math.hypot(v.x-a[i-1].x,v.z-a[i-1].z)>.03||i===a.length-1);}
function nearest(rooms,p,max=7){let result=null,best=Infinity;for(const r of rooms)for(const e of r.exhibits){const d=Math.hypot(e.x-p.x,e.z-p.z),a=Math.abs(angleDiff(p.yaw,lookAt(p,e.x,e.z)));if(d<=max&&a<1.1&&d+a*2<best){best=d+a*2;result=e;}}return result;}
return {W,L,DOOR,R,HEIGHT,layout,roomAt,canStand,move,angleDiff,lookAt,viewPoint,route,nearest};});
