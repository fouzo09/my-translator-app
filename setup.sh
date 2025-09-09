#!/bin/bash

# Script de configuration pour le traducteur PDF Docker
# Alternative au Makefile pour les systèmes sans make

set -e

# Couleurs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🐳 Configuration du traducteur PDF Docker${NC}"
echo ""

# Fonction d'aide
show_help() {
    echo -e "${YELLOW}Usage:${NC}"
    echo "  ./setup.sh [command]"
    echo ""
    echo -e "${YELLOW}Commandes disponibles:${NC}"
    echo -e "  ${GREEN}setup${NC}     - Créer les répertoires nécessaires"
    echo -e "  ${GREEN}build${NC}     - Construire l'image Docker"
    echo -e "  ${GREEN}test${NC}      - Tester l'installation"
    echo -e "  ${GREEN}translate${NC} - Traduire un fichier (nécessite FILE=nom.pdf)"
    echo -e "  ${GREEN}clean${NC}     - Nettoyer les conteneurs/images"
    echo -e "  ${GREEN}shell${NC}     - Ouvrir un shell dans le conteneur"
    echo -e "  ${GREEN}help${NC}      - Afficher cette aide"
    echo ""
    echo -e "${YELLOW}Exemples:${NC}"
    echo "  ./setup.sh setup"
    echo "  ./setup.sh build"
    echo "  FILE=document.pdf SOURCE=fr TARGET=en ./setup.sh translate"
    echo "  FILE=document.pdf SOURCE=fr TARGET=en FORMAT=pdf ./setup.sh translate"
}

# Variables
IMAGE_NAME="pdf-translator"
IMAGE_TAG="latest"
CONTAINER_NAME="pdf-translator-app"

# Fonction: créer les répertoires
setup_dirs() {
    echo -e "${BLUE}📁 Création des répertoires...${NC}"
    mkdir -p input output logs

    echo -e "${GREEN}✅ Répertoires créés:${NC}"
    echo "  📥 input/  - Placez vos fichiers PDF ici"
    echo "  📤 output/ - Les traductions apparaîtront ici"
    echo "  📋 logs/   - Logs de l'application"
    echo ""

    # Créer un fichier exemple
    cat > input/README.txt << 'EOF'
Placez vos fichiers PDF à traduire dans ce répertoire.

Exemples d'utilisation:
- FILE=document.pdf ./setup.sh translate
- FILE=document.pdf SOURCE=fr TARGET=en ./setup.sh translate
- FILE=document.pdf SOURCE=fr TARGET=en FORMAT=pdf ./setup.sh translate
EOF

    echo -e "${YELLOW}💡 Conseil: Placez vos PDF dans le dossier input/${NC}"
}

# Fonction: construire l'image
build_image() {
    echo -e "${BLUE}🔨 Construction de l'image Docker...${NC}"

    if ! command -v docker &> /dev/null; then
        echo -e "${RED}❌ Docker n'est pas installé ou n'est pas dans le PATH${NC}"
        echo -e "${YELLOW}Installez Docker: https://docs.docker.com/get-docker/${NC}"
        exit 1
    fi

    docker build -t "$IMAGE_NAME:$IMAGE_TAG" .

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ Image construite avec succès: $IMAGE_NAME:$IMAGE_TAG${NC}"
    else
        echo -e "${RED}❌ Erreur lors de la construction${NC}"
        exit 1
    fi
}

# Fonction: tester l'installation
test_installation() {
    echo -e "${BLUE}🧪 Test de l'installation...${NC}"

    docker run --rm "$IMAGE_NAME:$IMAGE_TAG" --help

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ Test réussi - L'application fonctionne correctement${NC}"
    else
        echo -e "${RED}❌ Test échoué${NC}"
        exit 1
    fi
}

# Fonction: traduire un fichier
translate_file() {
    if [ -z "$FILE" ]; then
        echo -e "${RED}❌ Erreur: Spécifiez un fichier avec FILE=nom.pdf${NC}"
        echo -e "${YELLOW}Exemple: FILE=document.pdf ./setup.sh translate${NC}"
        exit 1
    fi

    if [ ! -f "input/$FILE" ]; then
        echo -e "${RED}❌ Fichier non trouvé: input/$FILE${NC}"
        echo -e "${YELLOW}📁 Fichiers disponibles dans input/:${NC}"
        ls -la input/ 2>/dev/null || echo "  (répertoire vide)"
        exit 1
    fi

    echo -e "${BLUE}📄 Traduction de $FILE...${NC}"
    echo -e "${YELLOW}Configuration:${NC}"
    echo "  📄 Fichier: $FILE"
    echo "  🌍 Source: ${SOURCE:-auto}"
    echo "  🎯 Cible: ${TARGET:-en}"
    echo "  📋 Format: ${FORMAT:-txt}"
    echo ""

    # Construire les arguments
    ARGS=""
    if [ -n "$SOURCE" ]; then
        ARGS="$ARGS -s $SOURCE"
    fi
    if [ -n "$TARGET" ]; then
        ARGS="$ARGS -t $TARGET"
    fi
    if [ -n "$FORMAT" ]; then
        ARGS="$ARGS -f $FORMAT"
    fi

    docker run --rm \
        -v "$(pwd)/input:/app/input" \
        -v "$(pwd)/output:/app/output" \
        -v "$(pwd)/logs:/app/logs" \
        --name "$CONTAINER_NAME" \
        "$IMAGE_NAME:$IMAGE_TAG" \
        $ARGS \
        "$FILE"
}

# Fonction: nettoyer
clean_docker() {
    echo -e "${BLUE}🧹 Nettoyage...${NC}"

    # Arrêter le conteneur s'il tourne
    docker stop "$CONTAINER_NAME" 2>/dev/null || true
    docker rm "$CONTAINER_NAME" 2>/dev/null || true

    # Nettoyer les conteneurs et images inutilisés
    docker container prune -f
    docker image prune -f

    echo -e "${GREEN}✅ Nettoyage terminé${NC}"
}

# Fonction: ouvrir un shell
open_shell() {
    echo -e "${BLUE}🐚 Ouverture d'un shell dans le conteneur...${NC}"

    docker run -it --rm \
        -v "$(pwd)/input:/app/input" \
        -v "$(pwd)/output:/app/output" \
        -v "$(pwd)/logs:/app/logs" \
        --entrypoint /bin/bash \
        "$IMAGE_NAME:$IMAGE_TAG"
}

# Fonction: installation complète
full_setup() {
    echo -e "${BLUE}🚀 Installation complète...${NC}"
    echo ""

    setup_dirs
    echo ""
    build_image
    echo ""
    test_installation
    echo ""

    echo -e "${GREEN}🎉 Installation terminée avec succès !${NC}"
    echo ""
    echo -e "${YELLOW}📝 Étapes suivantes:${NC}"
    echo "1. Placez vos fichiers PDF dans input/"
    echo "2. Lancez: FILE=votre-fichier.pdf ./setup.sh translate"
    echo ""
    echo -e "${YELLOW}💡 Exemples:${NC}"
    echo "  FILE=document.pdf ./setup.sh translate"
    echo "  FILE=rapport.pdf SOURCE=fr TARGET=en ./setup.sh translate"
    echo "  FILE=guide.pdf SOURCE=en TARGET=fr FORMAT=pdf ./setup.sh translate"
}

# Parser les arguments
case "${1:-help}" in
    setup)
        setup_dirs
        ;;
    build)
        build_image
        ;;
    test)
        test_installation
        ;;
    translate)
        translate_file
        ;;
    clean)
        clean_docker
        ;;
    shell)
        open_shell
        ;;
    install|full)
        full_setup
        ;;
    help|--help|-h)
        show_help
        ;;
    *)
        echo -e "${RED}❌ Commande inconnue: $1${NC}"
        echo ""
        show_help
        exit 1
        ;;
esac