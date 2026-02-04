FROM python:3.9-slim

# Installer les dépendances nécessaires
WORKDIR /app

# Copier les fichiers de requirements pour profiter du cache Docker
COPY tornado-server/requirements.txt /app/

# Installer les dépendances Python
RUN pip install --no-cache-dir -r requirements.txt

# Copier tout le code source
COPY tornado-server/ /app/

# Exposer le port de l'application
EXPOSE 8080

# Définir le point d'entrée
CMD ["python", "-m", "addrservice.tornado.server", "-c", "configs/addressbook-local.yaml", "-p", "8080"]