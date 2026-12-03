(() => {
    const target = document.getElementById('backend-status');
    if (!target) return;
    async function refresh() {
        try {
            const response = await fetch('/api/anomalies', {cache:'no-store'});
            if (!response.ok) throw Error(response.status);
            const state = await response.json();
            target.textContent = 'Serveur D connecté · ' + state.stats.unique + ' archives uniques · ' +
                state.stats.errors + ' anomalie(s) dans le laboratoire partagé';
        } catch (_) {
            target.textContent = 'Serveur D indisponible · démonstration locale uniquement';
        }
    }
    refresh();
    setInterval(() => { if (!document.hidden) refresh(); }, 5000);
})();
