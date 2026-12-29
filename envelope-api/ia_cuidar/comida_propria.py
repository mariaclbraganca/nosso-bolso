"""Comidas com o nome que a pessoa escreveu, fora da lista do app: {x_nome_kcal: descrição}."""
from __future__ import annotations

import re


def limpar(dados, conhecidos) -> dict:
    limpos = {}
    for k, v in list(dados.items())[:20] if isinstance(dados, dict) else []:
        if not isinstance(k, str) or not re.fullmatch(r"x_[a-z0-9-]{1,40}_(\d{1,3}|sem)", k) or not isinstance(v, dict) or not str(v.get("n") or "").strip():
            continue
        kcal = v.get("k")
        tem = v.get("tem") if isinstance(v.get("tem"), list) else []
        limpos[k] = {
            "n": str(v["n"])[:60], "v": str(v.get("v") or "")[:60],
            "k": kcal if isinstance(kcal, int) and not isinstance(kcal, bool) and 0 <= kcal <= 900 else None,
            "gr": str(v.get("gr") or "")[:10], "tem": [str(t)[:10] for t in tem[:5]],
            "base": v["base"] if v.get("base") in conhecidos else "", "est": v.get("est") is True, "par": str(v.get("par") or "")[:60],
        }
    return limpos
