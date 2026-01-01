# Optional Celery import - allows Django to start even if Celery is not installed
try:
    from .celery import app as celery_app
    __all__ = ('celery_app',)
except ImportError:
    # Celery not installed - this is okay for development
    celery_app = None
    __all__ = ()

