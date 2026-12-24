# AI Framework (`aif`) — Releases Públicas

Este repositório é o canal oficial de distribuição pública e instalação da CLI **AI Framework** (`ai-framework` / atalho `aif`). O código-fonte, o histórico de desenvolvimento e a pipeline de compilação são mantidos em um repositório privado.

## Instalação rápida (macOS e Linux)

O instalador baixa a release estável mais recente, valida o checksum `SHA-256` contra `checksums.txt`, instala o binário `ai-framework` em `~/.ai-framework/bin` e cria o atalho simbólico `aif`:

```bash
curl -fsSL https://raw.githubusercontent.com/renatomagalhaes/aif-releases/main/install.sh | bash
```

O instalador usa `$SHELL` para configurar o PATH do usuário em qualquer pasta, sem `sudo`. No Zsh, atualiza `.zshrc` em `ZDOTDIR` ou na sua pasta pessoal. No Bash, atualiza `.bashrc` e o primeiro perfil de login disponível entre `.bash_profile`, `.bash_login` e `.profile`. Se nenhum existir, cria `.profile`.

**Abra um novo terminal** ou execute o `export` mostrado ao final para ativar a CLI na sessão atual. Se o VS Code já estava aberto e os agentes não encontrarem a CLI, reinicie o editor a partir do terminal configurado. Confira a instalação em qualquer diretório.

```bash
aif version
aif --help
```

Para manter os perfis intactos, substitua `| bash` por `| AIF_NO_MODIFY_PATH=1 bash`. Em CI ou com shell desconhecido, o instalador também deixa a configuração a seu cargo.

### Variáveis opcionais do instalador

Você pode fixar uma versão específica ou escolher outro diretório de destino:

```bash
curl -fsSL https://raw.githubusercontent.com/renatomagalhaes/aif-releases/main/install.sh | VERSION=v1.4.0 INSTALL_DIR="$HOME/.local/bin" bash
```

## Windows x64 (PowerShell 5.1 ou superior)

Em uma pasta de sua escolha, baixe e revise o instalador antes de executá-lo. Se a política de execução bloquear o script, siga a orientação da sua equipe ou use o pacote ZIP da release.

```powershell
Invoke-WebRequest -UseBasicParsing -Uri 'https://raw.githubusercontent.com/renatomagalhaes/aif-releases/main/install.ps1' -OutFile .\install.ps1
.\install.ps1
aif version
```

O instalador baixa a última versão estável, verifica o SHA-256 do ZIP e instala `ai-framework.exe` e o atalho `aif.cmd` em `%LOCALAPPDATA%\AI Framework\bin`. O PATH do usuário e o da sessão atual são atualizados sem privilégios de administrador. Reabra os demais terminais e o VS Code. Use `-Version v1.4.0` para fixar uma release, `-InstallDir` para escolher a pasta ou `-NoModifyPath` para gerenciar o PATH manualmente. Em CI o PATH permanece inalterado.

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

Execute o assistente guiado na pasta atual ou informe o caminho do projeto:

```bash
# Assistente guiado (cria pasta e inicializa Git após confirmação)
aif init
aif init ../meu-projeto

# Execução direta para scripts e CI
aif init --no-interactive --preset backend --mcp jira
aif init ../meu-projeto --no-interactive --git-init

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
