#!/bin/bash
# Para no primeiro erro: commit ou push barrado não pode terminar como sucesso
set -e
trap 'echo "❌ Deploy interrompido. Veja o erro acima: o site pode não ter sido atualizado."' ERR
set -E

cd "$(dirname "$0")"

if [ ! -e public/.git ]; then
  echo "❌ A pasta public/ está vazia. Rode: git submodule update --init public && git -C public checkout master"
  exit 1
fi

if [ "$(git -C public branch --show-current)" != "master" ]; then
  echo "❌ public/ não está na branch master. Rode: git -C public checkout master"
  exit 1
fi

publicar() {
  git add .
  if git diff --cached --quiet; then
    echo "⚠️ Nada para commitar"
  else
    git commit -m "$1"
  fi
  git push origin master
}

echo "🚀 Gerando site com Hugo..."
hugo

cd public
publicar "🚀 Deploy gerado - $(date '+%d/%m/%Y %H:%M:%S')"

cd ..
publicar "📚 Atualizações no conteúdo Hugo - $(date '+%d/%m/%Y %H:%M:%S')"

echo "✅ Deploy concluído com sucesso!"
