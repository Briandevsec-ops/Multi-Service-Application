# Docker Compose Architecture and Networking Guide

## Network Topology

```
┌─────────────────────────────────────────────────────────┐
│                    Host System                          │
│                   (Docker Daemon)                       │
├─────────────────────────────────────────────────────────┤
│                                                         │
│  ┌─────────────────────────────────────────────────┐   │
│  │    Docker Bridge Network: app-network           │   │
│  │    Subnet: 172.28.0.0/16                        │   │
│  │                                                 │   │
│  │  ┌──────────────────────────────────────────┐  │   │
│  │  │  Services (DNS resolution enabled):      │  │   │
│  │  │                                          │  │   │
│  │  │  proxy (nginx-lb)                        │  │   │
│  │  │  web (frontend-react)                    │  │   │
│  │  │  api (backend-express)                   │  │   │
│  │  │  db (mongodb)                            │  │   │
│  │  │  cache (redis)                           │  │   │
│  │  └──────────────────────────────────────────┘  │   │
│  │                                                 │   │
│  └─────────────────────────────────────────────────┘   │
│                                                         │
└─────────────────────────────────────────────────────────┘

Port Mappings (Host -> Container):
- 80:80           (Nginx Proxy)
- 9090:9090       (Nginx Metrics)
- 3000:3000       (Frontend)
- 5000:5000       (API)
- 27017:27017     (MongoDB)
- 6379:6379       (Redis)
```

## Service Communication

### Service Names as DNS
Each service is accessible via its service name:

```javascript
// From API container
mongodb://db:27017/app        // Connects to MongoDB
redis.createClient({host: 'cache', port: 6379})  // Connects to Redis

// From Nginx container
proxy_pass http://web:3000    // Proxies to Frontend
proxy_pass http://api:5000    // Proxies to API
```

### Internal vs External Access

```yaml
# Internal (via network)
api-to-db: mongodb://db:27017
api-to-cache: redis://cache:6379
nginx-to-web: http://web:3000
nginx-to-api: http://api:5000

# External (from host)
frontend: http://localhost:3000
api: http://localhost:5000
database: mongodb://localhost:27017
cache: redis://localhost:6379
```

## Volume Management

### Volume Types

1. **Named Volumes** (Recommended for data)
   ```yaml
   volumes:
     db_data:
       driver: local
   ```
   - Managed by Docker
   - Persist across container restarts
   - Backed up independently

2. **Bind Mounts** (For logs and backups)
   ```yaml
   volumes:
     - ./logs/api:/var/log/app
   ```
   - Direct host directory mapping
   - Useful for logs and configuration
   - Easier to access and manage

### Volume Persistence

```bash
# Create persistent data
docker-compose up -d
# Add data to database/cache
# ...
docker-compose down

# Data persists - bring up again
docker-compose up -d
# Data is still there!
```

## Service Dependencies and Health Checks

### Dependency Order
```yaml
depends_on:
  db:
    condition: service_healthy    # Wait for DB to be healthy
  cache:
    condition: service_healthy    # Wait for cache to be healthy
```

### Health Check Configuration
```yaml
healthcheck:
  test: ["CMD", "curl", "-f", "http://localhost:5000/health"]
  interval: 30s          # Check every 30 seconds
  timeout: 10s           # Timeout after 10 seconds
  retries: 3             # Unhealthy after 3 failures
  start_period: 10s      # Give 10 seconds to start before checking
```

### Health States
- **Starting**: Initial period before first check
- **Healthy**: Service passed health check
- **Unhealthy**: Service failed health check
- **None**: No health check configured

## Logging Architecture

### Logging Driver: json-file
```yaml
logging:
  driver: "json-file"
  options:
    max-size: "10m"        # Max 10MB per file
    max-file: "3"          # Keep 3 rotated files
    labels: "service=api"  # Add service label
```

### Log Locations
```
logs/
├── api/                    # API logs (mounted volume)
├── web/                    # Frontend logs (mounted volume)
├── nginx/                  # Reverse proxy logs (mounted volume)
├── db/                     # Database logs (mounted volume)
└── cache/                  # Cache logs (mounted volume)
```

### Accessing Logs
```bash
# Real-time logs
docker-compose logs -f api

# Specific number of lines
docker-compose logs --tail=100 db

# All services
docker-compose logs

# Export to file
docker-compose logs > all-logs.txt
```

## Secrets Management

### Storage
```
secrets/
└── db_password.txt        # File-based secret
```

### Usage in Compose
```yaml
secrets:
  db_password:
    file: ./secrets/db_password.txt

services:
  db:
    environment:
      - MONGO_INITDB_ROOT_PASSWORD_FILE=/run/secrets/db_password
    secrets:
      - db_password
```

### Security Notes
- Secrets not exposed as environment variables
- Mounted as temporary files in `/run/secrets/`
- Only readable by the service that needs them
- Automatically removed when container stops

## Resource Limits

### CPU and Memory Allocation
```yaml
deploy:
  resources:
    limits:
      cpus: '1'              # Max 1 CPU core
      memory: 512M           # Max 512MB memory
    reservations:
      cpus: '0.5'            # Reserve 0.5 CPU
      memory: 256M           # Reserve 256MB
```

### Monitor Resource Usage
```bash
docker stats

# Output:
# CONTAINER    CPU %    MEM USAGE / LIMIT
# multi-api    0.5%     45.2M / 512M
# multi-db     1.2%     180M / 1024M
# multi-cache  0.1%     15M / 256M
```

## Networking Modes

### Bridge (Default)
- Private network for containers
- Services communicate by name
- Port mapping for host access
- Recommended for multi-container setups

### Custom Bridge Network
```yaml
networks:
  app-network:
    driver: bridge
    driver_opts:
      com.docker.network.bridge.name: br-app-network
    ipam:
      config:
        - subnet: 172.28.0.0/16
```

### Network Isolation
```bash
# Containers on app-network can reach each other
docker-compose exec api curl http://web:3000

# External containers cannot reach app-network
# Unless explicitly exposed via port mapping
```

## Container Restart Policies

```yaml
restart: unless-stopped      # Restart unless manually stopped
# Options:
# - no: Don't restart
# - always: Always restart
# - unless-stopped: Restart unless explicitly stopped
# - on-failure: Restart on failure (with optional max-retries)
```

## Docker Compose File Overrides

### Base Configuration
```bash
docker-compose.yml           # Production configuration
```

### Development Overrides
```bash
docker-compose -f docker-compose.yml \
  -f docker-compose.dev.yml up
# Enables: hot reload, debugging, live logs
```

### Production Configuration
```bash
docker-compose -f docker-compose.yml \
  -f docker-compose.prod.yml up -d
# Enables: resource limits, health optimization
```

## Initialization and Seeding

### Database Initialization
```yaml
volumes:
  - ./init-db.js:/docker-entrypoint-initdb.d/init.js:ro
```

### Process
1. Container starts
2. Initialization scripts run (in `/docker-entrypoint-initdb.d/`)
3. Database is ready with initial data
4. Service becomes healthy

## Updating Services

### In-Place Update
```bash
# Modify docker-compose.yml
docker-compose up -d

# Docker pulls new images and recreates containers
# Volumes persist, data is preserved
```

### Complete Rebuild
```bash
docker-compose down -v      # Remove everything
docker-compose build        # Fresh build
docker-compose up -d        # Fresh start
```

## Monitoring and Debugging

### Inspect Service
```bash
docker-compose exec api sh

# Inside container:
ps aux                       # View processes
netstat -tulpn              # View network connections
env                         # View environment variables
```

### Network Diagnostics
```bash
# Test DNS resolution
docker-compose exec api ping db
docker-compose exec api ping cache
docker-compose exec api ping web

# Check network configuration
docker network inspect multi-service-appliction_app-network
```

### Performance Analysis
```bash
# Monitor in real-time
docker stats --no-stream

# See historical resource usage
docker logs [container-id]
```

## Best Practices

1. **Use service names** for internal communication
2. **Map only necessary ports** to host
3. **Configure health checks** for all services
4. **Use named volumes** for persistent data
5. **Set resource limits** to prevent resource exhaustion
6. **Implement proper logging** for debugging
7. **Use secrets** for sensitive data
8. **Document dependencies** between services
9. **Test failover scenarios** regularly
10. **Monitor resource usage** continuously

## Troubleshooting Checklist

- ✓ Service won't connect to dependency: Check service name and port
- ✓ Port already in use: Change mapping in docker-compose.yml
- ✓ Data lost after restart: Verify volume configuration
- ✓ Health check failing: Check service and debug with logs
- ✓ High resource usage: Implement resource limits
- ✓ Network issues: Verify custom network configuration
- ✓ Secrets not accessible: Check secrets mounting in compose
- ✓ Logging issues: Verify logging driver and paths
