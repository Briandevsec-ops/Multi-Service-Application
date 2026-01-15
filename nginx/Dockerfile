# Nginx reverse proxy configuration
FROM nginx:alpine

LABEL maintainer="docker-team"
LABEL description="Nginx reverse proxy for multi-service application"

# Install additional tools
RUN apk add --no-cache curl ca-certificates

# Copy nginx configuration
COPY nginx.conf /etc/nginx/nginx.conf
COPY conf.d/ /etc/nginx/conf.d/

# Create logging directory with proper permissions
RUN mkdir -p /var/log/nginx && \
    touch /var/log/nginx/access.log /var/log/nginx/error.log && \
    chmod 755 /var/log/nginx && \
    chmod 666 /var/log/nginx/access.log /var/log/nginx/error.log

# Create health check directory
RUN mkdir -p /usr/share/nginx/html

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD curl -f http://localhost/health || exit 1

EXPOSE 80

# Run nginx in foreground
CMD ["nginx", "-g", "daemon off;"]
