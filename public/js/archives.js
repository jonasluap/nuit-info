'use strict';
const form=document.querySelector('#filters'), cards=document.querySelector('#archives'), summary=document.querySelector('#summary');
const element=(tag,text)=>{const node=document.createElement(tag);node.textContent=text;return node;};
async function json(url, options){
    const r=await fetch(url,options);
    const value=await r.json();
    if(!r.ok)throw Error(value.error||r.status);
    return value;
}
async function load(){
    try{
        const query=new URLSearchParams(new FormData(form));
        for(const [k,v] of [...query])if(!v)query.delete(k);
        const [rows,votes]=await Promise.all([json('/api/inventions?'+query),json('/api/votes')]);
        cards.replaceChildren();summary.textContent=rows.length+' archive(s)';
        for(const row of rows){
            const card=element('article','');
            card.append(element('small',row.year+' · '+row.category+' · '+(row.type==='futur'?'Projection fictive':'Historique')),element('h2',row.title),element('p',row.description));
            if(row.source&&/^https?:\/\//i.test(row.source)){
                const link=element('a','Source historique');link.href=row.source;link.rel='noopener noreferrer';card.append(link);
            }
            const count=element('p','Votes : '+(votes[row.id]||0)),button=element('button','Soutenir cette archive');
            button.type='button';
            button.onclick=async()=>{button.disabled=true;try{
                const result=await json('/api/votes',{method:'POST',body:new URLSearchParams({id:String(row.id)})});
                count.textContent='Votes : '+result.votes;
            }catch(e){summary.textContent=e.message;}finally{button.disabled=false;}};
            card.append(count,button);cards.append(card);
        }
    }catch(e){summary.textContent='Erreur : '+e.message;}
}
form.onsubmit=e=>{e.preventDefault();load();};
(async()=>{try{for(const category of await json('/api/categories')){
    const option=element('option',category.name);option.value=category.name;form.elements.category.append(option);
}}catch(e){summary.textContent=e.message;}await load();})();
