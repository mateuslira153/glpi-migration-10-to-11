#!/bin/bash

#------------------------------------------------------------
# SCRIPT DE ATUALIZAÇÃO DO GLPI 11 (FHS + DOWNSTREAM.PHP)
# PARA AMBIENTES INSTALADOS EM:
#   /usr/share/glpi
#   /etc/glpi
#   /var/lib/glpi/files
# SALVAR SCRIPT COMO atualizar_glpi_11.sh E EXECUTAR COM PERMISSÃO DE ROOT
# /root/atualizar_glpi.sh
#------------------------------------------------------------

GLPI_DIR="/usr/share/glpi"
TARGET_VERSION="11.0.8"
BACKUP_DIR="/root/glpi_backup_$(date +%F)"
TMP_DIR="/tmp/glpi_new"
FILE=""

echo "#--------------------------------------------------------#"
echo " BACKUP DO GLPI (SEM BANCO)"
echo "#--------------------------------------------------------#"

mkdir -p "$BACKUP_DIR"

echo "- Backup do código GLPI..."
cp -r $GLPI_DIR "$BACKUP_DIR/glpi_code/"

echo "- Backup dos arquivos (var/lib/glpi/files)..."
cp -r /var/lib/glpi/files "$BACKUP_DIR/files/"

echo "- Backup do marketplace..."
cp -r /usr/share/glpi/marketplace "$BACKUP_DIR/marketplace/"

echo "- Backup do downstream.php..."
cp -f /usr/share/glpi/inc/downstream.php "$BACKUP_DIR/" 2>/dev/null

echo "- Backup da chave glpicrypt.key..."
cp -f /etc/glpi/glpicrypt.key "$BACKUP_DIR/" 2>/dev/null

echo "Backup armazenado em: $BACKUP_DIR"
echo

echo "#--------------------------------------------------------#"
echo " BAIXANDO GLPI VERSÃO $TARGET_VERSION"
echo "#--------------------------------------------------------#"

url=$(wget -qO- https://github.com/glpi-project/glpi/releases/tag/$TARGET_VERSION \
  | grep -o "https://github.com/glpi-project/glpi/releases/download/$TARGET_VERSION/[^\"']*" \
  | grep -E '\.(tgz|tar\.gz)$' \
  | head -1)

if [ -z "$url" ]; then
    echo "ERRO: versão não encontrada no GitHub"
    exit 1
fi

file=$(basename "$url")

echo "URL encontrada:"
echo "$url"
echo

wget -O "$file" "$url"

if [ $? -ne 0 ]; then
    echo "ERRO no download do GLPI"
    exit 1
fi

echo
echo "#--------------------------------------------------------#"
echo " EXTRAINDO NOVA VERSÃO PARA $TMP_DIR"
echo "#--------------------------------------------------------#"

rm -rf "$TMP_DIR"
mkdir "$TMP_DIR"

tar xvf "$file" -C "$TMP_DIR" --strip-components=1

# GARANTIA CRÍTICA: vendor deve existir
if [ ! -d "$TMP_DIR/vendor" ]; then
    echo "ERRO: vendor ausente no pacote GLPI. Download corrompido?"
    exit 1
fi

echo
echo "#--------------------------------------------------------#"
echo " ATUALIZANDO GLPI (PRESERVANDO CONFIG E FILES)"
echo "#--------------------------------------------------------#"

rsync -av --delete-after \
      --exclude="files" \
      --exclude="config" \
      --exclude="marketplace" \
      --exclude="inc/downstream.php" \
      /tmp/glpi_new/ /usr/share/glpi/

echo
echo "#--------------------------------------------------------#"
echo " RESTAURANDO ARQUIVOS FHS IMPORTANTES"
echo "#--------------------------------------------------------#"

if [ -f "$BACKUP_DIR/downstream.php" ]; then
    cp "$BACKUP_DIR/downstream.php" /usr/share/glpi/inc/downstream.php
    echo "- downstream.php restaurado"
fi

if [ -d "$BACKUP_DIR/marketplace" ]; then
    rm -rf /usr/share/glpi/marketplace
    cp -r "$BACKUP_DIR/marketplace" /usr/share/glpi/
    echo "- marketplace restaurado"
fi

echo
echo "#--------------------------------------------------------#"
echo " GARANTINDO VENDOR (CORREÇÃO DO ERRO QUE VOCÊ TEVE)"
echo "#--------------------------------------------------------#"

cp -a /tmp/glpi_new/vendor /usr/share/glpi/

echo
echo "- vendor restaurado com sucesso"

if [ -f "$BACKUP_DIR/glpicrypt.key" ]; then
    cp "$BACKUP_DIR/glpicrypt.key" /etc/glpi/
    echo "- glpicrypt.key restaurado para /etc/glpi/"
fi

echo
echo "#--------------------------------------------------------#"
echo " AJUSTANDO PERMISSÕES"
echo "#--------------------------------------------------------#"

chown -R www-data:www-data /usr/share/glpi
chown -R www-data:www-data /etc/glpi
chown -R www-data:www-data /var/lib/glpi/files

echo
echo "#--------------------------------------------------------#"
echo " LIMPANDO CACHE"
echo "#--------------------------------------------------------#"

rm -rf /var/lib/glpi/files/_cache/*
rm -rf /var/lib/glpi/files/_tmp/*

echo
echo "#--------------------------------------------------------#"
echo " LIMPEZA"
echo "#--------------------------------------------------------#"

rm -rf /tmp/glpi_new
rm -f "$file"

echo
echo "#--------------------------------------------------------#"
echo " ATUALIZAÇÃO DOS ARQUIVOS CONCLUÍDA!"
echo "#--------------------------------------------------------#"

echo "Agora execute:"
echo "php /usr/share/glpi/bin/console db:update --allow-superuser"

echo
echo "#--------------------------------------------------------#"
echo " FIM"
echo "#--------------------------------------------------------#"