# =============================================================================
# git.mk — cibles git communes à tous les projets          (GIT_MK_VERSION 3)
#
# Dans le Makefile du projet :
#     SERVICE = gunicorn        # optionnel : service à recharger après `make pull`
#     include git.mk
#
# Variables surchargeables (Makefile du projet ou ligne de commande) :
#     MSG="..."        message de commit         (défaut : "fix AAAA-MM-JJ HH-MM")
#     REMOTE / BRANCH  dépôt et branche          (défaut : origin / branche courante)
#     SERVICE          service systemd à recharger après pull (vide = aucun)
#     RELOAD           reload | restart          (défaut : reload)
#     PART             patch | minor | major     (pour `make bump`)
#     BUMP             commande de bump          (défaut : bumpversion)
#
# Comparaisons (lecture seule, sauf `fetch` qui met à jour origin/*) :
#     make check                 rapport avant pull : avance/retard, modifs locales,
#                                fichiers touchés des deux côtés, test de conflits
#     make outgoing              commits locaux pas encore poussés
#     make conflicts             le merge avec le distant ferait-il des conflits ?
#     make compare A=v1.0.0 [B=HEAD] [F=chemin]   écart entre deux versions
#     make which-version [PATHS=mRest]  version (tag) correspondant aux fichiers
#                                présents, même modifiés hors git
# =============================================================================

REMOTE    ?= origin
BRANCH    ?= $(shell git rev-parse --abbrev-ref HEAD 2>/dev/null)
DATE      := $(shell date "+%Y-%m-%d %H-%M")
MSG       ?= fix $(DATE)
SERVICE   ?=
RELOAD    ?= reload
SYSTEMCTL ?= systemctl
BUMP      ?= bumpversion
PART      ?= patch
UPSTREAM  ?= $(REMOTE)/$(BRANCH)
A         ?= $(UPSTREAM)
B         ?= HEAD
F         ?=
PATHS     ?=

# Couleurs seulement dans un vrai terminal (rien sous cron/runbook, ni si NO_COLOR=1).
# On teste stderr (fd 2) : dans $(shell ...), stdout est toujours un tube capturé
# par make, donc `test -t 1` y est toujours faux.
ifeq ($(NO_COLOR),)
ifneq ($(shell test -t 2 && echo tty),)
YELLOW := $(shell tput setaf 3 2>/dev/null)
GREEN  := $(shell tput setaf 2 2>/dev/null)
RED    := $(shell tput setaf 1 2>/dev/null)
RESET  := $(shell tput sgr0 2>/dev/null)
endif
endif

# Affiche la commande puis l'exécute (guillemets simples échappés pour printf)
define run
	@printf '\n$(GREEN)➤ %s$(RESET)\n' '$(subst ','\'',$(1))'
	@$(1)
endef

# Échoue si des fichiers suivis sont modifiés localement (cas « modifié hors git »)
define require_clean
	@test -z "$$(git status --porcelain --untracked-files=no)" || { \
	  printf '\n$(RED)✖ Modifications locales non commitées :$(RESET)\n'; \
	  git status --short --untracked-files=no; exit 1; }
endef

.PHONY: status commit push fetch diff incoming outgoing check conflicts compare which-version pull bump bump-patch bump-minor bump-major git-help _conflicts

git-help:
	@echo "Cibles git    : status commit push fetch diff incoming pull bump"
	@echo "Comparaisons  : check outgoing conflicts compare which-version"
	@echo "Exemples      : make commit MSG='correctif X' | make bump PART=minor | make pull"
	@echo "                make compare A=v1.0.0 B=v1.0.1 | make which-version PATHS=mRest"

status:
	$(call run,git status --short --branch)

commit:
	$(call run,git add -A)
	@git status --short
	@if git diff --cached --quiet; then \
	  printf '\n$(YELLOW)Rien à committer.$(RESET)\n'; \
	else \
	  printf '\n$(GREEN)➤ git commit -m "%s"$(RESET)\n' '$(subst ','\'',$(MSG))'; \
	  git commit -m '$(subst ','\'',$(MSG))'; \
	fi

push: commit
	$(call run,git push $(REMOTE) $(BRANCH))
	$(call run,git push $(REMOTE) --tags)

fetch:
	$(call run,git fetch --prune --tags $(REMOTE))

# Ce qu'un pull apporterait (fichiers puis commits)
diff: fetch
	$(call run,git diff --name-status HEAD...$(REMOTE)/$(BRANCH))

incoming: fetch
	$(call run,git log --oneline HEAD..$(REMOTE)/$(BRANCH))

outgoing: fetch
	$(call run,git log --oneline $(UPSTREAM)..HEAD)

# --------------------------------------------------------------------------
# Comparaisons
# --------------------------------------------------------------------------

# Rapport complet avant un pull
check: fetch
	@printf '\n$(GREEN)━━ Avance / retard sur $(UPSTREAM)$(RESET)\n'
	@git rev-list --left-right --count HEAD...$(UPSTREAM) | \
	  awk '{printf "  %s commit(s) local(aux) non poussé(s), %s commit(s) à récupérer\n", $$1, $$2}'
	@printf '\n$(GREEN)━━ Modifications locales (hors commit)$(RESET)\n'
	@git status --short | sed 's/^/  /'; git status --porcelain | grep -q . || echo "  aucune"
	@printf '\n$(GREEN)━━ Fichiers que le pull modifierait$(RESET)\n'
	@git diff --stat HEAD...$(UPSTREAM) | sed 's/^/  /'; git diff --quiet HEAD...$(UPSTREAM) && echo "  aucun" || true
	@printf '\n$(GREEN)━━ Fichiers touchés des DEUX côtés (risque de conflit)$(RESET)\n'
	@both=$$({ { git diff --name-only HEAD; git ls-files --others --exclude-standard; } | sort -u; \
	           git diff --name-only HEAD...$(UPSTREAM); } | sort | uniq -d); \
	  if [ -n "$$both" ]; then printf '$(RED)%s$(RESET)\n' "$$both" | sed 's/^/  /'; else echo "  aucun"; fi
	@$(MAKE) --no-print-directory _conflicts

conflicts: fetch _conflicts

# Simule le merge HEAD + distant sans toucher aux fichiers (git >= 2.38)
_conflicts:
	@printf '\n$(GREEN)━━ Test de merge HEAD + $(UPSTREAM) (commits seulement)$(RESET)\n'
	@if ! git merge-tree --write-tree HEAD HEAD >/dev/null 2>&1; then \
	  echo "  git trop ancien pour merge-tree --write-tree (>= 2.38 requis)"; \
	elif out=$$(git merge-tree --write-tree --name-only --no-messages HEAD $(UPSTREAM)); then \
	  echo "  aucun conflit"; \
	else \
	  printf '  $(RED)CONFLITS :$(RESET)\n'; echo "$$out" | tail -n +2 | sed 's/^/    /'; \
	fi

# Écart entre deux versions : make compare A=v1.0.0 B=v1.0.1 [F=fichier]
compare:
	@printf '\n$(GREEN)━━ Commits de $(A) à $(B)$(RESET)\n'
	@git log --oneline $(A)..$(B) | sed 's/^/  /'
	@printf '\n$(GREEN)━━ Fichiers modifiés$(RESET)\n'
	@git diff --stat $(A) $(B) $(if $(F),-- $(F)) | sed 's/^/  /'
ifneq ($(strip $(F)),)
	@git diff $(A) $(B) -- $(F)
endif

# Quelle version correspond aux fichiers présents (y compris modifiés hors git) ?
# Photo du répertoire via un index temporaire : ni l'index ni les fichiers ne changent.
which-version:
	@tmp=$$(mktemp) && cp "$$(git rev-parse --git-path index)" "$$tmp" 2>/dev/null; \
	GIT_INDEX_FILE="$$tmp" git add -A && tree=$$(GIT_INDEX_FILE="$$tmp" git write-tree); \
	rm -f "$$tmp"; [ -n "$$tree" ] || exit 1; \
	printf '\n$(GREEN)━━ Écart entre les fichiers présents et chaque version$(if $(PATHS), (limité à $(PATHS)))$(RESET)\n'; \
	for t in $$(git tag --sort=creatordate) $(BRANCH) $(UPSTREAM); do \
	  s=$$(git diff --shortstat "$$t" "$$tree" $(if $(PATHS),-- $(PATHS))); \
	  if [ -z "$$s" ]; then printf '  $(GREEN)%-16s IDENTIQUE$(RESET)\n' "$$t"; \
	  else printf '  %-16s %s\n' "$$t" "$$s"; fi; \
	done

# Mise à jour sûre : refuse si modifs locales, avance seulement en fast-forward
pull: fetch
	$(require_clean)
	$(call run,git merge --ff-only $(REMOTE)/$(BRANCH))
ifneq ($(strip $(SERVICE)),)
	$(call run,$(SYSTEMCTL) $(RELOAD) $(SERVICE))
endif

# Version : bumpversion crée le commit + le tag (tag = True dans .bumpversion.cfg)
bump:
	$(require_clean)
	$(call run,$(BUMP) $(PART))

bump-patch:
	@$(MAKE) --no-print-directory bump PART=patch

bump-minor:
	@$(MAKE) --no-print-directory bump PART=minor

bump-major:
	@$(MAKE) --no-print-directory bump PART=major

