(() => {
    'use strict';
    const $ = id => document.getElementById(id);
    const el = (tag, text, cls) => {
        const node = document.createElement(tag);
        node.textContent = text;
        if (cls) node.className = cls;
        return node;
    };
    const notify = kind => document.dispatchEvent(new CustomEvent('nova:context', {detail: kind}));
    const missions = [
        ['duplicate', '01 · Écho temporel', 'Une archive est comptée deux fois.'],
        ['date', '02 · Rupture chronologique', 'Une année sort de la période du musée.'],
        ['source', '03 · Preuve disparue', 'Une archive historique perd sa source.'],
        ['type', '04 · Futur falsifié', 'Une projection est présentée comme historique.']
    ];
    let snapshot = null, history = [], selected = '', active = '', busy = false;

    async function api(path, options) {
        const response = await fetch(path, options);
        const result = await response.json();
        if (!response.ok) throw Error(result.error || response.status);
        return result;
    }

    function render() {
        if (!snapshot) return;
        const {rows: data, issues, stats} = snapshot;
        // La cartographie et NOVA conservent leur contrat d'événements.
        window.memorySnapshot = {rows: data, issues: issues.map(({key,i,kind,msg}) => ({key,i,kind,msg}))};
        document.dispatchEvent(new CustomEvent('memory:update', {detail: window.memorySnapshot}));
        for (const k of ['raw', 'unique', 'errors']) $(k).textContent = stats[k];
        $('score').textContent = stats.score + ' %';
        $('quality').value = stats.score;
        if (!issues.some(f => f.key === selected))
            selected = issues.find(f => f.proposedRows)?.key || issues[0]?.key || '';
        const f = issues.find(f => f.key === selected);
        const box = $('findings');
        box.replaceChildren();
        if (!issues.length) box.append(el('p', '✓ Aucun écart détecté par les quatre règles.', 'ok'));
        for (const x of issues) {
            const wrap = el('div', '', 'finding'), label = el('label', '');
            const radio = document.createElement('input');
            radio.type = 'radio'; radio.name = 'finding'; radio.style.width = 'auto';
            radio.checked = x.key === selected; radio.disabled = busy;
            radio.onchange = () => { selected = x.key; render(); };
            label.append(radio, document.createTextNode(' ' + data[x.i].title + ' — ' + x.msg));
            wrap.append(label); box.append(wrap);
        }
        $('decision').hidden = !f;
        $('decision').querySelector('[value=accept]').disabled = busy || !f?.proposedRows;
        $('decision').querySelector('[value=review]').disabled = busy || !f;
        const comp = $('comparison');
        comp.replaceChildren();
        if (f) {
            const next = f.proposedRows, before = data[f.i];
            const after = next && (f.kind === 'duplicate' ? null : next[f.i]);
            comp.append(el('p', 'Règle : ' + f.msg + '. Correction calculée en D à partir de la référence du musée.'));
            const grid = el('div', '', 'compare');
            for (const [title, rows, record, metric] of [
                ['AVANT', data, before, stats],
                ['APRÈS (PROPOSITION)', next, after, f.proposedStats]
            ]) {
                const card = el('div', '');
                card.append(el('small', title),
                    el('strong', metric ? metric.score + ' %' : 'Non disponible'),
                    el('p', record ? [record.year, record.type, record.source || 'Sans source'].join(' · ')
                        : rows ? 'Doublon supprimé' : 'Vérification manuelle nécessaire'));
                if (metric) card.append(el('small', metric.raw + ' entrées · ' + metric.errors + ' anomalies'));
                grid.append(card);
            }
            comp.append(grid);
        }
        const q = $('search').value.toLowerCase();
        $('rows').replaceChildren();
        data.forEach((r, i) => {
            if (!(r.title + ' ' + r.year + ' ' + r.category).toLowerCase().includes(q)) return;
            const tr = el('tr', ''), title = el('td', r.title + ' · ' + r.category);
            if (/^https?:\/\//i.test(r.source || '')) {
                const link = el('a', ' [source]');
                link.href = r.source; link.target = '_blank'; link.rel = 'noopener noreferrer';
                title.append(link);
            }
            const errors = issues.filter(x => x.i === i);
            tr.append(el('td', r.id), title, el('td', r.year),
                el('td', r.type === 'futur' ? 'Projection fictive' : r.type),
                el('td', errors.map(x => x.msg).join(' / ') || 'Conforme', errors.length ? 'warn' : 'ok'));
            $('rows').append(tr);
        });
        $('history').replaceChildren();
        if (!history.length) $('history').append(el('p', 'Aucune décision enregistrée.'));
        for (const h of [...history].reverse()) {
            const node = el('div', '', 'log');
            node.append(el('strong', h.action + ' · ' + h.title), el('p', h.reason),
                el('small', new Date(h.date).toLocaleString('fr-FR') + ' · conformité ' + h.before.score + '% → ' + h.after.score + '%'));
            $('history').append(node);
        }
        document.querySelectorAll('.mission').forEach(button => {
            button.disabled = busy;
            button.setAttribute('aria-pressed', String(button.dataset.kind === active));
        });
        $('reset').disabled = busy;
        $('radar-state').textContent = issues.length ? 'SIGNAL INSTABLE' : 'SIGNAL STABLE';
        $('radar-core').classList.toggle('unstable', !!issues.length);
        $('resolved').textContent = new Set(history.filter(h => h.action === 'Correction acceptée').map(h => h.kind)).size + ' / 4 types restaurés';
    }

    async function inject(kind) {
        if (busy) return;
        busy = true; render();
        try {
            snapshot = await api('/api/simulation', {method:'POST', body:new URLSearchParams({scenario:kind || 'none'})});
            history = snapshot.history;
            active = kind; selected = ''; $('reason').value = '';
            notify(kind ? 'anomaly:' + kind : 'welcome');
            $('status').textContent = kind ? 'Scénario simulé par le serveur D : ' + missions.find(m => m[0] === kind)[1]
                : 'Simulation réinitialisée · journal serveur conservé.';
        } catch (e) { $('status').textContent = 'Erreur : ' + e.message; }
        finally { busy = false; render(); }
    }

    for (const [kind, title, desc] of missions) {
        const button = el('button', title, 'mission');
        button.type = 'button'; button.append(el('span', desc));
        button.dataset.kind = kind; button.disabled = true;
        button.onclick = () => inject(kind);
        $('missions').append(button);
    }
    $('search').oninput = render;
    $('decision').onsubmit = async e => {
        e.preventDefault();
        if (busy || !snapshot || !active) return;
        const f = snapshot.issues.find(x => x.key === selected);
        const reason = $('reason').value.trim(), decision = e.submitter?.value;
        if (!f || !reason || !['accept', 'review'].includes(decision)) return;
        busy = true; render();
        try {
            const result = await api('/api/corrections', {
                method: 'POST',
                body: new URLSearchParams({scenario: active, key: f.key, decision, reason, revision: String(snapshot.revision)})
            });
            snapshot = result;
            history = result.history;
            $('reason').value = '';
            notify(decision === 'accept' ? (snapshot.issues.length ? 'partial' : 'corrected') : 'review');
            $('status').textContent = 'Décision enregistrée dans le journal du serveur D.';
        } catch (error) { $('status').textContent = 'Erreur : ' + error.message; }
        finally { busy = false; render(); }
    };
    $('reset').onclick = () => inject('');
    $('export').onclick = () => {
        const url = URL.createObjectURL(new Blob([JSON.stringify(history, null, 2)], {type:'application/json'}));
        const link = document.createElement('a');
        link.href = url; link.download = 'journal-data-detective.json'; link.click();
        setTimeout(() => URL.revokeObjectURL(url), 1000);
    };
    async function init() {
        try {
            snapshot = await api('/api/anomalies');
            history = snapshot.history;
            active = snapshot.active;
            render();
            $('status').textContent = 'Serveur D connecté · choisissez une mission.';
        } catch (error) {
            $('status').textContent = 'Archives indisponibles : ' + error.message + '. Lancez le serveur D.';
        }
    }
    init();
    // Les actions effectuées dans curl sont visibles sans recharger le navigateur.
    setInterval(async () => {
        if (busy || !snapshot || document.hidden) return;
        const previous = snapshot.revision;
        try {
            const fresh = await api('/api/anomalies');
            if (busy || snapshot.revision !== previous || fresh.revision === previous) return;
            snapshot = fresh; history = fresh.history; active = fresh.active; selected = '';
            $('status').textContent = 'État synchronisé avec le serveur D.';
            render();
            notify(fresh.issues.length ? 'anomaly:' + active : 'corrected');
        } catch (_) { /* conserver le dernier état valide */ }
    }, 2500);
})();
