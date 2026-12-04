(() => {
    'use strict';
    const $ = id => document.getElementById('server-' + id);
    if (!$('status')) return;
    let state, busy = false;
    async function request(path, fields) {
        const response = await fetch(path, fields ? {method:'POST', body:new URLSearchParams(fields)} : {cache:'no-store'});
        const data = await response.json();
        if (!response.ok) throw Error(data.error || response.status);
        return data;
    }
    function proof() {
        const f = state?.issues.find(x => x.key === $('finding').value);
        $('proof').textContent = f ? f.msg + ' — ' + state.rows[f.i].title +
            ' | Intégrité : ' + state.stats.score + '% → ' +
            (f.proposedStats ? f.proposedStats.score + '%' : 'à vérifier') : '';
        $('decision').querySelector('[value=accept]').disabled = busy || !f?.proposedRows;
        $('decision').querySelector('[value=review]').disabled = busy || !f;
    }
    function render() {
        if (!state) return;
        const s = state.stats, previous = $('finding').value;
        $('metrics').textContent = s.raw + ' entrées · ' + s.unique + ' archives uniques · ' + s.errors + ' anomalie(s) · Intégrité ' + s.score + '%';
        $('findings').textContent = state.issues.length ? state.issues.map(f => state.rows[f.i].title + ' : ' + f.msg).join(' | ') : 'Aucune anomalie active.';
        $('finding').replaceChildren(...state.issues.map(f => new Option(state.rows[f.i].title + ' — ' + f.msg, f.key)));
        if (state.issues.some(f => f.key === previous)) $('finding').value = previous;
        $('decision').hidden = !state.issues.length;
        $('start').disabled = $('reset').disabled = busy;
        proof();
        $('history').replaceChildren(...state.history.slice().reverse().map(h => {
            const li = document.createElement('li');
            li.textContent = h.action + ' · ' + h.title + ' · ' + h.reason + ' · ' + h.before.score + '% → ' + h.after.score + '%';
            return li;
        }));
    }
    async function mutate(path, fields) {
        if (busy) return;
        busy = true; render();
        try { state = await request(path, fields); $('reason').value = ''; $('status').textContent = 'Décision / scénario enregistré sur le serveur.'; }
        catch(e) { $('status').textContent = 'Erreur : ' + e.message; }
        finally { busy = false; render(); }
    }
    $('finding').onchange = proof;
    $('start').onclick = () => mutate('/api/simulation', {scenario:$('mission').value});
    $('reset').onclick = () => mutate('/api/simulation', {scenario:'none'});
    $('decision').onsubmit = e => {
        e.preventDefault();
        if (!state || busy || !$('reason').value.trim()) return;
        const decision = e.submitter?.value;
        if (!['accept','review'].includes(decision)) return;
        mutate('/api/corrections', {scenario:state.active,key:$('finding').value,reason:$('reason').value.trim(),decision,revision:String(state.revision)});
    };
    async function refresh() {
        if (busy || document.hidden) return;
        const prior = state;
        try {
            const fresh = await request('/api/anomalies');
            if (busy || state !== prior || (state && fresh.revision === state.revision)) return;
            state = fresh; render(); $('status').textContent = 'Synchronisé avec les archives du serveur D.';
        } catch(e) { $('status').textContent = 'Serveur D indisponible : ' + e.message; }
    }
    refresh(); setInterval(refresh, 2500);
})();
