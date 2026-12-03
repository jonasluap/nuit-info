(() => {
    'use strict';
    const target = document.getElementById('backend-status');
    const reference = document.getElementById('backend-reference');
    if (!target) return;
    let running = false;
    async function read(path) {
        const response = await fetch(path, {cache:'no-store'});
        if (!response.ok) throw Error(response.status);
        return response.json();
    }
    async function refresh() {
        if (running) return;
        running = true;
        try {
            const [catalogue, state] = await Promise.all([read('/api/stats'), read('/api/anomalies')]);
            target.textContent = 'Serveur D connecté · ' + state.stats.unique + ' archives uniques · ' +
                state.stats.errors + ' anomalie(s) dans le laboratoire partagé';
            if (reference) reference.textContent = 'Référence D : ' + catalogue.total +
                ' archives · ' + catalogue.future2045 + ' objets fictifs de 2045 (hors simulation locale)';
        } catch (_) {
            target.textContent = 'Serveur D indisponible';
            if (reference) reference.textContent = 'La démonstration locale nécessite un catalogue accessible.';
        } finally { running = false; }
    }
    refresh();
    setInterval(() => { if (!document.hidden) refresh(); }, 5000);
})();
