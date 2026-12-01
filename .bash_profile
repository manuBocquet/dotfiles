#------------------------------------------------------------------------
# Shell de connexion : locale puis configuration interactive (.bashrc)

LC_ALL=en_US.UTF-8; export LC_ALL
LANG=en_US.UTF-8; export LANG

if [[ -f ~/.bashrc ]]; then
    source ~/.bashrc
fi
