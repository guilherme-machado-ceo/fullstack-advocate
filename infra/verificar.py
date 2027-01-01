"""Confere se as páginas de docs/ só apontam para arquivos e seções que existem."""
import pathlib
import re
import sys

docs = pathlib.Path(__file__).resolve().parent.parent / "docs"
erros = []
for nome in ("index.html", "tese.html"):
    texto = (docs / nome).read_text(encoding="utf-8")
    ids = set(re.findall(r'\bid="([^"]+)"', texto))
    alvos = re.findall(r'(?:href|src)="([^"]+)"', texto) + re.findall(r"url\(['\"]?([^)'\"]+)", texto)
    for alvo in alvos:
        if re.match(r"[a-z]+:|//", alvo):
            continue
        arquivo, _, secao = alvo.partition("#")
        if arquivo and not (docs / arquivo).is_file():
            erros.append(f"{nome}: arquivo ausente: {alvo}")
        if not arquivo and secao and secao not in ids:
            erros.append(f"{nome}: seção ausente: {alvo}")
print("\n".join(erros) or "Tudo certo.")
sys.exit(bool(erros))
