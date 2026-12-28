"""Uma conexão só com o Supabase, usada por todos os pedidos.

Criar um cliente por pedido enchia a memória do servidor até ele cair: cada um
abre as próprias conexões e certificados, e ninguém fecha. O cliente do httpx
pode ser usado por várias threads ao mesmo tempo; por isso HTTP/1.1, em que
cada pedido em andamento tem a sua conexão.
"""
import os
from threading import Lock

import httpx
from dotenv import load_dotenv
from supabase import Client, ClientOptions, create_client

load_dotenv()

_trava = Lock()
_clientes: dict[tuple[str, str], Client] = {}


def _conexoes() -> httpx.Client:
    return httpx.Client(
        transport=httpx.HTTPTransport(retries=2, limits=httpx.Limits(max_connections=40, max_keepalive_connections=8, keepalive_expiry=20)),
        timeout=httpx.Timeout(30, pool=30), follow_redirects=True,
    )


def get_supabase() -> Client:
    url = os.environ.get("SUPABASE_URL")
    key = os.environ.get("SUPABASE_KEY")
    if not url or not key:
        raise RuntimeError(
            f"Variáveis de ambiente não configuradas. "
            f"SUPABASE_URL={'SET' if url else 'MISSING'}, "
            f"SUPABASE_KEY={'SET' if key else 'MISSING'}"
        )
    with _trava:
        if (url, key) not in _clientes:
            _clientes[url, key] = create_client(url, key, ClientOptions(httpx_client=_conexoes(), auto_refresh_token=False, persist_session=False))
        return _clientes[url, key]
