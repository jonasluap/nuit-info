/* Reuse the exact same avatar as the V19 museum, without replacing the Sport Lab controller. */
(()=>{'use strict';
 const roots=[...document.querySelectorAll('[data-nova-hologram]')];
 if(typeof window.createNovaAvatar!=='function')return;
 for(const root of roots){root.dataset.mood='welcome';window.createNovaAvatar(root.querySelector('canvas'),root);}
 const moods={error:'anomaly',success:'corrected','mode-proposed':'scan','mode-changed':'corrected','technical-signal':'scan',page:'welcome'};
 window.addEventListener('museum:context',event=>{
  const mood=moods[event.detail?.type]||'welcome';
  for(const root of roots)root.dataset.mood=mood;
 });
})();
