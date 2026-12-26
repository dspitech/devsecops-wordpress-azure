# Politique de securite

## Signaler une vulnerabilite

Ne creez pas de ticket public. Utilisez la fonction "Report a vulnerability" de l'onglet Security
du depot GitHub, ou contactez directement les proprietaires du depot (voir `.github/CODEOWNERS`).

## Versions supportees

Seule la branche `main` est maintenue.

## Bonnes pratiques attendues pour toute contribution

- Aucun secret dans le depot (le pipeline Gitleaks bloque les fusions concernees).
- Toute image doit passer le scan Trivy sans vulnerabilite CRITICAL ou HIGH corrigeable.
- Toute modification de l'infrastructure passe par une Pull Request relue par un CODEOWNER.
