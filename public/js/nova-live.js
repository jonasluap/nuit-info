/* Shared NOVA projection: the identical procedural point-cloud renderer used in the gallery. */
(()=>{'use strict';
const hosts=[...document.querySelectorAll('.nova-hologram')];
if(typeof window.createNovaAvatar!=='function')return;
const scene=document.getElementById('scene'),panel=document.getElementById('jury-panel'),pause=document.getElementById('pause');
function mood(phase){if(['detect','proof','review','pending','defer'].includes(phase))return 'anomaly';if(['repair','verified','accept'].includes(phase))return 'corrected';return 'welcome';}
for(const host of hosts){
 const jury=host.classList.contains('j14-avatar');
 const source=jury?panel:scene;
 host.innerHTML='<span class="nova-projection-label">✧ PROJECTION / GUIDE 01</span><canvas class="nova-avatar" aria-hidden="true"></canvas>';
 host.dataset.view='portrait';
 const sync=()=>{host.dataset.mood=mood(source?.dataset[jury?'state':'phase']);host.dataset.paused=String(pause?.getAttribute('aria-pressed')==='true');};
 sync();
 if(source)new MutationObserver(sync).observe(source,{attributes:true,attributeFilter:[jury?'data-state':'data-phase']});
 if(pause)new MutationObserver(sync).observe(pause,{attributes:true,attributeFilter:['aria-pressed']});
 window.createNovaAvatar(host.querySelector('canvas'),host);
}
})();
