#!/bin/bash

# Script d'entrée Docker pour le traducteur PDF
set -e

# Fonction d'aide
show_help() {
    echo "🐳 Traducteur PDF Dockerisé"
    echo ""
    echo "Usage:"
    echo "  docker run -v \$(pwd):/app/input pdf-translator [OPTIONS] filename.pdf"
    echo ""
    echo "Options:"
    echo "  -s, --source LANG     Langue source (défaut: auto)"
    echo "  -t, --target LANG     Langue cible (défaut: en)"
    echo "  -o, --output FILE     Fichier de sortie"
    echo "  -f, --format FORMAT   Format de sortie: txt ou pdf (défaut: txt)"
    echo "  --help               Afficher cette aide"
    echo ""
    echo "Exemples:"
    echo "  # Traduire document.pdf (auto → en)"
    echo "  docker run -v \$(pwd):/app/input pdf-translator document.pdf"
    echo ""
    echo "  # Français vers espagnol avec sortie PDF"
    echo "  docker run -v \$(pwd):/app/input -v \$(pwd)/output:/app/output pdf-translator -s fr -t es -f pdf -o /app/output/resultat.pdf document.pdf"
    echo ""
    echo "  # Anglais vers français avec sortie texte"
    echo "  docker run -v \$(pwd):/app/input -v \$(pwd)/output:/app/output pdf-translator -s en -t fr -f txt document.pdf"
    echo ""
    echo "Langues supportées: en, fr, es, de, it, pt, ru, zh, ja, ko, ar, hi, etc."
}

# Vérifier si c'est une demande d'aide
if [[ "$1" == "--help" ]] || [[ "$1" == "-h" ]] || [[ $# -eq 0 ]]; then
    show_help
    exit 0
fi

# Initialisation
echo "🐳 Démarrage du traducteur PDF..."
echo "📁 Répertoire de travail: $(pwd)"
echo "👤 Utilisateur: $(whoami)"

# Vérifier que le répertoire d'entrée est monté
if [[ ! -d "/app/input" ]] || [[ -z "$(ls -A /app/input 2>/dev/null)" ]]; then
    echo "⚠️  Attention: Aucun fichier détecté dans /app/input"
    echo "💡 Assurez-vous de monter votre répertoire avec: -v \$(pwd):/app/input"
fi

# Variables pour les options
SOURCE_LANG="auto"
TARGET_LANG="en"
OUTPUT_FILE=""
OUTPUT_FORMAT="txt"
INPUT_FILE=""

# Parser les arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -s|--source)
            SOURCE_LANG="$2"
            shift 2
            ;;
        -t|--target)
            TARGET_LANG="$2"
            shift 2
            ;;
        -o|--output)
            OUTPUT_FILE="$2"
            shift 2
            ;;
        -f|--format)
            OUTPUT_FORMAT="$2"
            if [[ "$OUTPUT_FORMAT" != "txt" && "$OUTPUT_FORMAT" != "pdf" ]]; then
                echo "❌ Format invalide: $OUTPUT_FORMAT (utilisez 'txt' ou 'pdf')"
                exit 1
            fi
            shift 2
            ;;
        -*)
            echo "❌ Option inconnue: $1"
            show_help
            exit 1
            ;;
        *)
            if [[ -z "$INPUT_FILE" ]]; then
                INPUT_FILE="$1"
            else
                echo "❌ Trop d'arguments: $1"
                show_help
                exit 1
            fi
            shift
            ;;
    esac
done

# Vérifier qu'un fichier d'entrée a été spécifié
if [[ -z "$INPUT_FILE" ]]; then
    echo "❌ Aucun fichier PDF spécifié"
    show_help
    exit 1
fi

# Construire le chemin complet du fichier d'entrée
if [[ "$INPUT_FILE" == /* ]]; then
    # Chemin absolu
    FULL_INPUT_PATH="$INPUT_FILE"
else
    # Chemin relatif - chercher dans /app/input
    FULL_INPUT_PATH="/app/input/$INPUT_FILE"
fi

# Vérifier que le fichier existe
if [[ ! -f "$FULL_INPUT_PATH" ]]; then
    echo "❌ Fichier non trouvé: $FULL_INPUT_PATH"
    echo "📁 Fichiers disponibles dans /app/input:"
    ls -la /app/input/ 2>/dev/null || echo "   (répertoire vide ou non monté)"
    exit 1
fi

# Définir le fichier de sortie si non spécifié
if [[ -z "$OUTPUT_FILE" ]]; then
    BASENAME=$(basename "$INPUT_FILE" .pdf)
    EXTENSION=".txt"
    if [[ "$OUTPUT_FORMAT" == "pdf" ]]; then
        EXTENSION=".pdf"
    fi
    OUTPUT_FILE="/app/output/${BASENAME}_traduit_${TARGET_LANG}${EXTENSION}"

    # Créer le répertoire de sortie s'il n'existe pas
    mkdir -p "$(dirname "$OUTPUT_FILE")"
elif [[ -z "$OUTPUT_FORMAT" ]]; then
    # Auto-détecter le format basé sur l'extension
    if [[ "$OUTPUT_FILE" == *.pdf ]]; then
        OUTPUT_FORMAT="pdf"
    else
        OUTPUT_FORMAT="txt"
    fi
fi

# Afficher la configuration
echo "📋 Configuration:"
echo "   📄 Fichier d'entrée: $FULL_INPUT_PATH"
echo "   💾 Fichier de sortie: $OUTPUT_FILE"
echo "   🌍 Langue source: $SOURCE_LANG"
echo "   🎯 Langue cible: $TARGET_LANG"
echo "   📋 Format: $OUTPUT_FORMAT"
echo ""

# Vérifier la connectivité Internet (nécessaire pour Google Translate)
echo "🌐 Vérification de la connectivité Internet..."
if ! curl -s --connect-timeout 5 https://translate.googleapis.com > /dev/null; then
    echo "⚠️  Attention: Problème de connectivité Internet détecté"
    echo "   Google Translate nécessite une connexion Internet"
fi

# Lancer la traduction
echo "🚀 Début de la traduction..."
echo ""

python pdf_translator.py "$FULL_INPUT_PATH" \
    --source "$SOURCE_LANG" \
    --target "$TARGET_LANG" \
    --output "$OUTPUT_FILE" \
    --format "$OUTPUT_FORMAT"

EXIT_CODE=$?

echo ""
if [[ $EXIT_CODE -eq 0 ]]; then
    echo "✅ Traduction terminée avec succès!"
    echo "📄 Résultat disponible: $OUTPUT_FILE"

    # Afficher quelques statistiques
    if [[ -f "$OUTPUT_FILE" ]]; then
        if [[ "$OUTPUT_FORMAT" == "txt" ]]; then
            LINES=$(wc -l < "$OUTPUT_FILE" 2>/dev/null || echo "?")
            SIZE=$(du -h "$OUTPUT_FILE" 2>/dev/null | cut -f1 || echo "?")
            echo "📊 Statistiques: $LINES lignes, $SIZE"
        else
            SIZE=$(du -h "$OUTPUT_FILE" 2>/dev/null | cut -f1 || echo "?")
            echo "📊 Statistiques: PDF généré, $SIZE"
        fi
    fi
else
    echo "❌ Erreur lors de la traduction (code: $EXIT_CODE)"
    exit $EXIT_CODE
fi