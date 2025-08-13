# Créer le dossier du projet
mkdir -p monstack-swarm/api monstack-swarm/nginx
cd monstack-swarm

# Créer le fichier .env
cat > .env <<EOL
POSTGRES_USER=user
POSTGRES_PASSWORD=secret
POSTGRES_DB=testdb
FLASK_ENV=production
EOL

# Créer l'API Flask
cat > api/app.py <<EOL
from flask import Flask
import psycopg2
import os

app = Flask(__name__)

@app.route('/')
def index():
    try:
        conn = psycopg2.connect(
            dbname=os.environ['POSTGRES_DB'],
            user=os.environ['POSTGRES_USER'],
            password=os.environ['POSTGRES_PASSWORD'],
            host='db'
        )
        conn.close()
        return "Connexion à la DB réussie !"
    except Exception as e:
        return f"Erreur : {e}"

if __name__ == "__main__":
    app.run(host='0.0.0.0', port=5000)
EOL

# Créer la configuration Nginx
cat > nginx/default.conf <<EOL
server {
    listen 80;
    location / {
        proxy_pass http://api:5000;
    }
}
EOL

# Créer le docker-stack.yml
cat > docker-stack.yml <<EOL
version: '3.8'

services:
  db:
    image: postgres:15
    env_file:
      - .env
    volumes:
      - db_data:/var/lib/postgresql/data
    networks:
      - monnet
    deploy:
      replicas: 1

  api:
    image: python:3.11-slim
    working_dir: /app
    volumes:
      - ./api:/app
    command: python app.py
    env_file:
      - .env
    networks:
      - monnet
    depends_on:
      - db
    deploy:
      replicas: 3

  web:
    image: nginx:latest
    ports:
      - "80:80"
    volumes:
      - ./nginx:/etc/nginx/conf.d
    networks:
      - monnet
    depends_on:
      - api
    deploy:
      replicas: 2

volumes:
  db_data:

networks:
  monnet:
    driver: overlay
EOL

# Initialiser Swarm si ce n'est pas déjà fait
docker swarm init || echo "Swarm déjà initialisé"

# Déployer le stack
docker stack deploy -c docker-stack.yml monstack

# Vérifier les services
docker service ls
