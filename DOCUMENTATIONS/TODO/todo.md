- Deployer la HA des applications addressbook (API, frontend, base de données) sur le cluster de production.
- Ajouter les tests de la HA pour la demonstration. 

- Preparer des tests manuels a montrer avec chaos testing (ex: suppression d'un pod, d'un node, etc.) et montrer la restauration avec Velero.
- Ajouter des tests de montée en charge (ex: avec k6) pour montrer la résilience de l'application et la scalabilité du cluster.

- Integrrer vault pour la gestion des secrets et montrer comment les secrets sont utilisés dans les applications addressbook.

- Ajouter des lint dans le pipeline CI/CD pour vérifier la qualité du code et la conformité aux bonnes pratiques Kubernetes (ex: avec kube-linter, kube-score, etc.).

- Ajouter des tests pour montrer dans la video que l'application addressbook est bien fonctionnelle avant et après les tests de chaos engineering.

- Montrer la restoration de l'application addressbook après une simulation de panne (ex: suppression d'un pod, d'un node, etc.) en utilisant Velero pour restaurer à partir d'une sauvegarde.