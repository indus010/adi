# Dockerfile for Django backend
FROM python:3.11-slim

ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1

WORKDIR /app

# System dependencies for common packages
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    gcc \
    libpq-dev \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements first for better caching
COPY backend/requirements.txt /app/requirements.txt
RUN pip install --upgrade pip
RUN pip install --no-cache-dir -r /app/requirements.txt

# Copy project
COPY backend/ /app/

# Create directories for static and media files
RUN mkdir -p /app/static /app/media

# Make entrypoint script executable (before user switch)
RUN chmod +x /app/scripts/entrypoint.sh

# Create a non-root user (optional but good for production)
RUN useradd --create-home --shell /bin/bash appuser && \
    chown -R appuser:appuser /app

# Set PORT environment variable for entrypoint
ENV PORT=8000

# Switch to non-root user
USER appuser

# Use entrypoint script
ENTRYPOINT ["/bin/sh", "/app/scripts/entrypoint.sh"]

