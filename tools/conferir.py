"""Confere os dois relatórios do autoteste (1ª e 2ª abertura)."""
import json
import sys

first, second = (json.load(open(p, encoding="utf-8")) for p in sys.argv[1:3])
checks = {
    "contexto seguro (licença depende disso)": first.get("secure") is True,
    "crypto.subtle": first.get("subtle") is True and first.get("ecdsa") is True,
    "IndexedDB grava": first.get("indexedDB") is True,
    "IndexedDB persiste após reabrir": second.get("indexedDBBefore") == "gravado",
    "localStorage persiste após reabrir": second.get("localStorageBefore") == "gravado",
    "menu da página oculto": first.get("sideHidden") is True,
    "controle de vidro em Ajustes": first.get("slider") is True,
    "botões da página substituídos pelos nativos": first.get("topHidden") is True,
}
print(json.dumps({"1": first, "2": second}, indent=2, ensure_ascii=False))
for name, ok in checks.items():
    print("OK   " if ok else "FALHA", name)
sys.exit(0 if all(checks.values()) else 1)
