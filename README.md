<div align="center">

# 🚌 SancaBus

### Dashboard de operação do transporte público de São Caetano do Sul

![Flutter](https://img.shields.io/badge/Flutter-Web-02569B?logo=flutter&logoColor=white)
![Python](https://img.shields.io/badge/Python-3-3776AB?logo=python&logoColor=white)
![FastAPI](https://img.shields.io/badge/FastAPI-API-009688?logo=fastapi&logoColor=white)
![Supabase](https://img.shields.io/badge/Supabase-PostgreSQL-3FCF8E?logo=supabase&logoColor=white)

</div>

---

## Sobre o projeto

O **SancaBus** foi desenvolvido no 2º semestre de 2026 para a Secretaria de Mobilidade Urbana de São Caetano do Sul.

Os dados da operação dos ônibus chegam em vários relatórios HTML separados. O sistema importa esses relatórios, salva tudo no banco e mostra os dados em gráficos e indicadores.

O front-end foi feito em **Flutter** e roda no navegador. O back-end é uma API em **Python com FastAPI**, e os dados ficam no **Supabase**.

---

## Funcionalidades

- **Login** com e-mail e senha;
- **Visão geral** com os principais indicadores;
- **Operação**: viagens, quilometragem, ocorrências e faixas horárias;
- **Passageiros**: demanda por horário e por categoria tarifária;
- **Financeiro**: receita, subsídio, repasses e custos;
- **Machine Learning**: detecção de anomalias nos dados;
- **Importação** de relatórios HTML, um por vez ou em `.zip`;
- **Configurações**: exportação de dados e acessibilidade.

Todas as telas podem ser filtradas pelo histórico **total**, por **mês** ou por **quinzena**.

---

## Instalação

### 1. Instale os programas

- [Git](https://git-scm.com/download/win)
- [Python 3](https://www.python.org/downloads/): na instalação, marque **"Add Python to PATH"**
- [Flutter](https://docs.flutter.dev/get-started/install/windows/web)
- Google Chrome

Para conferir, rode no PowerShell:

```powershell
git --version
python --version
flutter --version
```

### 2. Clone o repositório

```powershell
git clone https://github.com/patrickara1206/projetosemob_2-semestre_2026.git
cd projetosemob_2-semestre_2026
```

### 3. Configure o `.env`

```powershell
Copy-Item backend\.env.example backend\.env
```

Abra o `backend\.env` e coloque os dados do Supabase. Eles ficam em **Project Settings → API**:

```env
SUPABASE_URL=https://SEU-PROJETO.supabase.co
SUPABASE_KEY=SUA_CHAVE
```

> ⚠️ Nunca suba o `.env` para o GitHub.

---

## Execução

Na pasta do projeto, rode:

```powershell
.\INICIAR-SEMOB.cmd
```

O script cria o ambiente Python, instala as dependências, liga a API e abre o sistema no Chrome. Na primeira vez, isso demora alguns minutos.

> Deixe o terminal aberto enquanto usa o sistema. Para encerrar, aperte `Ctrl + C`.

### Execução manual

Se preferir rodar sem o script, use dois terminais.

**API:**

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r backend\requirements.txt
cd backend
..\.venv\Scripts\python.exe -m uvicorn app.main:app --host 127.0.0.1 --port 8000
```

**Interface:**

```powershell
flutter pub get
flutter run -d chrome --web-port=8080 --dart-define=API_URL=http://127.0.0.1:8000
```

---

## Equipe

- Ayanna Christine Silva de Sousa
- Felipe Salero Idalgo
- Jordana Barbosa Balestrin
- Julia Bolzan Gnan
- Julio Murata
- Patrick Araujo dos Santos

---

<div align="center">

**SancaBus** · Projeto do 2º semestre de 2026

</div>
