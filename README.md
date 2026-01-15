# Multi-Service Docker Application

A comprehensive Docker-based multi-service application demonstrating advanced Docker concepts and best practices.

## Project Overview

This project implements a real-world scenario with multiple interconnected services:

- **Frontend (React)**: Web application served via Nginx
- **Backend API (Node.js/Express)**: REST API with MongoDB and Redis integration
- **Database (MongoDB)**: Persistent data storage
- **Cache (Redis)**: Performance optimization layer
- **Reverse Proxy (Nginx)**: Request routing and load balancing

## Architecture

```
┌─────────────────────────────────────────────┐
│         Internet / Client Requests          │
└──────────────────┬──────────────────────────┘
                   │
                   ▼
        ┌──────────────────────┐
        │  Nginx Reverse Proxy │ (Port 80)
        │    (Health: 9090)    │
        └──────┬──────────┬────┘
               │          │
               ▼          ▼
        ┌──────────┐  ┌──────────┐
        │  Frontend│  │   API    │
        │ (React)  │  │(Express) │
        │ Port 3000│  │ Port 5000│
        └─────┬────┘  └────┬─────┘
              │             │
              │          ┌──┴──────┬────────┐
              │          ▼         ▼        ▼
              │      ┌──────┐  ┌───────┐  ┌─────┐
              │      │MongoDB│ │Redis  │  │Logs │
              │      │ 27017 │ │ 6379  │  │     │
              └──────┴──────┘ └───────┘  └─────┘

           ┌────────────────────────────────┐
           │    Custom Docker Network       │
           │   (172.28.0.0/16 - app-net)  │
           └────────────────────────────────┘
```

## Features Implemented

### 1. **Docker Compose Multi-Container Setup**
- 5 services defined in `docker-compose.yml`
- Service dependency management
- Automatic restart policies
- Coordinated startup and shutdown

### 2. **Custom Base Images**
- Node.js Alpine-based image for APIs
- Nginx-based image for frontend
- Shared Alpine base with common utilities

### 3. **Multi-Stage Builds**
- Frontend: Node build stage → Nginx production stage (reduces image size)
- API: Builder stage → production stage with minimal dependencies
- Optimized image sizes through layer caching

### 4. **Docker Networking**
- Custom bridge network (`app-network`)
- Fixed subnet allocation (172.28.0.0/16)
- Service DNS resolution for inter-container communication
- Network isolation from host

### 5. **Persistent Data Storage**
- **Database volumes**: `db_data`, `db_config`
- **Cache volumes**: `cache_data`
- **Log volumes**: API, web, nginx, database, cache logs
- Bind mounts to host directories for persistence

### 6. **Docker Secrets**
- `db_password.txt` for MongoDB credentials
- Secure file-based secret management
- Non-exposed in container environment by default

### 7. **Health Checks**
```yaml
All services include:
- Custom health check commands
- Configurable intervals (30s, 5s for faster checks)
- Timeouts and retry counts
- Start periods for initialization
```

### 8. **Logging Configuration**
- JSON file driver with size limits (10MB max file, 3 file rotation)
- Custom log labels per service
- Centralized logs directory
- Log aggregation utilities

### 9. **Image Size Optimization**
- Alpine Linux bases (reduces base size by 90%)
- Multi-stage builds
- Minimal node_modules using `npm ci`
- Cache layer optimization

### 10. **Build Time Optimization**
- Docker layer caching
- Dockerfile best practices
- Parallel layer builds
- Efficient COPY commands

## File Structure

```
Multi-Service Application/
├── docker-compose.yml           # Main composition file
├── init-db.js                   # MongoDB initialization
├── setup-logging.sh             # Logging setup script
├── secrets/
│   └── db_password.txt         # Database password secret
├── frontend/
│   ├── Dockerfile              # Multi-stage frontend build
│   ├── package.json
│   ├── public/
│   │   └── index.html
│   ├── src/
│   │   ├── App.js
│   │   ├── App.css
│   │   └── index.js
│   ├── nginx.conf              # Frontend nginx config
│   └── .dockerignore
├── api/
│   ├── Dockerfile              # Multi-stage API build
│   ├── package.json
│   ├── index.js                # Express application
│   ├── .env
│   └── .dockerignore
├── nginx/
│   ├── Dockerfile              # Reverse proxy
│   ├── nginx.conf              # Main nginx config
│   └── conf.d/
│       ├── default.conf        # Proxy rules
│       └── metrics.conf        # Monitoring endpoint
├── base-images/
│   ├── Dockerfile.node         # Custom Node base
│   ├── Dockerfile.frontend     # Custom Frontend base
│   └── Dockerfile.shared       # Shared utilities base
├── logs/
│   ├── manage-logs.sh          # Log management utility
│   ├── logrotate.conf          # Log rotation config
│   ├── api/                    # API logs
│   ├── web/                    # Frontend logs
│   ├── nginx/                  # Nginx logs
│   ├── db/                     # Database logs
│   └── cache/                  # Cache logs
└── volumes/
    ├── db_data/                # MongoDB data
    ├── db_config/              # MongoDB config
    └── cache_data/             # Redis data
```

## Quick Start

### Prerequisites
- Docker 20.10+
- Docker Compose 1.29+
- 4GB RAM minimum
- 10GB disk space

### Setup and Run

1. **Clone and navigate to the project**
```bash
cd "Multi-Service Application"
```

2. **Create required directories and secrets**
```bash
bash setup-logging.sh
```

3. **Build all services**
```bash
docker-compose build
```

4. **Start all services**
```bash
docker-compose up -d
```

5. **Verify services are running**
```bash
docker-compose ps
```

6. **Check service health**
```bash
# Frontend
curl http://localhost:3000/health

# API
curl http://localhost:5000/health

# Reverse Proxy
curl http://localhost/health
```

### Access the Application

- **Frontend**: http://localhost
- **API**: http://localhost/api/health
- **Nginx Metrics**: http://localhost:9090/metrics
- **Direct Services**:
  - Frontend: http://localhost:3000
  - API: http://localhost:5000

## API Endpoints

### Health Check
```bash
GET /health
Response: { status: "healthy", mongodb: "connected", redis: "connected", ... }
```

### Retrieve Data
```bash
GET /api/data
Response: { source: "cache|database", data: [...] }
```

### Create Data
```bash
POST /api/data
Body: { "title": "Item", "description": "Description" }
Response: { _id: "...", title: "Item", ... }
```

### Get Statistics
```bash
GET /api/stats
Response: { dataCount: 42, memoryUsage: {...} }
```

## Docker Features in Action

### 1. Networking
Services communicate via service names:
```javascript
// API connects to MongoDB
mongoose.connect('mongodb://db:27017/app')

// API connects to Redis
redis.createClient({ host: 'cache', port: 6379 })

// Nginx proxies to API
proxy_pass http://api:5000;
```

### 2. Health Checks
```bash
# Monitor health
docker-compose ps
# Shows STATUS: Up (healthy)
```

### 3. Logging
```bash
# View logs per service
docker-compose logs api
docker-compose logs db
docker-compose logs proxy

# Follow logs in real-time
docker-compose logs -f web

# View last 100 lines
docker-compose logs --tail=100 api
```

### 4. Volume Management
```bash
# List volumes
docker volume ls

# Inspect volume
docker volume inspect multi-service-appliction_db_data

# Access data from host
ls -la volumes/db_data/
ls -la logs/api/
```

### 5. Secrets Management
```bash
# Secrets stored in files (not in container env)
cat secrets/db_password.txt

# Used in docker-compose with `file:` syntax
```

## Performance Optimization

### 1. Image Size Reduction
```
Original Node image: 365MB
→ Node Alpine: 39MB (89% reduction)

Original Nginx: 142MB
→ Nginx Alpine: 24MB (83% reduction)

Frontend production image: ~50MB (multi-stage)
API production image: ~100MB (multi-stage)
```

### 2. Build Time Optimization
- Layer caching leverages unchanged dependencies
- Typical build time: 30-60 seconds after first build
- Cold build: 2-3 minutes

### 3. Runtime Performance
- Nginx caching headers for static assets (1 year)
- Gzip compression enabled
- Redis caching for database queries
- Connection pooling for MongoDB

## Monitoring and Management

### View Service Status
```bash
docker-compose ps
```

### View Service Logs
```bash
# All services
docker-compose logs

# Specific service
docker-compose logs api

# Follow in real-time
docker-compose logs -f proxy
```

### Execute Commands in Containers
```bash
# API container
docker-compose exec api npm list

# Database container
docker-compose exec db mongosh

# Cache container
docker-compose exec cache redis-cli
```

### Manage Logs
```bash
# Use management script (Linux/macOS)
bash logs/manage-logs.sh

# Or manually
docker logs multi-api
docker logs multi-db
docker logs multi-cache
```

## Troubleshooting

### Service Won't Start
```bash
# Check logs
docker-compose logs <service-name>

# Rebuild specific service
docker-compose build --no-cache <service-name>

# Restart service
docker-compose restart <service-name>
```

### Health Check Failing
```bash
# Verify health endpoint
docker-compose exec api curl http://localhost:5000/health

# Check Docker health status
docker inspect multi-api --format='{{json .State.Health}}'
```

### Port Already in Use
```bash
# Find process using port
lsof -i :80      # Nginx proxy
lsof -i :3000    # Frontend
lsof -i :5000    # API
lsof -i :27017   # MongoDB
lsof -i :6379    # Redis

# Modify docker-compose.yml port mappings
```

### Database Connection Issues
```bash
# Test MongoDB connection
docker-compose exec api mongosh mongodb://db:27017/app

# Test Redis connection
docker-compose exec api redis-cli -h cache ping
```

## Security Considerations

1. **Secrets Management**: Use Docker secrets for sensitive data
2. **Non-root Users**: API runs as non-root nodejs user
3. **Network Isolation**: Services communicate via private network
4. **Health Checks**: Automatic service failure detection
5. **Security Headers**: Nginx adds X-Frame-Options, X-Content-Type-Options
6. **CORS Configuration**: Frontend and API configured for cross-origin requests

## Advanced Usage

### Scale API Service
```bash
docker-compose up -d --scale api=3
```

### Update and Rebuild
```bash
# Rebuild a specific service
docker-compose build api

# Rebuild with no cache
docker-compose build --no-cache

# Bring up with updated images
docker-compose up -d --build
```

### Database Backup
```bash
# Backup MongoDB
docker-compose exec db mongodump --out /backup

# Backup volumes
tar -czf db_backup.tar.gz volumes/db_data/
```

## Cleanup

### Remove Services
```bash
# Stop all services
docker-compose down

# Remove volumes (WARNING: data loss)
docker-compose down -v

# Remove everything including images
docker-compose down -v --remove-orphans --rmi all
```

### Prune Unused Resources
```bash
# Remove unused containers
docker container prune

# Remove unused images
docker image prune

# Remove unused volumes
docker volume prune

# Remove unused networks
docker network prune

# Full cleanup
docker system prune -a
```

## Contributing

To extend this project:

1. Add new services to `docker-compose.yml`
2. Create Dockerfile with multi-stage build
3. Add health checks
4. Configure logging drivers
5. Add volumes for persistent data
6. Update nginx proxy configuration

## Best Practices Demonstrated

✅ Multi-stage builds for minimal image sizes
✅ Alpine Linux for security and size
✅ Non-root users in containers
✅ Health checks for all services
✅ Centralized logging with rotation
✅ Docker secrets for sensitive data
✅ Custom networks for service isolation
✅ Volume management for persistence
✅ Environment-specific configurations
✅ Comprehensive error handling
✅ Security headers and CORS setup
✅ Resource limits and optimization
✅ Graceful shutdown handling
✅ Comprehensive documentation

## License

This project is provided as an educational example of Docker best practices.

## Support

For issues and questions, refer to the troubleshooting section or check Docker documentation at https://docs.docker.com/
