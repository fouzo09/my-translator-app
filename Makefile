# Makefile pour le traducteur PDF Docker
.PHONY: help build run clean test translate setup

# Variables
IMAGE_NAME = pdf-translator
IMAGE_TAG = latest
CONTAINER_NAME = pdf-translator-app

# Couleurs pour l'output
RED = \033[0;31m
GREEN = \033[0;32m
YELLOW = \033[1;33m
BLUE = \033[0;34m
NC = \033[0m # No Color

help: ## Afficher cette aide
	@echo "$(BLUE)🐳 Traducteur PDF Docker$(NC)"
	@echo ""
	@echo "$(YELLOW)Commandes disponibles:$(NC)"
	@awk 'BEGIN {FS = ":.*##"} /^[a-zA-Z_-]+:.*##/ {printf "  $(GREEN)%-15s$(NC) %s\n", $$1, $$2}' $(MAKEFILE_LIST)

setup: ## Créer les répertoires nécessaires
	@echo "$(BLUE)📁 Création des répertoires...$(NC)"
	@mkdir -p input output logs
	@echo "$(GREEN)✅ Répertoires créés: input/, output/, logs/$(NC)"

build: ## Construire l'image Docker
	@echo "$(BLUE)🔨 Construction de l'image Docker...$(NC)"
	@docker build -t $(IMAGE_NAME):$(IMAGE_TAG) .
	@echo "$(GREEN)✅ Image construite: $(IMAGE_NAME):$(IMAGE_TAG)$(NC)"

run: ## Lancer le conteneur interactif
	@echo "$(BLUE)🚀 Lancement du conteneur...$(NC)"
	@docker run -it --rm \
		-v $(PWD)/input:/app/input \
		-v $(PWD)/output:/app/output \
		-v $(PWD)/logs:/app/logs \
		--name $(CONTAINER_NAME) \
		$(IMAGE_NAME):$(IMAGE_TAG)

translate: ## Traduire un fichier (usage: make translate FILE=document.pdf SOURCE=fr TARGET=en)
	@if [ -z "$(FILE)" ]; then \
		echo "$(RED)❌ Erreur: Spécifiez un fichier avec FILE=nom.pdf$(NC)"; \
		echo "$(YELLOW)Exemple: make translate FILE=document.pdf SOURCE=fr TARGET=en$(NC)"; \
		exit 1; \
	fi
	@echo "$(BLUE)📄 Traduction de $(FILE)...$(NC)"
	@docker run --rm \
		-v $(PWD)/input:/app/input \
		-v $(PWD)/output:/app/output \
		-v $(PWD)/logs:/app/logs \
		--name $(CONTAINER_NAME) \
		$(IMAGE_NAME):$(IMAGE_TAG) \
		$(if $(SOURCE),-s $(SOURCE)) \
		$(if $(TARGET),-t $(TARGET)) \
		$(FILE)

compose-up: ## Démarrer avec docker-compose
	@echo "$(BLUE)🐳 Démarrage avec Docker Compose...$(NC)"
	@docker-compose up -d
	@echo "$(GREEN)✅ Services démarrés$(NC)"

compose-down: ## Arrêter docker-compose
	@echo "$(BLUE)🛑 Arrêt des services...$(NC)"
	@docker-compose down
	@echo "$(GREEN)✅ Services arrêtés$(NC)"

compose-logs: ## Voir les logs docker-compose
	@docker-compose logs -f

test: ## Tester l'installation
	@echo "$(BLUE)🧪 Test de l'installation...$(NC)"
	@docker run --rm $(IMAGE_NAME):$(IMAGE_TAG) --help
	@echo "$(GREEN)✅ Test réussi$(NC)"

clean: ## Nettoyer les images et conteneurs
	@echo "$(BLUE)🧹 Nettoyage...$(NC)"
	@docker container prune -f
	@docker image prune -f
	@echo "$(GREEN)✅ Nettoyage terminé$(NC)"

clean-all: ## Nettoyer complètement (ATTENTION: supprime l'image)
	@echo "$(RED)⚠️  Suppression complète de l'image $(IMAGE_NAME)...$(NC)"
	@docker stop $(CONTAINER_NAME) 2>/dev/null || true
	@docker rm $(CONTAINER_NAME) 2>/dev/null || true
	@docker rmi $(IMAGE_NAME):$(IMAGE_TAG) 2>/dev/null || true
	@docker system prune -f
	@echo "$(GREEN)✅ Suppression complète terminée$(NC)"

shell: ## Ouvrir un shell dans le conteneur
	@echo "$(BLUE)🐚 Ouverture d'un shell...$(NC)"
	@docker run -it --rm \
		-v $(PWD)/input:/app/input \
		-v $(PWD)/output:/app/output \
		-v $(PWD)/logs:/app/logs \
		--entrypoint /bin/bash \
		$(IMAGE_NAME):$(IMAGE_TAG)

stats: ## Afficher les statistiques du conteneur
	@echo "$(BLUE)📊 Statistiques:$(NC)"
	@echo "Image size: $$(docker image inspect $(IMAGE_NAME):$(IMAGE_TAG) --format='{{.Size}}' | numfmt --to=iec)"
	@echo "Created: $$(docker image inspect $(IMAGE_NAME):$(IMAGE_TAG) --format='{{.Created}}')"
	@echo ""
	@echo "$(BLUE)📁 Répertoires:$(NC)"
	@ls -la input/ output/ logs/ 2>/dev/null || echo "Répertoires non créés (run 'make setup')"

# Exemples d'usage rapide
example-fr-en: setup build ## Exemple: FR → EN
	@echo "$(YELLOW)📝 Exemple: Traduction FR → EN$(NC)"
	@echo "Placez votre fichier PDF dans le dossier input/ puis:"
	@echo "make translate FILE=votre-document.pdf SOURCE=fr TARGET=en"

example-auto: setup build ## Exemple: Auto-détection → EN
	@echo "$(YELLOW)📝 Exemple: Auto-détection → EN$(NC)"
	@echo "Placez votre fichier PDF dans le dossier input/ puis:"
	@echo "make translate FILE=votre-document.pdf TARGET=en"