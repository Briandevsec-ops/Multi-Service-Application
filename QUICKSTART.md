# Quick Start Guide

## Prerequisites
- Docker 20.10+
- Docker Compose 1.29+
- 4GB RAM
- 10GB disk space

## One-Time Setup

### 1. Navigate to Project Directory
```bash
cd "Multi-Service Application"
```

### 2. Create Required Directories and Secrets
```bash
bash setup-logging.sh
```

### 3. Build All Services
```bash
docker-compose build
```

This builds:
- Frontend (React with Nginx)
- API (Node.js Express)
- Reverse Proxy (Nginx)
- Uses pre-built MongoDB and Redis images

**First build time**: 2-3 minutes
**Subsequent builds**: 30-60 seconds (using cache)

## Running the Application

### Start All Services
```bash
docker-compose up -d
```

### Verify Services Are Running
```bash
docker-compose ps
```

Expected output:
```
NAME             STATUS              PORTS
multi-proxy      Up (healthy)        0.0.0.0:80->80/tcp
multi-web        Up (healthy)        0.0.0.0:3000->3000/tcp
multi-api        Up (healthy)        0.0.0.0:5000->5000/tcp
multi-db         Up (healthy)        0.0.0.0:27017->27017/tcp
multi-cache      Up (healthy)        0.0.0.0:6379->6379/tcp
```

Wait 10-15 seconds for all services to become healthy after startup.

## Access the Application

### Frontend
- URL: http://localhost
- Direct: http://localhost:3000

### API
- Health: http://localhost:5000/health
- Via Proxy: http://localhost/api/health

### Nginx Metrics
- URL: http://localhost:9090/metrics

## Common Commands

### View Service Logs
```bash
# All services
docker-compose logs

# Specific service
docker-compose logs api
docker-compose logs db

# Follow logs in real-time
docker-compose logs -f web

# Last 100 lines
docker-compose logs --tail=100 api
```

### Restart Services
```bash
# Restart all
docker-compose restart

# Restart specific service
docker-compose restart api
```

### Stop Services
```bash
# Stop all (data persists)
docker-compose stop

# Stop specific service
docker-compose stop web
```

### Remove Services (WARNING: Data Loss)
```bash
# Remove containers (data persists in volumes)
docker-compose down

# Remove containers AND volumes (DATA LOSS)
docker-compose down -v
```

## Using Management Script (Linux/macOS)

### Make Script Executable
```bash
chmod +x docker-app.sh
```

### Commands
```bash
# Initialize project
./docker-app.sh init

# Build services
./docker-app.sh build

# Start services
./docker-app.sh start

# Stop services
./docker-app.sh stop

# View status
./docker-app.sh status

# View logs
./docker-app.sh logs api

# Health check
./docker-app.sh health

# Connect to services
./docker-app.sh db     # MongoDB shell
./docker-app.sh cache  # Redis shell
./docker-app.sh api    # API container shell

# Clean up
./docker-app.sh clean
```

## Testing API Endpoints

### Test Health Endpoint
```bash
curl http://localhost:5000/health
```

Response:
```json
{
  "status": "healthy",
  "mongodb": "connected",
  "redis": "connected",
  "timestamp": "2024-01-13T10:30:00Z",
  "uptime": 45.2
}
```

### Fetch Data
```bash
curl http://localhost:5000/api/data
```

### Create New Data
```bash
curl -X POST http://localhost:5000/api/data \
  -H "Content-Type: application/json" \
  -d '{"title": "New Item", "description": "Item description"}'
```

### Get Statistics
```bash
curl http://localhost:5000/api/stats
```

## Troubleshooting

### Services Not Starting
```bash
# Check logs
docker-compose logs

# Rebuild without cache
docker-compose build --no-cache

# Restart
docker-compose restart
```

### Port Already in Use
```bash
# Find what's using the port (Linux/macOS)
lsof -i :80    # Nginx proxy
lsof -i :3000  # Frontend
lsof -i :5000  # API
lsof -i :27017 # MongoDB
lsof -i :6379  # Redis

# Change ports in docker-compose.yml
```

### Database Connection Error
```bash
# Test MongoDB connection
docker-compose exec api mongosh mongodb://db:27017/app

# Test Redis connection
docker-compose exec api redis-cli -h cache ping
```

### Health Check Failing
```bash
# Check specific service health
docker inspect multi-api --format='{{json .State.Health}}'

# Manually test endpoint
docker-compose exec api curl http://localhost:5000/health
```

## Development Mode

For development with live code reloading:

```bash
docker-compose -f docker-compose.yml -f docker-compose.dev.yml up
```

This enables:
- Hot code reloading for API
- Volume mounts for source code
- Node.js debugging on port 9229
- Direct database/cache access

## Production Deployment

For production with resource limits:

```bash
docker-compose -f docker-compose.yml -f docker-compose.prod.yml up -d
```

Features:
- CPU and memory limits
- Always restart policy
- Optimized resource allocation

## Monitoring

### Real-Time Health Monitoring
```bash
bash monitor-health.sh
```

### View System Resource Usage
```bash
docker stats
```

### Check Image Sizes
```bash
docker images | grep multi
```

## Cleanup

### Stop and Remove Containers
```bash
docker-compose down
```

### Remove All Containers and Volumes
```bash
docker-compose down -v
```

### Remove Unused Resources
```bash
docker system prune -a
```

## Next Steps

1. **Review Architecture**: See README.md for detailed architecture
2. **Explore Configuration**: Check docker-compose.yml for all settings
3. **Read Code**: Frontend code in `frontend/src/`, API in `api/`
4. **Study Dockerfiles**: Examples of multi-stage builds and optimizations
5. **Learn Logging**: Check logs configuration and monitoring scripts

## Additional Resources

- [Docker Documentation](https://docs.docker.com/)
- [Docker Compose Documentation](https://docs.docker.com/compose/)
- [MongoDB Docker Hub](https://hub.docker.com/_/mongo)
- [Redis Docker Hub](https://hub.docker.com/_/redis)
- [Nginx Docker Hub](https://hub.docker.com/_/nginx)
- [Node.js Docker Hub](https://hub.docker.com/_/node)

## Getting Help

### Check Logs
```bash
docker-compose logs [service-name]
```

### Execute Commands
```bash
docker-compose exec [service-name] [command]
```

### Inspect Containers
```bash
docker inspect [container-id/name]
```

### View System Events
```bash
docker events
```

---

**Happy coding!** For more information, see README.md and OPTIMIZATION.md
