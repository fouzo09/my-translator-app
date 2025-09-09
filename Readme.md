# 🐳 Traducteur PDF Docker

Version dockerisée du traducteur PDF intelligent qui préserve le code lors de la traduction.

## 🚀 Installation rapide

### Méthode 1: Avec Make (recommandé)

```bash
# 1. Préparer l'environnement
make setup

# 2. Construire l'image
make build

# 3. Traduire un fichier
cp votre-document.pdf input/
make translate FILE=votre-document.pdf SOURCE=fr TARGET=en
```

### Méthode 2: Docker manuel

```bash
# Créer les répertoires
mkdir -p input output logs

# Construire l'image
docker build -t pdf-translator .

# Utiliser
docker run --rm \
    -v $(pwd)/input:/app/input \
    -v $(pwd)/output:/app/output \
    pdf-translator document.pdf -s fr -t en
```

### Méthode 3: Docker Compose

```bash
# Démarrer
docker-compose up -d

# Utiliser avec un fichier dans input/
docker-compose exec pdf-translator ./docker-entrypoint.sh document.pdf -s fr -t en
```

## 📁 Structure des fichiers

```
.
├── input/          # 📥 Vos fichiers PDF à traduire
├── output/         # 📤 Fichiers traduits (générés)
├── logs/           # 📋 Logs de l'application
├── Dockerfile      # 🐳 Configuration Docker
├── docker-compose.yml
├── Makefile        # 🛠️ Commandes utiles
└── pdf_translator.py
```

## 🎯 Utilisation

### Commandes Make disponibles

```bash
make help           # 📖 Aide complète
make setup          # 📁 Créer les répertoires
make build          # 🔨 Construire l'image
make test           # 🧪 Tester l'installation
make translate      # 📄 Traduire un fichier
make clean          # 🧹 Nettoyer
make shell          # 🐚 Shell interactif
```

### Exemples de traduction

```bash
# Auto-détection vers anglais
make translate FILE=document.pdf TARGET=en

# Français vers espagnol
make translate FILE=document.pdf SOURCE=fr TARGET=es

# Allemand vers français avec sortie personnalisée
docker run --rm \
    -v $(pwd)/input:/app/input \
    -v $(pwd)/output:/app/output \
    pdf-translator document.pdf -s de -t fr -o /app/output/resultat.txt
```

### Langues supportées

- **en** - Anglais
- **fr** - Français
- **es** - Espagnol
- **de** - Allemand
- **it** - Italien
- **pt** - Portugais
- **ru** - Russe
- **zh** - Chinois
- **ja** - Japonais
- **ko** - Coréen
- **ar** - Arabe
- **hi** - Hindi
- Et bien d'autres...

## 🛡️ Sécurité

- ✅ Utilisateur non-root dans le conteneur
- ✅ Volumes en lecture seule pour les fichiers source
- ✅ Ressources limitées (1GB RAM, 1 CPU max)
- ✅ Healthcheck intégré
- ✅ Nettoyage automatique des fichiers temporaires

## 🔧 Configuration avancée

### Variables d'environnement

```bash
# Dans docker-compose.yml ou avec -e
PYTHONUNBUFFERED=1    # Logs en temps réel
TZ=Europe/Paris       # Fuseau horaire
```

### Volumes personnalisés

```bash
# Monter des répertoires spécifiques
docker run --rm \
    -v /chemin/vers/mes/pdfs:/app/input \
    -v /chemin/vers/resultats:/app/output \
    -v /chemin/vers/logs:/app/logs \
    pdf-translator document.pdf
```

### Ressources personnalisées

```yaml
# Dans docker-compose.yml
deploy:
  resources:
    limits:
      memory: 2G      # Plus de RAM
      cpus: '2.0'     # Plus de CPU
```

## 🐛 Dépannage

### Problèmes courants

**❌ "Fichier non trouvé"**
```bash
# Vérifier que le fichier est dans input/
ls -la input/

# Vérifier les permissions
chmod 644 input/votre-fichier.pdf
```

**❌ "Pas de connexion Internet"**
```bash
# Tester la connectivité
docker run --rm pdf-translator ping -c 3 translate.googleapis.com
```

**❌ "Permission denied"**
```bash
# Vérifier les permissions des dossiers
chmod 755 input/ output/ logs/
```

### Logs et débogage

```bash
# Voir les logs en temps réel
make compose-logs

# Shell interactif pour déboguer
make shell

# Vérifier l'état du conteneur
docker ps -a
docker logs pdf-translator-app
```

### Nettoyage

```bash
# Nettoyage léger
make clean

# Nettoyage complet (supprime l'image)
make clean-all

# Supprimer tous les conteneurs Docker
docker system prune -a
```

## 📊 Statistiques et monitoring

```bash
# Informations sur l'image
make stats

# Utilisation des ressources en temps réel
docker stats pdf-translator-app

# Espace disque utilisé
docker system df
```

## 🚀 Fonctionnalités avancées

### Traitement par lot

```bash
# Traiter tous les PDFs d'un dossier
for pdf in input/*.pdf; do
    make translate FILE=$(basename "$pdf") SOURCE=fr TARGET=en
done
```

### Intégration CI/CD

```yaml
# Exemple GitHub Actions
- name: Translate documentation
  run: |
    make setup build
    make translate FILE=docs.pdf SOURCE=fr TARGET=en
```

### Automatisation avec cron

```bash
# Crontab pour traduction automatique
0 2 * * * cd /path/to/translator && make translate FILE=daily-report.pdf
```

## 📖 API Future (en développement)

Une interface web REST est prévue pour permettre:
- Upload de fichiers via navigateur
- API REST pour intégration
- Interface de monitoring
- Gestion des files d'attente

## 🤝 Support

- 🐛 **Bugs**: Ouvrir une issue
- 💡 **Suggestions**: Proposer une amélioration
- 📖 **Documentation**: Contribuer aux exemples
- 🔧 **Code**: Pull requests bienvenues

## 📝 Notes importantes

- ⚠️ Nécessite une connexion Internet (Google Translate API)
- 🔒 Respecte la confidentialité (aucun fichier sauvegardé en ligne)
- 🚀 Optimisé pour les documents techniques avec code
- 📄 Supporte uniquement l'extraction de texte (pas les images)