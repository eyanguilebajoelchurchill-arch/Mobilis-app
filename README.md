# MOBILIS — La ville à portée de main

Application web responsive pour MOBILIS Transport Urbain, Livraison et Gestion Immobilière.

## Stack
- React 18 + Vite
- Supabase JS v2 (Auth + Postgres + RLS)
- Lucide React
- CSS responsive mobile-first

## Démarrage local
```bash
npm install
cp .env.example .env
# renseigner les variables d'un projet Supabase MOBILIS dédié
npm run dev
```

## Connexion Supabase
Créer un projet Supabase séparé pour MOBILIS, puis renseigner :
- `VITE_SUPABASE_URL`
- `VITE_SUPABASE_PUBLISHABLE_KEY`

Appliquer la migration `supabase/migrations/20261216000100_mobilis_initial_schema.sql` au projet MOBILIS dédié. **Ne pas l'appliquer au projet Supabase Gamby Solar / Grande Cascade**, qui contient déjà des données d'autres applications.

La clé publishable peut être exposée dans le navigateur avec RLS activé. Ne jamais mettre une clé `service_role` ou `sb_secret_...` dans le frontend.

## Fonctionnalités présentes
- Portail MOBILIS et navigation vers les trois métiers.
- Identités visuelles transport/livraison (vert) et immobilier (bleu nuit/or).
- Pages de présentation et formulaires de demande.
- Inscription/connexion Supabase prêtes à être activées.
- Espace client et activité récente (jeu de données d'aperçu tant que la base n'est pas branchée).
- Schéma SQL initial avec profils, rôles, véhicules, courses, livraisons, annonces, demandes et visites, RLS.

## À finaliser avant production
- Créer un projet Supabase dédié et appliquer la migration.
- Configurer les rôles administrateurs côté serveur via `app_metadata`, jamais via `user_metadata`.
- Ajouter l'interface opérationnelle chauffeur/livreur et le back-office complet.
- Ajouter les intégrations cartographiques, géolocalisation, paiement, notifications et stockage après sélection des prestataires.
- Confirmer la répartition des 10 véhicules, tarifs, zones, horaires, contrats et mentions légales.
- Remplacer les cartes immobilières de démonstration par des annonces et photos validées. Les montants et disponibilités affichés sont explicitement à confirmer.
