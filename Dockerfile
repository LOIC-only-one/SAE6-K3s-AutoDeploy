FROM python:3.9-slim

LABEL maintainer="SAE6 Project"
LABEL description="Microservice Python Tornado - AddressBook API"

WORKDIR /app

# Installation des dépendances système
RUN apt-get update && apt-get install -y --no-install-recommends \
    gcc \
    && rm -rf /var/lib/apt/lists/*

# Copie des fichiers de dépendances
COPY tutorial-python-microservice-tornado-master/requirements.txt .

# Installation des dépendances Python
RUN pip install --no-cache-dir -r requirements.txt

# Copie du code source
COPY tutorial-python-microservice-tornado-master/ .

# Exposition du port
EXPOSE 8080

# Variables d'environnement
ENV PYTHONUNBUFFERED=1
ENV APP_PORT=8080
ENV APP_HOST=0.0.0.0

# Healthcheck
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:8080/health')" || exit 1

# Utilisateur non-root pour la sécurité
RUN useradd -m -u 1000 appuser && \
    chown -R appuser:appuser /app
USER appuser

# Commande de démarrage
CMD ["python", "run.py"]
