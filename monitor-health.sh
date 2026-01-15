#!/bin/bash

# Health check monitoring script
# Continuously monitors service health and generates alerts

set -e

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Configuration
CHECK_INTERVAL=30
ALERT_LOG="$PROJECT_ROOT/logs/health-alerts.log"

log_alert() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$ALERT_LOG"
}

check_service_health() {
    local service=$1
    local container=$2
    local endpoint=$3
    
    if docker exec "$container" curl -s -f "$endpoint" > /dev/null 2>&1; then
        return 0
    else
        return 1
    fi
}

monitor_health() {
    echo "Starting health monitoring (Check interval: ${CHECK_INTERVAL}s)..."
    echo "Press Ctrl+C to stop"
    
    while true; do
        echo ""
        echo "=== Health Check at $(date '+%Y-%m-%d %H:%M:%S') ==="
        
        # Check each service
        services=(
            "api:multi-api:http://localhost:5000/health"
            "web:multi-web:http://localhost:3000/health"
            "db:multi-db:http://localhost:27017"
            "cache:multi-cache:redis-cli -c PING"
            "proxy:multi-proxy:http://localhost/health"
        )
        
        for service_info in "${services[@]}"; do
            IFS=':' read -r service container endpoint <<< "$service_info"
            
            if docker ps --format '{{.Names}}' | grep -q "^${container}$"; then
                if check_service_health "$service" "$container" "$endpoint"; then
                    echo -e "${GREEN}✓${NC} $service: healthy"
                else
                    echo -e "${RED}✗${NC} $service: unhealthy"
                    log_alert "ALERT: Service $service is unhealthy"
                fi
            else
                echo -e "${YELLOW}○${NC} $service: not running"
                log_alert "WARNING: Service $service is not running"
            fi
        done
        
        sleep "$CHECK_INTERVAL"
    done
}

# Main execution
if [ "${BASH_SOURCE[0]}" = "${0}" ]; then
    monitor_health
fi
