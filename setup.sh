#!/bin/bash
# Première installation des dotfiles sur une machine :
#   git clone https://github.com/manuBocquet/dotfiles.git ~/dotfiles && ~/dotfiles/setup.sh

set -e
cd "$(dirname "${BASH_SOURCE[0]}")"

# Les hooks du dépôt (hooks/post-merge) sont utilisés directement, sans toucher
# à .git/hooks (git >= 2.9). Un ancien lien .git/hooks -> ../hooks reste valable.
git config core.hooksPath hooks

# Même logique que lors d'un pull : liens + sauvegarde des fichiers existants
./hooks/post-merge

echo
echo "Installation terminée. Pour charger la configuration dans ce terminal :"
echo "    exec bash -l"
