from dotenv import load_dotenv
load_dotenv()

# A família está no Brasil: "hoje" é o dia de Brasília, não o do servidor (UTC).
import os, time
os.environ["TZ"] = "America/Sao_Paulo"
if hasattr(time, "tzset"):
    time.tzset()

from fastapi import Depends, FastAPI
from acordado import manter_acordado
from auth import AuthUser, get_current_user
from fastapi.middleware.cors import CORSMiddleware
from routes import envelopes, transacoes, dashboard, abastecer, fixos, fixos_pagamento, remanejar, insights, notificacoes, configuracoes, parcelas, fechamento, reconciliacao, dia, plano, plano_cartao, extrato, lixeira, orcamento, orcamento_categoria, meta_gasto
from routes.configuracoes import carregar_config_do_supabase
from ia_compras.router import router as compras_router
from ia_compras.router_precos import router as precos_router
from ia_compras.router_reposicao import router as reposicao_router
from ia_compras.router_ja_lancada import router as ja_lancada_router
from ia_compras.mongo_client import ensure_indexes
from ia_saude.router_saude import router as saude_router
from ia_saude.router_exercicio import router_exercicio
from ia_saude.router_jejum import router as jejum_router
from ia_saude.mongo_client_saude import ensure_saude_indexes
from ia_cuidar.router_cuidar import router as cuidar_router
from ia_cuidar.router_apagar import router as apagar_router
from ia_cuidar.router_casa import router as casa_router
from ia_cuidar.router_alimentos import router as alimentos_router
from ia_cuidar.router_familia import router as familia_router
from ia_cuidar.router_forca import router as forca_router
from ia_cuidar.router_jejum_registro import router as jejum_registro_router
from ia_cuidar.router_leitura import router as leitura_router
from ia_cuidar.router_sonhos import router as sonhos_router
from ia_cuidar.router_reuniao import router as reuniao_router
from ia_cuidar.router_extra import router as extra_router
from ia_cuidar.router_recados import router as recados_router
from ia_cuidar.router_mural import router as mural_router
from ia_cuidar.router_afazeres import router as afazeres_router
from ia_cuidar.colecoes import ensure_cuidar_indexes
from ia_financeiro.router_contas import router_contas
from ia_financeiro.router_boletos import router_boletos
from ia_financeiro.router_metas import router_metas
from ia_financeiro.mongo_client_financeiro import ensure_financeiro_indexes

app = FastAPI(title="Envelope App API v2")

@app.on_event("startup")
def startup_event():
    manter_acordado()
    # Carrega chaves dinâmicas (Gemini, Mongo) do Supabase antes de tudo
    carregar_config_do_supabase()
    try:
        ensure_indexes()
    except Exception:
        pass
    try:
        ensure_saude_indexes()
    except Exception:
        pass
    try:
        ensure_cuidar_indexes()
    except Exception:
        pass
    try:
        ensure_financeiro_indexes()
    except Exception:
        pass


app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(envelopes.router,  prefix="/envelopes",  tags=["envelopes"])
app.include_router(transacoes.router, prefix="/transacoes", tags=["transacoes"])
app.include_router(extrato.router, prefix="/transacoes", tags=["transacoes"])
app.include_router(lixeira.router, prefix="/transacoes", tags=["transacoes"])
app.include_router(dashboard.router,  prefix="/dashboard",  tags=["dashboard"])
app.include_router(abastecer.router,  prefix="/abastecer",  tags=["abastecer"])
app.include_router(fixos.router,      prefix="/fixos",      tags=["fixos"])
app.include_router(fixos_pagamento.router, prefix="/fixos", tags=["fixos"])
app.include_router(plano.router,      prefix="/plano",      tags=["plano"])
app.include_router(plano_cartao.router, prefix="/plano",    tags=["plano"])
app.include_router(parcelas.router,   prefix="/parcelas",   tags=["parcelas"])
app.include_router(fechamento.router, prefix="/fechamento", tags=["fechamento"])
app.include_router(orcamento.router, prefix="/orcamento", tags=["orcamento"])
app.include_router(orcamento_categoria.router, prefix="/orcamento", tags=["orcamento"])
app.include_router(dia.router,        prefix="/dia",        tags=["dia"])
app.include_router(reconciliacao.router, prefix="/reconciliacao", tags=["reconciliacao"])
app.include_router(remanejar.router,  prefix="/remanejar",  tags=["remanejar"])
app.include_router(insights.router,   prefix="/insights",    tags=["insights"])
app.include_router(notificacoes.router, prefix="/notificacoes", tags=["notificacoes"])
app.include_router(meta_gasto.router, prefix="/meta-gasto", tags=["orcamento"])
app.include_router(precos_router, prefix="/api/v1/compras", tags=["ia-compras"])
app.include_router(reposicao_router, prefix="/api/v1/compras", tags=["ia-compras"])
app.include_router(ja_lancada_router, prefix="/api/v1/compras", tags=["ia-compras"])
app.include_router(compras_router, prefix="/api/v1/compras", tags=["ia-compras"])
app.include_router(saude_router,     prefix="/api/v1/saude",   tags=["ia-saude"])
app.include_router(router_exercicio,  prefix="/api/v1/saude",       tags=["ia-exercicio"])
app.include_router(jejum_router,      prefix="/api/v1/saude",       tags=["jejum"])
app.include_router(jejum_registro_router, prefix="/api/v1/saude",      tags=["jejum"])
app.include_router(forca_router,      prefix="/api/v1/cuidar",      tags=["cuidar"])
app.include_router(apagar_router,    prefix="/api/v1/cuidar",      tags=["cuidar"])
app.include_router(casa_router,      prefix="/api/v1/cuidar",      tags=["cuidar"])
app.include_router(alimentos_router,      prefix="/api/v1/cuidar",      tags=["cuidar"])
app.include_router(sonhos_router, prefix="/api/v1/cuidar", tags=["cuidar"])
app.include_router(reuniao_router, prefix="/api/v1/cuidar", tags=["cuidar"])
app.include_router(recados_router, prefix="/api/v1/cuidar", tags=["cuidar"])
app.include_router(mural_router, prefix="/api/v1/cuidar", tags=["cuidar"])
app.include_router(afazeres_router, prefix="/api/v1/cuidar", tags=["cuidar"])
app.include_router(extra_router, prefix="/api/v1/cuidar", tags=["cuidar"])
app.include_router(familia_router,   prefix="/api/v1/cuidar",      tags=["cuidar"])
app.include_router(leitura_router,      prefix="/api/v1/cuidar",      tags=["cuidar"])
app.include_router(cuidar_router,     prefix="/api/v1/cuidar",      tags=["cuidar"])
app.include_router(router_contas,     prefix="/api/v1/financeiro",   tags=["ia-financeiro"])
app.include_router(router_boletos,    prefix="/api/v1/boletos",      tags=["boletos"])
app.include_router(router_metas,      prefix="/api/v1/financeiro",   tags=["ia-financeiro"])
app.include_router(configuracoes.router, prefix="/api/v1", tags=["configuracoes"])

@app.get("/")
def health():
    return {"status": "ok", "version": "2.0", "docs": "/docs"}


@app.get("/debug/sefaz")
def debug_sefaz(
    chave: str = "52260627289076000305652140001007211479511937",
    user: AuthUser = Depends(get_current_user),
):
    """Testa se o Render consegue acessar a SEFAZ-GO."""
    try:
        from ia_compras.scraper_http import criar_sessao, _DEFAULT_TIMEOUT
        sess = criar_sessao()
        base = "https://nfeweb.sefaz.go.gov.br"
        qr_url = f"{base}/nfeweb/sites/nfce/danfeNFCe?p={chave}|3|1"
        r1 = sess.get(qr_url, timeout=_DEFAULT_TIMEOUT)
        url_iframe = f"{base}/nfeweb/sites/nfce/render/danfeNFCe?chNFe={chave}"
        url_html = f"{base}/nfeweb/sites/nfce/render/html/danfeNFCe?chNFe={chave}"
        r2 = sess.get(url_iframe, timeout=_DEFAULT_TIMEOUT)
        r3 = sess.get(url_html, headers={"Referer": url_iframe, "X-Requested-With": "XMLHttpRequest"}, timeout=_DEFAULT_TIMEOUT)
        return {
            "step1_status": r1.status_code,
            "step2_status": r2.status_code,
            "step3_status": r3.status_code,
            "step3_preview": r3.text[:300],
        }
    except Exception as e:
        return {"error": str(e)}


@app.get("/debug/keys")
def debug_keys(user: AuthUser = Depends(get_current_user)):
    import os
    chaves = {}
    for sufixo in ("", "_1", "_2", "_3"):
        k = os.environ.get(f"GEMINI_API_KEY{sufixo}", "")
        chaves[f"GEMINI_API_KEY{sufixo}"] = f"{k[:8]}...{k[-4:]}" if len(k) > 12 else ("(vazio)" if not k else k)
    return {"chaves": chaves, "model": os.environ.get("GEMINI_MODEL", "(não set)")}
