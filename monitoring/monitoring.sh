#!/bin/bash
# Script de gestion de la stack de monitoring

set -e

# Couleurs pour l'affichage
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Fonctions d'affichage
info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Vérifier que kubectl est disponible
check_kubectl() {
    if ! command -v kubectl &> /dev/null; then
        error "kubectl n'est pas installé ou n'est pas dans le PATH"
        exit 1
    fi
}

# Déployer la stack de monitoring
deploy() {
    info "Déploiement de la stack de monitoring..."
    
    # Vérifier si le namespace existe déjà
    if kubectl get namespace monitoring &> /dev/null; then
        warning "Le namespace monitoring existe déjà"
        read -p "Voulez-vous continuer ? (y/N) " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            exit 1
        fi
    fi
    
    # Créer le namespace
    info "Création du namespace..."
    kubectl apply -f k8s/00-namespace.yaml
    
    # Déployer Prometheus
    info "Déploiement de Prometheus..."
    kubectl apply -f k8s/01-prometheus-config.yaml
    kubectl apply -f k8s/02-prometheus-rbac.yaml
    kubectl apply -f k8s/03-prometheus-deployment.yaml
    
    # Déployer les exporters
    info "Déploiement des exporters..."
    kubectl apply -f k8s/04-node-exporter.yaml
    kubectl apply -f k8s/05-kube-state-metrics.yaml
    
    # Créer la ConfigMap des dashboards
    info "Création de la ConfigMap des dashboards..."
    kubectl create configmap grafana-dashboards \
        --from-file=dashboards/ \
        --namespace=monitoring \
        --dry-run=client -o yaml | kubectl apply -f -
    
    # Déployer Grafana
    info "Déploiement de Grafana..."
    kubectl apply -f k8s/06-grafana-config.yaml
    kubectl apply -f k8s/07-grafana-deployment.yaml
    
    # Attendre que les pods soient prêts
    info "Attente du démarrage des pods..."
    kubectl wait --for=condition=ready pod -l app=prometheus -n monitoring --timeout=300s
    kubectl wait --for=condition=ready pod -l app=grafana -n monitoring --timeout=300s
    
    success "Stack de monitoring déployée avec succès !"
    
    # Afficher les informations d'accès
    show_access_info
}

# Supprimer la stack de monitoring
delete() {
    warning "Suppression de la stack de monitoring..."
    read -p "Êtes-vous sûr ? Cette action est irréversible. (y/N) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
    
    info "Suppression du namespace monitoring..."
    kubectl delete namespace monitoring
    
    success "Stack de monitoring supprimée"
}

# Afficher le statut
status() {
    info "État de la stack de monitoring :"
    echo ""
    
    info "Pods :"
    kubectl get pods -n monitoring
    echo ""
    
    info "Services :"
    kubectl get svc -n monitoring
    echo ""
    
    info "Ingress :"
    kubectl get ingress -n monitoring
    echo ""
    
    info "ConfigMaps :"
    kubectl get configmap -n monitoring
}

# Afficher les logs
logs() {
    local component=$1
    
    if [ -z "$component" ]; then
        error "Spécifiez un composant: prometheus, grafana, node-exporter, kube-state-metrics"
        exit 1
    fi
    
    case $component in
        prometheus)
            info "Logs Prometheus :"
            kubectl logs -n monitoring -l app=prometheus --tail=100 -f
            ;;
        grafana)
            info "Logs Grafana :"
            kubectl logs -n monitoring -l app=grafana --tail=100 -f
            ;;
        node-exporter)
            info "Logs Node Exporter :"
            kubectl logs -n monitoring -l app=node-exporter --tail=100 -f
            ;;
        kube-state-metrics)
            info "Logs Kube-State-Metrics :"
            kubectl logs -n monitoring -l app=kube-state-metrics --tail=100 -f
            ;;
        *)
            error "Composant inconnu: $component"
            exit 1
            ;;
    esac
}

# Redémarrer un composant
restart() {
    local component=$1
    
    if [ -z "$component" ]; then
        error "Spécifiez un composant: prometheus, grafana, node-exporter, kube-state-metrics, all"
        exit 1
    fi
    
    case $component in
        prometheus)
            info "Redémarrage de Prometheus..."
            kubectl rollout restart deployment/prometheus -n monitoring
            ;;
        grafana)
            info "Redémarrage de Grafana..."
            kubectl rollout restart deployment/grafana -n monitoring
            ;;
        node-exporter)
            info "Redémarrage de Node Exporter..."
            kubectl rollout restart daemonset/node-exporter -n monitoring
            ;;
        kube-state-metrics)
            info "Redémarrage de Kube-State-Metrics..."
            kubectl rollout restart deployment/kube-state-metrics -n monitoring
            ;;
        all)
            info "Redémarrage de tous les composants..."
            kubectl rollout restart deployment/prometheus -n monitoring
            kubectl rollout restart deployment/grafana -n monitoring
            kubectl rollout restart daemonset/node-exporter -n monitoring
            kubectl rollout restart deployment/kube-state-metrics -n monitoring
            ;;
        *)
            error "Composant inconnu: $component"
            exit 1
            ;;
    esac
    
    success "Redémarrage effectué"
}

# Mettre à jour les dashboards
update_dashboards() {
    info "Mise à jour des dashboards Grafana..."
    
    kubectl create configmap grafana-dashboards \
        --from-file=dashboards/ \
        --namespace=monitoring \
        --dry-run=client -o yaml | kubectl apply -f -
    
    info "Redémarrage de Grafana..."
    kubectl rollout restart deployment/grafana -n monitoring
    
    success "Dashboards mis à jour"
}

# Afficher les informations d'accès
show_access_info() {
    echo ""
    info "=== Informations d'accès ==="
    echo ""
    
    # Récupérer l'IP du nœud
    NODE_IP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}')
    
    success "Grafana :"
    echo "  - URL NodePort: http://${NODE_IP}:30300"
    echo "  - URL Ingress:  http://grafana.maurer.local"
    echo "  - Username:     admin"
    echo "  - Password:     (défini dans ansible/group_vars/all.yml)"
    echo ""
    
    success "Prometheus :"
    echo "  - URL interne:  http://prometheus.monitoring.svc.cluster.local:9090"
    echo "  - Port-forward: kubectl port-forward -n monitoring svc/prometheus 9090:9090"
    echo ""
}

# Port-forward vers Prometheus
portforward_prometheus() {
    info "Port-forward vers Prometheus sur le port 9090..."
    kubectl port-forward -n monitoring svc/prometheus 9090:9090
}

# Port-forward vers Grafana (utile pour debug local)
portforward_grafana() {
    info "Port-forward vers Grafana sur le port 3000..."
    kubectl port-forward -n monitoring svc/grafana 3000:3000
}

# Afficher l'aide
show_help() {
    cat << EOF
Usage: $0 [command] [options]

Commandes disponibles:
    deploy              Déployer la stack de monitoring complète
    delete              Supprimer la stack de monitoring
    status              Afficher l'état de la stack
    logs <component>    Afficher les logs d'un composant
                        Composants: prometheus, grafana, node-exporter, kube-state-metrics
    restart <component> Redémarrer un composant
                        Composants: prometheus, grafana, node-exporter, kube-state-metrics, all
    update-dashboards   Mettre à jour les dashboards Grafana
    info                Afficher les informations d'accès
    pf-prometheus       Port-forward vers Prometheus (port 9090)
    pf-grafana          Port-forward vers Grafana (port 3000)
    help                Afficher cette aide

Exemples:
    $0 deploy
    $0 status
    $0 logs grafana
    $0 restart prometheus
    $0 update-dashboards

EOF
}

# Main
main() {
    # Se déplacer dans le répertoire monitoring
    SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
    cd "$SCRIPT_DIR"
    
    # Vérifier kubectl
    check_kubectl
    
    # Parser les arguments
    case "${1:-help}" in
        deploy)
            deploy
            ;;
        delete)
            delete
            ;;
        status)
            status
            ;;
        logs)
            logs "$2"
            ;;
        restart)
            restart "$2"
            ;;
        update-dashboards)
            update_dashboards
            ;;
        info)
            show_access_info
            ;;
        pf-prometheus)
            portforward_prometheus
            ;;
        pf-grafana)
            portforward_grafana
            ;;
        help|--help|-h)
            show_help
            ;;
        *)
            error "Commande inconnue: $1"
            echo ""
            show_help
            exit 1
            ;;
    esac
}

# Exécuter le script
main "$@"
