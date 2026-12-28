import time

import acordado


def test_fora_do_render_nao_faz_nada(monkeypatch):
    monkeypatch.delenv("RENDER_EXTERNAL_URL", raising=False)
    assert acordado.manter_acordado() is None


def test_visita_de_novo_mesmo_depois_de_falhar(monkeypatch):
    visitas = []

    def cai(url, timeout):
        visitas.append(url)
        raise OSError("sem internet")

    monkeypatch.setenv("RENDER_EXTERNAL_URL", "https://exemplo.test/")
    monkeypatch.setattr(acordado.httpx, "get", cai)
    parar = acordado.manter_acordado(intervalo=0.01)
    fim = time.time() + 5
    while len(visitas) < 3 and time.time() < fim:
        time.sleep(0.01)
    parar.set()
    assert len(visitas) >= 3 and set(visitas) == {"https://exemplo.test/"}


def test_intervalo_menor_que_o_sono_do_render():
    assert acordado.INTERVALO < 15 * 60
