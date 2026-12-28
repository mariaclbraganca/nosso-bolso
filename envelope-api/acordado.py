"""O plano gratuito do Render dorme depois de 15 minutos sem visita e leva perto
de um minuto para acordar. O próprio servidor se visita pelo endereço público.

O aviso do GitHub (manter-api-acordada.yml) continua como reserva: ele deveria
rodar a cada 10 minutos, mas na prática atrasa horas.
"""
import os
from threading import Event, Thread

import httpx

INTERVALO = 10 * 60


def visitar(url: str) -> bool:
    """Falhou? Tenta na próxima: isto nunca pode derrubar o servidor."""
    try:
        return httpx.get(url, timeout=30).status_code == 200
    except Exception:
        return False


def _repetir(url: str, parar: Event, intervalo: float) -> None:
    while not parar.wait(intervalo):
        visitar(url)


def manter_acordado(intervalo: float = INTERVALO) -> Event | None:
    """Só no Render, que informa o próprio endereço. No computador não faz nada."""
    url = os.environ.get("RENDER_EXTERNAL_URL")
    if not url:
        return None
    parar = Event()
    Thread(target=_repetir, args=(f"{url.rstrip('/')}/", parar, intervalo), name="acordado", daemon=True).start()
    return parar
