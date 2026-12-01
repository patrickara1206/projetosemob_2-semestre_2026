
import threading
from concurrent.futures import ThreadPoolExecutor
from io import BytesIO
from pathlib import Path
from uuid import uuid4
from zipfile import ZipFile, BadZipFile

from app.services.importacao_service import (
    identificar_contexto_zip,
    identificar_tipo_relatorio,
    importar_relatorio,
)

_EXECUTOR = ThreadPoolExecutor(max_workers=2)
_LOCK = threading.Lock()
_JOBS = {}

MAX_ZIP = 100 * 1024 * 1024
MAX_FILES = 2000
MAX_UNCOMPRESSED = 500 * 1024 * 1024


def consultar_importacao(job_id):
    with _LOCK:
        job = _JOBS.get(job_id)
        return dict(job) if job is not None else None


def iniciar_importacao_zip(nome_arquivo, conteudo):
    if not nome_arquivo.lower().endswith(".zip"):
        raise ValueError("O arquivo deve ser ZIP.")

    if len(conteudo) > MAX_ZIP:
        raise ValueError("ZIP acima de 100 MB.")

    try:
        with ZipFile(BytesIO(conteudo)) as arquivo:
            htmls = [
                item for item in arquivo.infolist()
                if not item.is_dir()
                and item.filename.lower().endswith(
                    (".html", ".htm")
                )
            ]

            if not htmls:
                raise ValueError(
                    "O ZIP não contém arquivos HTML."
                )

            if len(htmls) > MAX_FILES:
                raise ValueError(
                    "ZIP contém mais de 2000 arquivos HTML."
                )

            if sum(i.file_size for i in htmls) > MAX_UNCOMPRESSED:
                raise ValueError(
                    "Conteúdo descompactado acima de 500 MB."
                )

    except BadZipFile as erro:
        raise ValueError("ZIP inválido.") from erro

    job_id = str(uuid4())

    with _LOCK:
        _JOBS[job_id] = {
            "job_id": job_id,
            "status": "processando",
            "arquivos_encontrados": len(htmls),
            "arquivos_processados": 0,
            "arquivos_importados": 0,
            "arquivos_com_erro": 0,
            "arquivos_ignorados": 0,
            "total_registros": 0,
            "resultados": [],
            "erro": None,
        }

    _EXECUTOR.submit(_executar, job_id, conteudo)

    return consultar_importacao(job_id)


def _executar(job_id, conteudo):
    try:
        with ZipFile(BytesIO(conteudo)) as arquivo:
            htmls = [
                item for item in arquivo.infolist()
                if not item.is_dir()
                and item.filename.lower().endswith(
                    (".html", ".htm")
                )
            ]

            for item in htmls:
                nome = Path(item.filename).name
                tipo = identificar_tipo_relatorio(nome)
                mes, periodo = identificar_contexto_zip(
                    item.filename
                )

                resultado = {
                    "arquivo": nome,
                    "caminho": item.filename,
                }

                contadores = {}

                if tipo is None:
                    resultado.update(
                        status="ignorado",
                        motivo="Tipo não reconhecido.",
                    )
                    contadores["arquivos_ignorados"] = 1

                elif mes is None or periodo is None:
                    resultado.update(
                        status="erro",
                        mensagem="Mês ou período não identificado.",
                    )
                    contadores["arquivos_com_erro"] = 1

                else:
                    try:
                        dados = importar_relatorio(
                            tipo_relatorio=tipo,
                            conteudo=arquivo.read(item),
                            nome_arquivo=nome,
                            mes=mes,
                            tipo_periodo=periodo,
                        )

                        quantidade = int(
                            dados.get("registros", 0)
                        )

                        resultado.update(
                            status="sucesso",
                            registros=quantidade,
                        )

                        contadores["arquivos_importados"] = 1
                        contadores["total_registros"] = quantidade

                    except Exception as erro:
                        resultado.update(
                            status="erro",
                            mensagem=str(erro),
                        )
                        contadores["arquivos_com_erro"] = 1

                with _LOCK:
                    job = _JOBS[job_id]

                    job["resultados"].append(resultado)
                    job["arquivos_processados"] += 1

                    for campo, quantidade in contadores.items():
                        job[campo] += quantidade

        with _LOCK:
            job = _JOBS[job_id]

            problemas = (
                job["arquivos_com_erro"]
                + job["arquivos_ignorados"]
            )

            job["status"] = (
                "concluido_com_problemas"
                if problemas
                else "concluido"
            )

    except Exception as erro:
        with _LOCK:
            _JOBS[job_id]["status"] = "erro"
            _JOBS[job_id]["erro"] = str(erro)
    