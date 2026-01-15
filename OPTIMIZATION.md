# Docker image optimization guide

## Image Size Optimization Strategies

### 1. Use Alpine Linux
- Standard Node.js: ~365MB
- Node Alpine: ~39MB (89% reduction)

### 2. Multi-Stage Builds
Frontend example:
```dockerfile
# Stage 1: Build (includes build tools)
FROM node:18-alpine AS builder
RUN npm ci
RUN npm run build

# Stage 2: Production (only runtime)
FROM nginx:alpine
COPY --from=builder /app/build /usr/share/nginx/html
```

Benefits:
- Build dependencies not included in final image
- Typically 50-70% smaller than single-stage
- Faster deployment

### 3. Layer Ordering
```dockerfile
# Large, frequently changing layers last
FROM node:18-alpine
RUN apk add --no-cache curl     # Small, stable
WORKDIR /app
COPY package*.json ./           # Small, stable
RUN npm ci                       # Large, less frequent
COPY . .                        # Large, frequently changes
RUN npm run build              # Must be last
```

### 4. Minimize npm Dependencies
```bash
npm ci --only=production  # Exclude dev dependencies
npm cache clean --force   # Remove cache after install
```

### 5. .dockerignore
```
node_modules              # Don't copy, reinstall in container
npm-debug.log
.git
.env.local
__tests__
coverage
```

### 6. Build Cache
- Dockerfile layers are cached
- Unchanged layers reused
- Significantly faster rebuilds

### 7. Compression
```bash
docker save image-name | gzip > image.tar.gz
# Then transfer and load
gunzip -c image.tar.gz | docker load
```

## Size Comparison

### Frontend
- React dev image (no optimization): 850MB
- Single-stage optimized: 200MB
- Multi-stage optimized: 45MB (94% reduction)

### API
- Node dev image: 520MB
- Production without optimization: 380MB
- Production optimized: 85MB (77% reduction)

### Database
- MongoDB: 700MB
- MongoDB Alpine: 270MB (61% reduction)

### Cache
- Redis: 150MB
- Redis Alpine: 30MB (80% reduction)

## Build Optimization

### Docker BuildKit
Enable faster builds with better caching:
```bash
DOCKER_BUILDKIT=1 docker build -t image:tag .
```

### Parallel Builds
```bash
# Build multiple services in parallel
docker-compose build --parallel
```

### Layer Caching
- Order Dockerfile commands from least to most frequently changed
- Docker reuses unchanged layers from cache
- Typically 5-10x faster for unchanged layers

## Runtime Performance

### Resource Limits
```yaml
deploy:
  resources:
    limits:
      cpus: '1'
      memory: 512M
    reservations:
      cpus: '0.5'
      memory: 256M
```

### Network Optimization
- Use bridge networks instead of host
- Reduce inter-container communication
- Use DNS resolution for service discovery

## Common Issues and Solutions

### Issue: Large Image Size
Solution:
1. Check .dockerignore (exclude node_modules, cache, etc.)
2. Use multi-stage builds
3. Switch to Alpine base images
4. Remove unnecessary packages

### Issue: Slow Builds
Solution:
1. Enable Docker BuildKit
2. Use build cache effectively
3. Order Dockerfile commands optimally
4. Avoid large COPY commands early

### Issue: High Memory Usage
Solution:
1. Set resource limits in compose
2. Reduce Node.js memory: NODE_OPTIONS="--max-old-space-size=512"
3. Monitor with: docker stats

## Tools for Analysis

### Check Image Layers
```bash
docker history image-name:tag
```

### Inspect Image Size
```bash
docker images image-name:tag
```

### Analyze Filesystem
```bash
docker run --rm -it image-name:tag sh
du -sh /*
```

## Best Practices Checklist

✓ Use Alpine Linux base images
✓ Implement multi-stage builds
✓ Order Dockerfile commands properly
✓ Create comprehensive .dockerignore
✓ Remove build dependencies in production stage
✓ Use docker BuildKit for better caching
✓ Set resource limits in compose
✓ Cache application dependencies
✓ Regularly rebuild and optimize
✓ Monitor image sizes in CI/CD
