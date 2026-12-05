#!/bin/bash
# 02-setup-advpp.sh — Instala AdvPP + GesCon na LXC 105 (gescon).
#
# Executar DENTRO da LXC 105.
# Assume Debian 12 fresh install.
#
# Uso:
#   pct enter 105
#   bash -s < 02-setup-advpp.sh

set -euo pipefail

echo "=== Setup GesCon LXC 105 ==="
echo "Data: $(date)"
echo ""

# --- 1. Dependências do sistema ---
echo "[1/7] Instalando dependências do sistema..."
apt-get update -qq
apt-get install -y -qq \
    git \
    sqlite3 \
    curl \
    ca-certificates \
    gnupg \
    lsb-release \
    apt-transport-https \
    unzip

# --- 2. Clonar GesCon ---
echo "[2/7] Clonando GesCon..."
mkdir -p /opt/gescon
cd /opt/gescon

# Clonar repo (read-only, sem deploy key por enquanto)
if [ -d ".git" ]; then
    echo "Repo já existe. Atualizando..."
    git pull --ff-only
else
    git clone https://github.com/peder1981/GesCon.git .
fi

# --- 3. Instalar AdvPP ---
# Versão fixada pelo próprio GesCon (ADVPP_VERSION), a mesma da CI e do
# release. Pacote advpp-cli: binário estático, sem a GUI -- o pacote completo
# exige GLIBC 2.38 e a LXC é Debian 12 (GLIBC 2.36).
ADVPP_VERSION="$(tr -d ' \n\r' < /opt/gescon/ADVPP_VERSION)"
echo "[3/7] Instalando X-Polio v${ADVPP_VERSION} (x-polio-cli)..."
ARCH=$(uname -m)

case "$ARCH" in
    x86_64)  ADVPP_ARCH="linux-amd64" ;;
    aarch64) ADVPP_ARCH="linux-arm64" ;;
    *)       echo "ERRO: Arquitetura $ARCH não suportada"; exit 1 ;;
esac

ARQ="x-polio-cli-${ADVPP_VERSION}-${ADVPP_ARCH}.tar.gz"
echo "Baixando: $ARQ (release v${ADVPP_VERSION}, repo peder1981/X-Polio)"
TMP_ADVPP="$(mktemp -d)"
# O repositório X-Polio é privado: baixa via gh autenticado ou GH_TOKEN.
if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
    gh release download "v${ADVPP_VERSION}" -R peder1981/X-Polio \
        -p "$ARQ" -O "$TMP_ADVPP/x-polio-cli.tar.gz" --clobber
else
    : "${GH_TOKEN:?defina GH_TOKEN ou autentique o gh (repositório privado)}"
    curl -fsSL -H "Authorization: Bearer $GH_TOKEN" \
        "https://github.com/peder1981/X-Polio/releases/download/v${ADVPP_VERSION}/$ARQ" \
        -o "$TMP_ADVPP/x-polio-cli.tar.gz"
fi
tar xzf "$TMP_ADVPP/x-polio-cli.tar.gz" -C "$TMP_ADVPP"
mkdir -p /opt/advpp
install -m 755 "$TMP_ADVPP/advplc" /opt/advpp/advplc
rm -rf "$TMP_ADVPP"
ln -sf /opt/advpp/advplc /usr/local/bin/advplc

echo "AdvPP instalado:"
/opt/advpp/advplc --version
if ! /opt/advpp/advplc --version | grep -q "v${ADVPP_VERSION}"; then
    echo "ERRO: advplc instalado não é a versão ${ADVPP_VERSION}"; exit 1
fi

# --- 4. Configurar diretório AdvPP ---
echo "[4/7] Configurando diretório AdvPP..."
mkdir -p /root/.advpp

# --- 5. Bootstrap do banco ---
echo "[5/7] Aplicando schema no SQLite..."
chmod +x scripts/bootstrap-db.sh
./scripts/bootstrap-db.sh

# Verificar tabelas
echo "Tabelas criadas:"
sqlite3 "$HOME/.advpp/ADVPP.db" ".tables" 2>/dev/null || echo "(banco será criado no primeiro run)"

# --- 6. Testar execução ---
echo "[6/7] Testando advplc serve..."
echo "Iniciando GesCon em modo web (porta 8080)..."
echo "O GesCon ficará acessível em http://localhost:8080"
echo ""
echo "Para testar manualmente:"
echo "  cd /opt/gescon && advplc serve gescon.prw"
echo ""
echo "Pressione Ctrl+C para parar o teste (5 segundos)..."
timeout 5 advplc serve gescon.prw --port 8080 2>/dev/null || true
echo ""

# --- 7. Criar systemd service ---
echo "[7/7] Criando systemd service..."
# Segredos fora da unidade (Environment= na unidade qualquer usuário lê com
# `systemctl show`): /etc/gescon/gescon.env, 0600, só root. Na primeira
# instalação gera a senha inicial do administrador (login admin, troca
# obrigatória no primeiro acesso). O prefixo garante a política de senha.
mkdir -p /etc/gescon
chmod 700 /etc/gescon
if [ ! -f /etc/gescon/gescon.env ]; then
    umask 077
    SENHA_INICIAL="Gc#7$(head -c 18 /dev/urandom | base64 | tr -d '/+=\n')"
    cat > /etc/gescon/gescon.env << ENVEOF
# Senha inicial do administrador (usada só com a tabela de usuários vazia).
GESCON_ADMIN_SENHA=${SENHA_INICIAL}
# Mala direta (descomente e preencha):
# GESCON_SMTP_HOST=smtp.exemplo.com
# GESCON_SMTP_PORT=587
# GESCON_SMTP_USER=usuario
# GESCON_SMTP_PASS=senha
# GESCON_SMTP_FROM=gescon@seucondominio.com
ENVEOF
    chmod 600 /etc/gescon/gescon.env
    echo "Senha inicial do administrador gravada em /etc/gescon/gescon.env (login: admin)."
fi

cat > /etc/systemd/system/gescon.service << 'EOF'
[Unit]
Description=GesCon - Sistema de Gestão Condominial
After=network.target

[Service]
Type=simple
WorkingDirectory=/opt/gescon
ExecStart=/usr/local/bin/advplc serve gescon.prw --port 8080
Restart=always
RestartSec=5
StandardOutput=journal
StandardError=journal
SyslogIdentifier=gescon

# Segurança
NoNewPrivileges=true
ProtectSystem=strict
ProtectHome=false
ReadWritePaths=/opt/gescon /root/.advpp

Environment=ADVPP_DB=/root/.advpp/ADVPP.db
# Mensagens internas (ConOut) vão só para o journal, nunca para o navegador.
Environment=ADVPP_WEBUI_HIDE_LOG=1
# Senha inicial do administrador e SMTP: arquivo 0600 (ver acima).
EnvironmentFile=-/etc/gescon/gescon.env

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable gescon.service

echo ""
echo "=== Setup GesCon concluído ==="
echo ""
echo "Para iniciar:"
echo "  systemctl start gescon"
echo ""
echo "Para verificar status:"
echo "  systemctl status gescon"
echo "  curl -s http://localhost:8080 | head -20"
echo ""
echo "Logs:"
echo "  journalctl -u gescon -f"
echo ""
echo "Próximo passo: executar 03-setup-cloudflared.sh"
