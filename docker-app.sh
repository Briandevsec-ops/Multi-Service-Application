#!/bin/bash

# Comprehensive Docker management script
# Provides utilities for building, running, and managing the multi-service application

set -e

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COMPOSE_FILE="$PROJECT_ROOT/docker-compose.yml"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Logging functions
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_debug() {
    echo -e "${BLUE}[DEBUG]${NC} $1"
}

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check Docker
    if ! command -v docker &> /dev/null; then
        log_error "Docker is not installed"
        return 1
    fi
    log_debug "Docker found: $(docker --version)"
    
    # Check Docker Compose
    if ! command -v docker-compose &> /dev/null; then
        log_error "Docker Compose is not installed"
        return 1
    fi
    log_debug "Docker Compose found: $(docker-compose --version)"
    
    log_info "All prerequisites met"
    return 0
}

# Initialize project
init_project() {
    log_info "Initializing project..."
    
    # Create required directories
    mkdir -p "$PROJECT_ROOT/volumes/db_data"
    mkdir -p "$PROJECT_ROOT/volumes/db_config"
    mkdir -p "$PROJECT_ROOT/volumes/cache_data"
    mkdir -p "$PROJECT_ROOT/logs/api"
    mkdir -p "$PROJECT_ROOT/logs/web"
    mkdir -p "$PROJECT_ROOT/logs/nginx"
    mkdir -p "$PROJECT_ROOT/logs/db"
    mkdir -p "$PROJECT_ROOT/logs/cache"
    mkdir -p "$PROJECT_ROOT/secrets"
    
    # Create secrets if not present
    if [ ! -f "$PROJECT_ROOT/secrets/db_password.txt" ]; then
        echo "SecurePassword123!@#" > "$PROJECT_ROOT/secrets/db_password.txt"
        chmod 600 "$PROJECT_ROOT/secrets/db_password.txt"
        log_info "Created database password secret"
    fi
    
    # Set permissions
    chmod -R 755 "$PROJECT_ROOT/logs"
    chmod -R 755 "$PROJECT_ROOT/volumes"
    
    log_info "Project initialization completed"
}

# Build services
build_services() {
    local service=$1
    if [ -z "$service" ]; then
        log_info "Building all services..."
        docker-compose -f "$COMPOSE_FILE" build
    else
        log_info "Building $service service..."
        docker-compose -f "$COMPOSE_FILE" build "$service"
    fi
}

# Start services
start_services() {
    log_info "Starting all services..."
    docker-compose -f "$COMPOSE_FILE" up -d
    log_info "Services started. Waiting for health checks..."
    sleep 5
    docker-compose -f "$COMPOSE_FILE" ps
}

# Stop services
stop_services() {
    log_info "Stopping all services..."
    docker-compose -f "$COMPOSE_FILE" stop
    log_info "Services stopped"
}

# Restart services
restart_services() {
    local service=$1
    if [ -z "$service" ]; then
        log_info "Restarting all services..."
        docker-compose -f "$COMPOSE_FILE" restart
    else
        log_info "Restarting $service service..."
        docker-compose -f "$COMPOSE_FILE" restart "$service"
    fi
}

# View status
status_services() {
    log_info "Service status:"
    docker-compose -f "$COMPOSE_FILE" ps
}

# View logs
view_logs() {
    local service=$1
    local lines=${2:-100}
    
    if [ -z "$service" ]; then
        docker-compose -f "$COMPOSE_FILE" logs --tail=$lines -f
    else
        docker-compose -f "$COMPOSE_FILE" logs --tail=$lines -f "$service"
    fi
}

# Clean up
cleanup() {
    log_warn "This will remove all containers, volumes, and networks"
    read -p "Are you sure? (yes/no): " confirm
    
    if [ "$confirm" = "yes" ]; then
        log_info "Stopping and removing services..."
        docker-compose -f "$COMPOSE_FILE" down -v
        log_info "Cleanup completed"
    else
        log_info "Cleanup cancelled"
    fi
}

# Run health checks
health_check() {
    log_info "Running health checks..."
    
    services=("web" "api" "db" "cache" "proxy")
    
    for service in "${services[@]}"; do
        if docker-compose -f "$COMPOSE_FILE" exec -T $service true &>/dev/null; then
            health=$(docker inspect multi-$service --format='{{json .State.Health.Status}}' 2>/dev/null || echo '"unknown"')
            log_info "$service health status: $health"
        else
            log_error "$service is not running"
        fi
    done
}

# View metrics
view_metrics() {
    log_info "Fetching Nginx metrics..."
    curl -s http://localhost:9090/metrics | head -20
}

# Database shell access
db_shell() {
    log_info "Connecting to MongoDB..."
    docker-compose -f "$COMPOSE_FILE" exec db mongosh
}

# Cache shell access
cache_shell() {
    log_info "Connecting to Redis..."
    docker-compose -f "$COMPOSE_FILE" exec cache redis-cli
}

# API shell access
api_shell() {
    log_info "Connecting to API container..."
    docker-compose -f "$COMPOSE_FILE" exec api sh
}

# Show help
show_help() {
    cat << EOF
${BLUE}=== Multi-Service Docker Application Manager ===${NC}

Usage: $(basename "$0") [COMMAND] [OPTIONS]

Commands:
    init                Initialize project (create directories, secrets)
    build [SERVICE]     Build all or specific service
    start               Start all services
    stop                Stop all services
    restart [SERVICE]   Restart all or specific service
    status              Show service status
    logs [SERVICE]      View logs (follow by default)
    health              Run health checks
    metrics             View Nginx metrics
    db                  Connect to MongoDB shell
    cache               Connect to Redis shell
    api                 Connect to API container shell
    clean               Remove all containers and volumes
    help                Show this help message

Examples:
    $(basename "$0") init
    $(basename "$0") build
    $(basename "$0") start
    $(basename "$0") logs api
    $(basename "$0") restart web
    $(basename "$0") health

${YELLOW}Note: Run with sudo if Docker requires elevated privileges${NC}
EOF
}

# Main menu
main() {
    if [ $# -eq 0 ]; then
        show_help
        exit 0
    fi
    
    case "$1" in
        init)
            check_prerequisites && init_project
            ;;
        build)
            check_prerequisites && build_services "$2"
            ;;
        start)
            check_prerequisites && start_services
            ;;
        stop)
            check_prerequisites && stop_services
            ;;
        restart)
            check_prerequisites && restart_services "$2"
            ;;
        status)
            check_prerequisites && status_services
            ;;
        logs)
            check_prerequisites && view_logs "$2" "$3"
            ;;
        health)
            check_prerequisites && health_check
            ;;
        metrics)
            check_prerequisites && view_metrics
            ;;
        db)
            check_prerequisites && db_shell
            ;;
        cache)
            check_prerequisites && cache_shell
            ;;
        api)
            check_prerequisites && api_shell
            ;;
        clean)
            check_prerequisites && cleanup
            ;;
        help|--help|-h)
            show_help
            ;;
        *)
            log_error "Unknown command: $1"
            show_help
            exit 1
            ;;
    esac
}

# Execute main
main "$@"
