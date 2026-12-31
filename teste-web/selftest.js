window.UI = {
  route: { name: 'ajustes' },
  go(name) { this.route = { name }; document.getElementById('titulo').textContent = name; }
};

function db() {
  return new Promise((ok, no) => {
    const r = indexedDB.open('teste', 1);
    r.onupgradeneeded = () => r.result.createObjectStore('kv');
    r.onsuccess = () => ok(r.result);
    r.onerror = () => no(r.error);
  });
}
const done = r => new Promise((ok, no) => { r.onsuccess = () => ok(r.result); r.onerror = () => no(r.error); });

window.__selftest = async function () {
  const out = { origin: location.origin, secure: isSecureContext, subtle: !!(crypto && crypto.subtle) };
  try {
    await crypto.subtle.generateKey({ name: 'ECDSA', namedCurve: 'P-256' }, false, ['sign', 'verify']);
    out.ecdsa = true;
  } catch (e) { out.ecdsa = String(e); }
  try {
    const base = await db();
    const store = () => base.transaction('kv', 'readwrite').objectStore('kv');
    out.indexedDBBefore = (await done(store().get('marca'))) || null;
    await done(store().put('gravado', 'marca'));
    out.indexedDB = true;
  } catch (e) { out.indexedDB = String(e); }
  try {
    out.localStorageBefore = localStorage.getItem('marca');
    localStorage.setItem('marca', 'gravado');
  } catch (e) { out.localStorage = String(e); }
  await new Promise(r => setTimeout(r, 1500));
  out.sideHidden = getComputedStyle(document.querySelector('.side')).display === 'none';
  out.slider = !!document.getElementById('pp-vidro');
  out.topHidden = getComputedStyle(document.querySelector('.hamb')).display === 'none';
  document.getElementById('saida').textContent = JSON.stringify(out, null, 2);
  return JSON.stringify(out);
};
