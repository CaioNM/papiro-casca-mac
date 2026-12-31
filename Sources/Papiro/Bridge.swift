/// Scripts injetados nas telas: ligam a página à barra lateral, à barra de ferramentas
/// e aos menus nativos. Não contêm nada do Motor.
enum Bridge {
    /// Antes da página: os atalhos que existem nos menus nativos não são tratados duas vezes.
    static let shortcuts = """
    window.addEventListener('keydown', function (e) {
      if (!e.metaKey) return;
      const c = e.code;
      const mine = c.indexOf('Digit') === 0 || c === 'KeyN' || c === 'KeyK' || c === 'Comma' ||
        (c === 'KeyL' && e.shiftKey) || (c === 'Slash' && e.shiftKey) ||
        (c === 'KeyS' && e.ctrlKey) || (c === 'KeyT' && e.altKey);
      if (mine) e.stopImmediatePropagation();
    }, true);
    """

    static func script(glass: Double) -> String {
        """
        (function () {
          const post = m => window.webkit.messageHandlers.papiro.postMessage(m);
          const style = document.createElement('style');
          style.textContent = [
            '.side,#mbar,#b-tools{display:none !important}',
            '#app{position:static !important;inset:auto !important;height:100vh;border-radius:0 !important;box-shadow:none !important;transform:none !important;background:var(--bg) !important}',
            '.main{padding-left:22px !important;padding-right:22px !important}',
            '.main::before{display:none !important}',
            'html body,html body[data-wall]{background:var(--bg) !important}',
            '#top .hamb,#top [data-act="gsearch"],#top #savePill,#top [data-act="themeToggle"],#top .b-cron,#top .b-cal,#top .mac-title{display:none !important}',
            '#top{min-height:0}',
            '#top .menu{margin-left:auto}',
            '#top .menu > .btn.acc{visibility:hidden;width:1px;padding:0;min-width:0;overflow:hidden}'
          ].join('');
          document.head.appendChild(style);
          window.bTools = () => post({ type: 'tools' });
          let glass = \(glass), sentNav = '', sentState = '', route = '';
          function addSlider() {
            const view = document.getElementById('view') || document.getElementById('main');
            if (!view || document.getElementById('pp-vidro')) return;
            const card = document.createElement('div');
            card.className = 'card mb';
            card.id = 'pp-vidro';
            card.innerHTML = '<div class="card-h">Intensidade do vidro do menu lateral</div>' +
              '<input type="range" min="0" max="100" aria-label="Intensidade do vidro do menu lateral" style="width:100%">';
            const input = card.querySelector('input');
            input.value = Math.round(glass * 100);
            input.oninput = () => { glass = input.value / 100; post({ type: 'glass', value: glass }); };
            view.appendChild(card);
          }
          function sync() {
            const ui = window.UI;
            if (!ui) return;
            // o menu é lido da própria tela: respeita a modalidade e traz os selos
            const groups = [];
            for (const el of document.querySelectorAll('#nav > *')) {
              if (el.tagName === 'H6') { groups.push({ title: el.textContent.trim(), items: [] }); continue; }
              if (!el.dataset.to || !groups.length) continue;
              const badge = el.querySelector('.badge'), label = el.querySelector('span:not(.badge)');
              groups[groups.length - 1].items.push({
                id: el.dataset.to, title: (label || el).textContent.trim(),
                badge: badge ? badge.textContent.trim() : '', accent: !!(badge && badge.classList.contains('mn'))
              });
            }
            const css = getComputedStyle(document.documentElement);
            const data = JSON.stringify({ groups,
              acc: css.getPropertyValue('--acc').trim(), ink: css.getPropertyValue('--acc-ink').trim() });
            if (groups.length && data !== sentNav) { sentNav = data; route = ''; post(Object.assign({ type: 'nav' }, JSON.parse(data))); }
            const name = ui.route && ui.route.name;
            if (sentNav && name && name !== route) { route = name; post({ type: 'route', id: name }); }
            const pill = document.getElementById('savePill');
            const theme = window.Store && window.Store.state && window.Store.state.settings.theme;
            const state = JSON.stringify({ saved: pill ? pill.textContent.trim() : '', theme: theme ? theme.mode : 'system' });
            if (state !== sentState) { sentState = state; post(Object.assign({ type: 'state' }, JSON.parse(state))); }
            if (name === 'ajustes' && (!ui.route.sub || ui.route.sub === 'personalizacao')) addSlider();
          }
          setInterval(sync, 250);
        })();
        """
    }
}
