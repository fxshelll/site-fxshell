#!/bin/bash
set -e

# ─────────────────────────────────────────────
#  setup.sh — Configura o ambiente do site Hugo
#  Repo: github.com/fxshelll/site-fxshell
#
#  Uso rápido (em outro computador):
#  curl -fsSL https://raw.githubusercontent.com/fxshelll/site-fxshell/master/setup.sh -o setup.sh
#  bash setup.sh
# ─────────────────────────────────────────────

REPO_URL="https://github.com/fxshelll/site-fxshell.git"
REPO_DIR="site-fxshell"
HUGO_VERSION="0.152.2"   # mesma versão que gera o site publicado

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

ok()   { echo -e "${GREEN}[OK]${NC} $1"; }
info() { echo -e "${BLUE}[--]${NC} $1"; }
warn() { echo -e "${YELLOW}[!!]${NC} $1"; }
fail() { echo -e "${RED}[ERRO]${NC} $1"; exit 1; }

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "   Setup — FXShell Site Hugo"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# ── 1. Sistema operacional ──────────────────────
info "Detectando sistema operacional..."
if [[ "$OSTYPE" == "linux-gnu"* ]]; then
    if command -v apt-get &>/dev/null; then
        PKG_MANAGER="apt"
        ok "Linux (Debian/Ubuntu) detectado"
    elif command -v dnf &>/dev/null; then
        PKG_MANAGER="dnf"
        ok "Linux (Fedora/RHEL) detectado"
    elif command -v pacman &>/dev/null; then
        PKG_MANAGER="pacman"
        ok "Linux (Arch) detectado"
    else
        warn "Gerenciador de pacotes não reconhecido — instale Hugo e Git manualmente se necessário"
        PKG_MANAGER="unknown"
    fi
elif [[ "$OSTYPE" == "darwin"* ]]; then
    PKG_MANAGER="brew"
    ok "macOS detectado"
    if ! command -v brew &>/dev/null; then
        fail "Homebrew não encontrado. Instale em: https://brew.sh"
    fi
else
    fail "Sistema operacional não suportado: $OSTYPE"
fi

# ── 2. Git ──────────────────────────────────────
info "Verificando Git..."
if command -v git &>/dev/null; then
    GIT_VERSION=$(git --version | awk '{print $3}')
    ok "Git $GIT_VERSION já instalado"
else
    warn "Git não encontrado. Instalando..."
    case "$PKG_MANAGER" in
        apt)    sudo apt-get update -qq && sudo apt-get install -y git ;;
        dnf)    sudo dnf install -y git ;;
        pacman) sudo pacman -Sy --noconfirm git ;;
        brew)   brew install git ;;
        *)      fail "Instale o Git manualmente: https://git-scm.com" ;;
    esac
    ok "Git instalado com sucesso"
fi

# ── 3. curl (para baixar o Hugo) ──────────
info "Verificando curl..."
if command -v curl &>/dev/null; then
    ok "curl já instalado"
else
    case "$PKG_MANAGER" in
        apt)    sudo apt-get install -y curl ;;
        dnf)    sudo dnf install -y curl ;;
        pacman) sudo pacman -Sy --noconfirm curl ;;
        brew)   brew install curl ;;
    esac
    ok "curl instalado"
fi

# ── 4. Hugo Extended ────────────────────────────
info "Verificando Hugo..."

HUGO_BIN_DIR="$HOME/.local/bin"
export PATH="$HUGO_BIN_DIR:$PATH"

hugo_ok() {
    command -v hugo &>/dev/null && hugo version | grep -q "v${HUGO_VERSION}[^0-9].*extended"
}

if hugo_ok; then
    ok "Hugo Extended $HUGO_VERSION já instalado"
else
    info "Instalando Hugo Extended $HUGO_VERSION em $HUGO_BIN_DIR..."
    case "$(uname -s)-$(uname -m)" in
        Darwin-*)                    HUGO_ALVO="darwin-universal" ;;
        Linux-x86_64)                HUGO_ALVO="linux-amd64" ;;
        Linux-aarch64|Linux-arm64)   HUGO_ALVO="linux-arm64" ;;
        *) fail "Instale o Hugo Extended $HUGO_VERSION manualmente: https://gohugo.io/installation/" ;;
    esac
    HUGO_TAR="hugo_extended_${HUGO_VERSION}_${HUGO_ALVO}.tar.gz"
    HUGO_URL="https://github.com/gohugoio/hugo/releases/download/v${HUGO_VERSION}"
    HUGO_TMP=$(mktemp -d)
    curl -fsSL "$HUGO_URL/$HUGO_TAR" -o "$HUGO_TMP/$HUGO_TAR"
    curl -fsSL "$HUGO_URL/hugo_${HUGO_VERSION}_checksums.txt" -o "$HUGO_TMP/checksums.txt"

    if command -v sha256sum &>/dev/null; then SHA="sha256sum"; else SHA="shasum -a 256"; fi
    (cd "$HUGO_TMP" && grep " $HUGO_TAR\$" checksums.txt | $SHA -c - >/dev/null) \
        || fail "O checksum do Hugo não confere. Nada foi instalado."

    tar -xzf "$HUGO_TMP/$HUGO_TAR" -C "$HUGO_TMP" hugo
    mkdir -p "$HUGO_BIN_DIR"
    mv "$HUGO_TMP/hugo" "$HUGO_BIN_DIR/hugo"
    rm -rf "$HUGO_TMP"
    hash -r
    hugo_ok || fail "O Hugo instalado não respondeu na versão $HUGO_VERSION"
    ok "Hugo Extended $HUGO_VERSION instalado"
    warn "Se o comando hugo não for encontrado em um terminal novo, adicione $HUGO_BIN_DIR ao PATH"
fi

# ── 5. Configuração do Git ───────────────────────
echo ""
info "Verificando configuração do Git..."

GIT_NAME=$(git config --global user.name 2>/dev/null || true)
GIT_EMAIL=$(git config --global user.email 2>/dev/null || true)

if [ -z "$GIT_NAME" ]; then
    echo -e "${YELLOW}[!!]${NC} git user.name não configurado"
    read -rp "    Digite seu nome para o Git: " INPUT_NAME
    git config --global user.name "$INPUT_NAME"
    ok "git user.name configurado: $INPUT_NAME"
else
    ok "git user.name: $GIT_NAME"
fi

if [ -z "$GIT_EMAIL" ]; then
    echo -e "${YELLOW}[!!]${NC} git user.email não configurado"
    read -rp "    Digite seu e-mail para o Git: " INPUT_EMAIL
    git config --global user.email "$INPUT_EMAIL"
    ok "git user.email configurado: $INPUT_EMAIL"
else
    ok "git user.email: $GIT_EMAIL"
fi

# ── 6. Autenticação GitHub ───────────────────────
echo ""
info "Verificando autenticação no GitHub..."

GITHUB_AUTH=false

# Testar SSH
if ssh -T git@github.com 2>&1 | grep -q "successfully authenticated"; then
    ok "SSH com GitHub autenticado"
    GITHUB_AUTH=true
fi

# Testar token via credential helper
if [ "$GITHUB_AUTH" = "false" ]; then
    if git ls-remote "$REPO_URL" &>/dev/null; then
        ok "HTTPS com GitHub funcionando"
        GITHUB_AUTH=true
    else
        warn "Sem autenticação com GitHub configurada"
        echo ""
        echo "  Opções para autenticar:"
        echo "  1) SSH Key: adicione sua chave pública em https://github.com/settings/keys"
        echo "  2) Token:   crie em https://github.com/settings/tokens e use como senha no HTTPS"
        echo "  3) GitHub CLI: instale 'gh' e rode 'gh auth login'"
        echo ""
        read -rp "  Pressione Enter para continuar mesmo assim (pode falhar no push)... "
    fi
fi

# ── 7. Clone do repositório ──────────────────────
echo ""
info "Clonando repositório..."

if [ -d "$REPO_DIR" ]; then
    warn "Diretório '$REPO_DIR' já existe"
    read -rp "    Deseja remover e clonar novamente? [s/N] " RESP
    if [[ "$RESP" =~ ^[sS]$ ]]; then
        rm -rf "$REPO_DIR"
        info "Diretório removido"
    else
        info "Usando diretório existente"
        cd "$REPO_DIR"
        SKIP_CLONE=true
    fi
fi

if [ "${SKIP_CLONE:-false}" = "false" ]; then
    git clone "$REPO_URL" "$REPO_DIR"
    cd "$REPO_DIR"
    ok "Repositório clonado em ./$REPO_DIR"
fi

# ── 8. Submodule (public → fxshelll.github.io) ──
echo ""
info "Inicializando submodule public/..."
git submodule update --init --recursive
ok "Submodule inicializado"

info "Verificando branch do submodule..."
cd public
CURRENT_BRANCH=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "HEAD detached")
if [ "$CURRENT_BRANCH" != "master" ]; then
    git checkout master 2>/dev/null || git checkout -b master
fi
ok "Submodule public/ na branch master"
cd ..

# Garantir que o submodule rastreia a branch correta
git config submodule.public.update rebase
ok "Submodule configurado para rebase automático"

# ── 9. Permissão do deploy.sh ────────────────────
echo ""
info "Configurando permissões..."
chmod +x deploy.sh
ok "deploy.sh marcado como executável"

# ── 10. Teste do Hugo ────────────────────────────
echo ""
info "Testando build do Hugo..."
BUILD_TMP=$(mktemp -d)   # fora do public/, para não sujar o site publicado
if hugo --quiet --destination "$BUILD_TMP"; then
    ok "Build do Hugo funcionou corretamente"
else
    warn "Build do Hugo retornou erro — verifique o tema e as configurações"
fi
rm -rf "$BUILD_TMP"

# ── Resumo final ─────────────────────────────────
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo -e "${GREEN}   Setup concluído!${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "  Diretório: $(pwd)"
echo "  Hugo:      $(hugo version | head -1)"
echo "  Git:       $(git --version)"
echo ""
echo "  Para publicar:"
echo "    ./deploy.sh"
echo ""
echo "  Para desenvolvimento local:"
echo "    hugo server -D"
echo ""
