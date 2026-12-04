/* Optional local Windows speech bridge. Native speech remains available on deployed sites. */
(()=>{'use strict';
 const native=window.speechSynthesis;
 const client=globalThis.crypto?.randomUUID?.()||Math.random().toString(36).slice(2)+Date.now();
 let seq=0, active=null, mode=false;
 const isLocal=['localhost','127.0.0.1'].includes(location.hostname);
 const ready=isLocal?fetch('/api/nova-local/status',{cache:'no-store'}).then(r=>r.ok?r.json():null).then(d=>mode=d?.windowsVoice===true).catch(()=>false):Promise.resolve(false);
 function send(action,body){return fetch('/api/nova-local/'+action,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({client,...body}),keepalive:action==='cancel'}).then(async r=>{const d=await r.json();if(!r.ok)throw Error(d.error||'Voice unavailable');return d;});}
 function cancel(){const n=++seq;active=null;if(mode)send('cancel',{seq:n}).catch(()=>{});native?.cancel();}
 function speak(u){const n=++seq;active=u;ready.then(()=>{if(n!==seq)return;if(!mode){active=null;native?.speak(u);return;}u.onstart?.({});send('speak',{seq:n,text:u.text}).then(d=>{if(n!==seq)return;active=null;if(d.status==='done')u.onend?.({});else u.onerror?.({error:'cancelled'});}).catch(e=>{if(n!==seq)return;active=null;u.onerror?.({error:e.message});console.warn('NOVA Windows:',e.message);});});}
 window.NovaSpeech={speak,cancel,resume(){native?.resume()},get speaking(){return !!active||!!native?.speaking}};
 window.addEventListener('pagehide',cancel);
})();
