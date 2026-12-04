const test=require('node:test'),assert=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path');
const read=f=>fs.readFileSync(path.join(__dirname,'../public',f),'utf8');
const links=html=>[...html.matchAll(/<a\b[^>]*\bhref="([^"]+)"/g)].map(m=>m[1]);
test('the 3D museum is the central navigation with exactly four destinations',()=>{
 const nav=read('museum-world.html').match(/<nav aria-label="Navigation principale">([\s\S]*?)<\/nav>/)[1];
 assert.deepEqual(links(nav),['museum-plan.html','future-2045.html','data-detective.html','sport-lab/index.html']);
});
test('secondary pages link only to the 3D museum, internal anchors and source documents',()=>{
 for(const page of ['museum-plan.html','future-2045.html','data-detective.html','sport-lab/index.html']){
  const hrefs=links(read(page));assert(hrefs.some(h=>/^(?:\.\.\/)?museum-world\.html(?:[?#]|$)/.test(h)),page);
  assert(hrefs.every(h=>h.startsWith('#')||/^(?:\.\.\/)?museum-world\.html(?:[?#]|$)/.test(h)||h==='../data/inventions.json'||/^https?:\/\//.test(h)),page+': '+hrefs.join(', '));
 }
});
test('dynamic exhibit links return to the 3D museum',()=>{
 const plan=read('js/museum-plan.js'),gallery=read('js/cinematic-gallery.js');
 assert(!plan.includes('M.galleryHref('));
 assert(plan.includes('museum-world.html?exhibit='));
 assert(plan.includes('museum-world.html?room='));
 assert(gallery.includes('museum-world.html?exhibit='));
 assert(!gallery.includes('link.href="data-detective.html?exhibit='));
});
