/* One curatorial map; the existing catalogue and all archive IDs stay unchanged. */
(function(root,factory){const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.MuseumRooms=api})(typeof globalThis!=='undefined'?globalThis:this,()=>{
 const rooms=[
 {id:'body',n:'01',title:'Le corps augmenté',short:'Corps augmenté',description:'Soigner, protéger et nourrir le corps sans oublier ses limites biologiques.',ids:[13,21],image:'heart',accent:'#d7aa83'},
 {id:'communication',n:'02',title:'Les frontières de la pensée',short:'Communication & IA',description:'Communiquer sans écran et déléguer des tâches sans perdre le contrôle.',ids:[18,19],image:'ai',accent:'#8acdc7'},
 {id:'mobility',n:'03',title:'La ville de demain',short:'Mobilité & habitat',description:'Des déplacements aériens aux maisons autonomes : imaginer une ville sûre, sobre et habitable.',ids:[15,22],image:'car',accent:'#9fbad9'},
 {id:'culture',n:'04',title:'Les mémoires du vivant',short:'Culture & environnement',description:'Préserver les souvenirs humains et les écosystèmes marins : deux façons de transmettre un avenir.',ids:[23,24],image:'memory',accent:'#88bfa9'}];
 const special={id:'insolite',n:'EX',title:'Les objets disparus',short:'Collection insolite',description:'Et si le téléphone, les cartes, le repas et les vêtements changeaient de forme ?',ids:[14,17,16,20],image:'ring',accent:'#d8bc86'};
 const aliases={habitat:'mobility',ocean:'culture'};
 const byId=id=>rooms.find(r=>r.id===(aliases[id]||id))||(id===special.id?special:null);
 const roomFor=id=>[...rooms,special].find(r=>r.ids.includes(Number(id)));
 function select(catalog,room,tour){const r=byId(room);if(r)return r.ids.map(id=>catalog.find(x=>x.id===id)).filter(Boolean);if(tour==='thematic')return [...rooms,special].flatMap(r=>r.ids.map(id=>catalog.find(x=>x.id===id))).filter(Boolean);return catalog.slice()}
 function galleryHref(room,id){const params=new URLSearchParams();if(room)params.set('room',byId(room)?.id||room);if(id!=null)params.set('exhibit',id);return 'future-2045.html'+(params.size?'?'+params:'')}
 function timeline(rows){return rows.filter(r=>Number.isFinite(r.year)&&r.year>=2006&&r.year<=2046).slice().sort((a,b)=>a.year-b.year||a.id-b.id)}
 return {rooms,special,byId,roomFor,select,galleryHref,timeline};
});
