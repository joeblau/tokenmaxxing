AGENT ?= claude
# Optional explicit destination for a single agent.
SKILLS_DIR ?=
PLUGIN_DIR := tm
SKILLS_SRC := $(PLUGIN_DIR)/skills
ALL_SKILLS := $(shell find $(SKILLS_SRC) -mindepth 2 -maxdepth 2 -name SKILL.md 2>/dev/null | sed 's|/SKILL.md||; s|^$(SKILLS_SRC)/||' | sort)

# Override to act on a subset: `make install SKILLS=best-of-n` or `make install SKILLS="a b"`
SKILLS ?= $(ALL_SKILLS)

INVALID := $(filter-out $(ALL_SKILLS),$(SKILLS))

.PHONY: help install install-all uninstall list check skills verify-skills new validate lint test

help:
	@echo 'make new NAME=my-skill [AUTO=1]  Scaffold a skill (manual-only unless AUTO=1)'
	@echo 'make validate                    Check manifests and skill frontmatter'
	@echo 'make test                        Validate, then run installer and validator tests'
	@echo 'make lint                        shellcheck every script'
	@echo 'make install [AGENT=claude|codex|kimi|shared|all] [SKILLS="a b"]'
	@echo 'make uninstall | check | list    Same arguments as install'
	@echo 'make install-all                 Claude + shared (Codex/Kimi) directories'
	@echo 'make skills                      List skill names'

verify-skills:
	@if [ -n "$(INVALID)" ]; then \
		echo "Unknown skill(s): $(INVALID)"; \
		echo "Available: $(ALL_SKILLS)"; \
		exit 1; \
	fi

skills:
	@for skill in $(ALL_SKILLS); do echo "$$skill"; done

install uninstall list check: verify-skills
	@bash scripts/skills.sh $@ --agent "$(AGENT)" $(if $(SKILLS_DIR),--directory "$(SKILLS_DIR)") $(SKILLS)

install-all:
	@$(MAKE) install AGENT=all

new:
	@if [ -z "$(NAME)" ]; then echo 'Usage: make new NAME=my-skill [AUTO=1]'; exit 1; fi
	@bash scripts/new-skill.sh $(if $(AUTO),--auto) "$(NAME)"

validate:
	@bash scripts/validate.sh

lint:
	@shellcheck install.sh scripts/*.sh tests/*.sh

test: validate
	@bash tests/validate.sh
	@bash tests/install.sh
