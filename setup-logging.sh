#!/bin/bash

# Logging and monitoring configuration
# Configure logging drivers and monitoring for all services

set -e

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Create required directories
create_directories() {
    echo "Creating required directories..."
    mkdir -p "$PROJECT_ROOT/volumes/db_data"
    mkdir -p "$PROJECT_ROOT/volumes/db_config"
    mkdir -p "$PROJECT_ROOT/volumes/cache_data"
    mkdir -p "$PROJECT_ROOT/logs/api"
    mkdir -p "$PROJECT_ROOT/logs/web"
    mkdir -p "$PROJECT_ROOT/logs/nginx"
    mkdir -p "$PROJECT_ROOT/logs/db"
    mkdir -p "$PROJECT_ROOT/logs/cache"
    mkdir -p "$PROJECT_ROOT/secrets"
    
    # Set proper permissions
    chmod -R 755 "$PROJECT_ROOT/logs"
    chmod -R 755 "$PROJECT_ROOT/volumes"
    chmod 600 "$PROJECT_ROOT/secrets/db_password.txt"
    
    echo "Directories created successfully!"
}

# Setup log rotation
setup_log_rotation() {
    echo "Setting up log rotation..."
    
    # Create logrotate configuration
    cat > "$PROJECT_ROOT/logs/docker-logrotate" << 'EOF'
/var/log/docker-containers/multi-*/*.log {
    daily
    rotate 14
    missingok
    notifempty
    compress
    delaycompress
    copytruncate
}
EOF
    
    echo "Log rotation configuration created at $PROJECT_ROOT/logs/docker-logrotate"
}

# Setup monitoring script
setup_monitoring() {
    echo "Setting up monitoring utilities..."
    
    # Make management scripts executable
    chmod +x "$PROJECT_ROOT/logs/manage-logs.sh" 2>/dev/null || true
    
    echo "Monitoring utilities are ready!"
}

# Main execution
main() {
    echo "=== Docker Logging and Monitoring Setup ==="
    create_directories
    setup_log_rotation
    setup_monitoring
    echo "Setup completed successfully!"
}

# Run main function
if [ "${BASH_SOURCE[0]}" = "${0}" ]; then
    main
fi
