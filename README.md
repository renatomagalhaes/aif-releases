# AI Framework (`aif`) — Releases Públicas

Este repositório é o canal oficial de distribuição pública e instalação da CLI **AI Framework** (`ai-framework` / atalho `aif`). O código-fonte, o histórico de desenvolvimento e a pipeline de compilação são mantidos em um repositório privado.

## Instalação rápida (macOS e Linux)

O instalador baixa a release estável mais recente, valida o checksum `SHA-256` contra `checksums.txt`, instala o binário `ai-framework` em `~/.ai-framework/bin` e cria o atalho simbólico `aif`:

```bash
curl -fsSL https://raw.githubusercontent.com/renatomagalhaes/aif-releases/main/install.sh | bash
```

Adicione `~/.ai-framework/bin` ao `PATH` e confirme a instalação:

```bash
export PATH="$HOME/.ai-framework/bin:$PATH"
aif version
aif --help
```

### Variáveis opcionais do instalador

Você pode fixar uma versão específica ou escolher outro diretório de destino:

```bash
curl -fsSL https://raw.githubusercontent.com/renatomagalhaes/aif-releases/main/install.sh | VERSION=v1.4.0 INSTALL_DIR="$HOME/.local/bin" bash
```

## Download manual e verificação SHA-256

Em **Releases**, baixe o pacote da sua plataforma e o arquivo `checksums.txt`:

| Plataforma | Arquivo |
| :--- | :--- |
| macOS (Apple Silicon) | `ai-framework_<versão>_darwin_arm64.tar.gz` |
| macOS (Intel) | `ai-framework_<versão>_darwin_amd64.tar.gz` |
| Linux (`x86_64`) | `ai-framework_<versão>_linux_amd64.tar.gz` |
| Linux (`arm64`) | `ai-framework_<versão>_linux_arm64.tar.gz` |
| Windows (`x86_64`) | `ai-framework_<versão>_windows_amd64.zip` |

Verifique a integridade antes de extrair e instalar:

```bash
# Linux
grep -F "  ai-framework_<versão>_linux_amd64.tar.gz" checksums.txt | sha256sum --check --strict -

# macOS
grep -F "  ai-framework_<versão>_darwin_arm64.tar.gz" checksums.txt | shasum -a 256 -c -
```

No Windows (PowerShell), compare o hash gerado por `Get-FileHash .\ai-framework_<versão>_windows_amd64.zip -Algorithm SHA256` com a entrada correspondente em `checksums.txt`.

## Primeiros passos

Dentro de um repositório Git:

```bash
# Inicializar o framework em um projeto
aif init --preset backend --mcp jira

# Preparar um checkout existente após git clone
aif bootstrap

# Diagnosticar ambiente e validar integridade
aif doctor
aif verify
```

## Atualização da CLI

Consulte e aplique novas versões diretamente deste canal público:

```bash
# Verificar se existe versão mais recente
aif update --check

# Visualizar origem, plataforma e destino sem alterar arquivos
aif update --dry-run

# Atualizar o executável
aif update
```

Após atualizar o executável, revise e sincronize os artefatos em cada repositório consumidor:

```bash
aif sync --dry-run
aif sync
```
