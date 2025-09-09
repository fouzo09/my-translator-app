# Utiliser une image Python slim pour réduire la taille
FROM python:3.11-slim

# Métadonnées
LABEL maintainer="PDF Translator"
LABEL description="Traducteur PDF intelligent qui préserve le code"
LABEL version="1.0"

# Variables d'environnement
ENV PYTHONUNBUFFERED=1
ENV PYTHONDONTWRITEBYTECODE=1
ENV DEBIAN_FRONTEND=noninteractive

# Créer un utilisateur non-root pour la sécurité
RUN groupadd -r translator && useradd -r -g translator translator

# Installer les dépendances système nécessaires
RUN apt-get update && apt-get install -y \
    build-essential \
    gcc \
    g++ \
    wget \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Définir le répertoire de travail
WORKDIR /app

# Copier les fichiers de requirements en premier (pour le cache Docker)
COPY requirements.txt .

# Installer les dépendances Python
RUN pip install --no-cache-dir --upgrade pip && \
    pip install --no-cache-dir -r requirements.txt

# Créer les répertoires nécessaires
RUN mkdir -p /app/input /app/output /app/logs && \
    chown -R translator:translator /app

# Copier le script principal
COPY pdf_translator.py .

# Copier le script d'entrée
COPY docker-entrypoint.sh .
RUN chmod +x docker-entrypoint.sh

# Créer un script de santé
RUN echo '#!/bin/bash\npython -c "import fitz, googletrans; print(\"OK\")"' > /app/healthcheck.sh && \
    chmod +x /app/healthcheck.sh

# Changer vers l'utilisateur non-root
USER translator

# Exposer un port (optionnel pour une future interface web)
EXPOSE 8080

# Point d'entrée
ENTRYPOINT ["./docker-entrypoint.sh"]

# Commande par défaut
CMD ["--help"]