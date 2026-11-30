# Task Manager

Application web simple (HTML, CSS, JavaScript) servie par Nginx dans Docker, avec trois pipelines Jenkins.

## Lancer l'application

```bash
docker build -t task-manager-web .
docker run -d -p 8081:80 --name task-manager-web task-manager-web
```

Ouvrir http://localhost:8081

## Smoke test

```bash
sh tests/smoke_test.sh http://localhost:8081
```

## Branches

- `main` : branche principale protégée
- `dev` : branche de développement
- `feature/*` : nouvelles fonctionnalités

## Pipelines Jenkins

- `TaskManagerWeb-1-PR` : Build et Smoke sur Pull Request vers `dev`
- `TaskManagerWeb-2-Dev` : Build complet sur push dans `dev`
- `TaskManagerWeb-3-Release` : Build versionné sur tag `vX.Y.Z` (Nginx 1.27 et 1.28 en parallèle)

Équipe : Chayma Amara, Bayram Alaya, Farah Ben Belgacem, Med Yessine Amri (3ème LIG G1)
