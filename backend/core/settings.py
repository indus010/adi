from pathlib import Path
from datetime import timedelta
import os
import sys
import socket  # for Redis use
def is_docker():
    import os
    return os.path.exists('/.dockerenv')


BASE_DIR = Path(__file__).resolve().parent.parent

# Load environment variables from .env file if it exists
try:
    from decouple import config
    USE_DECOUPLE = True
except ImportError:
    USE_DECOUPLE = False
    # Fallback: Simple .env file loader
    env_file = BASE_DIR / '.env'
    if env_file.exists():
        with open(env_file) as f:
            for line in f:
                line = line.strip()
                if line and not line.startswith('#') and '=' in line:
                    key, value = line.split('=', 1)
                    os.environ.setdefault(key.strip(), value.strip())

SECRET_KEY = "change-me"

DEBUG = True

ALLOWED_HOSTS: list[str] = ["*"]

INSTALLED_APPS = [
    "django.contrib.admin",
    "django.contrib.auth",
    "django.contrib.contenttypes",
    "django.contrib.sessions",
    "django.contrib.messages",
    "django.contrib.staticfiles",
    "rest_framework",
    "corsheaders",
    "channels",
    "api",
]

# Add django_celery_beat if available
try:
    import django_celery_beat
    INSTALLED_APPS.append("django_celery_beat")
except ImportError:
    pass

MIDDLEWARE = [
    "django.middleware.security.SecurityMiddleware",
    "django.contrib.sessions.middleware.SessionMiddleware",
    "corsheaders.middleware.CorsMiddleware",
    "django.middleware.common.CommonMiddleware",
    "django.middleware.csrf.CsrfViewMiddleware",
    "django.contrib.auth.middleware.AuthenticationMiddleware",
    "django.contrib.messages.middleware.MessageMiddleware",
    "django.middleware.clickjacking.XFrameOptionsMiddleware",
]

ROOT_URLCONF = "core.urls"

TEMPLATES = [
    {
        "BACKEND": "django.template.backends.django.DjangoTemplates",
        "DIRS": [],
        "APP_DIRS": True,
        "OPTIONS": {
            "context_processors": [
                "django.template.context_processors.debug",
                "django.template.context_processors.request",
                "django.contrib.auth.context_processors.auth",
                "django.contrib.messages.context_processors.messages",
            ],
        },
    },
]

WSGI_APPLICATION = "core.wsgi.application"
ASGI_APPLICATION = "core.asgi.application"

# Helper function to get environment variable with fallback
def get_env(key, default=None):
    """Get environment variable, using decouple if available, else os.environ."""
    if USE_DECOUPLE:
        return config(key, default=default)
    return os.environ.get(key, default)

# =======================
# DATABASE: PostgreSQL Configuration
# =======================
# All database settings can be configured via environment variables or .env file
# Default values are provided for local development
import os
# DATABASES = {
#     'default': {
#         'ENGINE': 'django.db.backends.postgresql',
#         'NAME': os.environ.get('POSTGRES_DB', 'ucad'),
#         'USER': os.environ.get('POSTGRES_USER', 'postgres'),
#         'PASSWORD': os.environ.get('POSTGRES_PASSWORD', '2828'),
#         'HOST': os.environ.get(
#             'POSTGRES_HOST',
#             'postgres' if is_docker() else 'localhost'
#         ),
#         'PORT': os.environ.get('POSTGRES_PORT', '5432'),
#     }
# }
DATABASES = {
    'default': {
        'ENGINE': 'django.db.backends.sqlite3',
        'NAME': BASE_DIR / 'db.sqlite3',
    }
}

# print(f"[DATABASE] Using PostgreSQL: {DATABASES['default']['HOST']}:{DATABASES['default']['PORT']}/{DATABASES['default']['NAME']}")
AUTH_PASSWORD_VALIDATORS: list[dict[str, str]] = []

LANGUAGE_CODE = "en-us"
TIME_ZONE = "UTC"
USE_I18N = True
USE_TZ = True


STATIC_URL = "/static/"
STATIC_ROOT = BASE_DIR / "staticfiles"

MEDIA_URL = "/media/"
MEDIA_ROOT = BASE_DIR / "media"

DEFAULT_AUTO_FIELD = "django.db.models.BigAutoField"

REST_FRAMEWORK = {
    "DEFAULT_AUTHENTICATION_CLASSES": (
        "rest_framework_simplejwt.authentication.JWTAuthentication",
    ),
    "DEFAULT_PERMISSION_CLASSES": (
        "rest_framework.permissions.AllowAny",
    ),
}

SIMPLE_JWT = {
    "ACCESS_TOKEN_LIFETIME": timedelta(hours=24),  # 24 hours for development
    "REFRESH_TOKEN_LIFETIME": timedelta(days=30),  # 30 days for development
}

CORS_ALLOW_ALL_ORIGINS = True
CORS_ALLOW_CREDENTIALS = True
CORS_ALLOW_METHODS = [
    "DELETE",
    "GET",
    "OPTIONS",
    "PATCH",
    "POST",
    "PUT",
]
CORS_ALLOW_HEADERS = [
    "accept",
    "accept-encoding",
    "authorization",
    "content-type",
    "dnt",
    "origin",
    "user-agent",
    "x-csrftoken",
    "x-requested-with",
]
CORS_EXPOSE_HEADERS = ["Content-Type", "Authorization"]

# --- Email Configuration ---
USE_CONSOLE_EMAIL = False  # Change to True to see OTPs in terminal

if USE_CONSOLE_EMAIL:
    EMAIL_BACKEND = "django.core.mail.backends.console.EmailBackend"
    DEFAULT_FROM_EMAIL = "Soul Support <no-reply@soulsupport.example>"
    print("[EMAIL] Using console backend - emails will appear in terminal")
else:
    EMAIL_BACKEND = "django.core.mail.backends.smtp.EmailBackend"
    EMAIL_HOST = "smtp.gmail.com"
    EMAIL_PORT = 587
    EMAIL_USE_TLS = True
    EMAIL_HOST_USER = "python.nexnoratech@gmail.com"
    EMAIL_HOST_PASSWORD = "aazm gwze vplo kehg"
    DEFAULT_FROM_EMAIL = EMAIL_HOST_USER
    print(f"[EMAIL] Using SMTP backend - {EMAIL_HOST}:{EMAIL_PORT}")

def verified_callback(user):
    user.is_active = True
    user.is_verified = True
    user.save()

EMAIL_VERIFIED_CALLBACK = verified_callback
EMAIL_FROM_ADDRESS = "python.nexnoratech@gmail.com"
EMAIL_MAIL_SUBJECT = "Verify your email"
EMAIL_PAGE_TEMPLATE = "email_verification.html"
EMAIL_PAGE_DOMAIN = "http://localhost:8000"

# Channels / Redis helpers -----------------------------

def is_redis_available():
    """Check if Redis is available by trying to connect."""
    try:
        import redis
        # Check REDIS_URL first (for production/Docker)
        redis_url = os.environ.get('REDIS_URL')
        if redis_url:
            # Parse Redis URL (format: redis://host:port/db)
            from urllib.parse import urlparse
            parsed = urlparse(redis_url)
            host = parsed.hostname or get_env('REDIS_HOST', 'localhost')
            port = parsed.port or 6379
            db = int(parsed.path.lstrip('/')) if parsed.path else 0
        else:
            host = get_env('REDIS_HOST', 'localhost')
            port = int(get_env('REDIS_PORT', '6379'))
            db = int(get_env('REDIS_DB', '0'))
        
        r = redis.Redis(
            host=host,
            port=port,
            db=db,
            socket_connect_timeout=2,
            decode_responses=False,  # channels_redis needs bytes
        )
        r.ping()
        print(f"[CHANNELS] Redis connection successful: {host}:{port}/{db}")
        return True, host, port, db
    except ImportError:
        print("[CHANNELS] Redis package not installed, using InMemoryChannelLayer")
        return False, None, None, None
    except Exception as e:
        print(f"[CHANNELS] Redis connection failed: {e}, using InMemoryChannelLayer")
        return False, None, None, None

# Configure channel layers
redis_available, redis_host, redis_port, redis_db = is_redis_available()

if redis_available and redis_host:
    CHANNEL_LAYERS = {
        "default": {
            "BACKEND": "channels_redis.core.RedisChannelLayer",
            "CONFIG": {
                "hosts": [(redis_host, redis_port)],
            },
        },
    }
    print(f"[CHANNELS] Using RedisChannelLayer with {redis_host}:{redis_port}")
else:
    CHANNEL_LAYERS = {
        "default": {
            "BACKEND": "channels.layers.InMemoryChannelLayer",
        },
    }
    print("[CHANNELS] WARNING: Using InMemoryChannelLayer - messages only work within single process!")
    print("[CHANNELS] WARNING: For production, ensure Redis is running and accessible")

# =======================
# CELERY Configuration
# =======================
CELERY_BROKER_URL = get_env('REDIS_URL', f'redis://{redis_host}:{redis_port}/{redis_db}')
CELERY_RESULT_BACKEND = get_env('REDIS_URL', f'redis://{redis_host}:{redis_port}/{redis_db}')
CELERY_ACCEPT_CONTENT = ['json']
CELERY_TASK_SERIALIZER = 'json'
CELERY_RESULT_SERIALIZER = 'json'
CELERY_TIMEZONE = 'UTC'
CELERY_ENABLE_UTC = True

# Celery Beat (Scheduler) - only if django_celery_beat is installed
try:
    import django_celery_beat
    CELERY_BEAT_SCHEDULER = 'django_celery_beat.schedulers:DatabaseScheduler'
    
    # Celery Beat Schedule
    from celery.schedules import crontab
    
    CELERY_BEAT_SCHEDULE = {
        'create-daily-reminders': {
            'task': 'api.tasks.create_daily_reminders',
            'schedule': crontab(hour=23, minute=0),  # Run daily at 11 PM
        },
    }
except ImportError:
    # Celery Beat not available - use default scheduler
    try:
        from celery.schedules import crontab
        CELERY_BEAT_SCHEDULER = 'celery.beat:DatabaseScheduler'
        CELERY_BEAT_SCHEDULE = {
            'create-daily-reminders': {
                'task': 'api.tasks.create_daily_reminders',
                'schedule': crontab(hour=23, minute=0),
            },
        }
    except ImportError:
        CELERY_BEAT_SCHEDULER = None
        CELERY_BEAT_SCHEDULE = {}

# =======================
# FIREBASE Configuration
# =======================
# Initialize Firebase on startup
try:
    from api.utils.firebase_config import initialize_firebase
    initialize_firebase()
except Exception as e:
    print(f"[SETTINGS] Firebase initialization deferred: {e}")

# Logging configuration - ALL logs to terminal/console ONLY (no files)
LOGGING = {
    "version": 1,
    "disable_existing_loggers": False,
    "formatters": {
        "verbose": {
            "format": "{levelname} {asctime} {module} {message}",
            "style": "{",
        },
        "simple": {
            "format": "{levelname} {message}",
            "style": "{",
        },
    },
    "handlers": {
        "console": {
            "class": "logging.StreamHandler",
            "formatter": "verbose",
            "stream": "ext://sys.stdout",
        },
    },
    "root": {
        "handlers": ["console"],
        "level": "INFO",
    },
    "loggers": {
        "django": {
            "handlers": ["console"],
            "level": "INFO",
            "propagate": False,
        },
        "django.request": {
            "handlers": ["console"],
            "level": "INFO",
            "propagate": False,
        },
        "django.server": {
            "handlers": ["console"],
            "level": "INFO",
            "propagate": False,
        },
        "django.db.backends": {
            "handlers": ["console"],
            "level": "INFO",
            "propagate": False,
        },
        "django.security": {
            "handlers": ["console"],
            "level": "INFO",
            "propagate": False,
        },
        "channels": {
            "handlers": ["console"],
            "level": "INFO",
            "propagate": False,
        },
        "channels.server": {
            "handlers": ["console"],
            "level": "INFO",
            "propagate": False,
        },
        "daphne": {
            "handlers": ["console"],
            "level": "INFO",
            "propagate": False,
        },
        "daphne.server": {
            "handlers": ["console"],
            "level": "INFO",
            "propagate": False,
        },
        "api": {
            "handlers": ["console"],
            "level": "INFO",
            "propagate": False,
        },
        "chat_consumer_debug": {
            "handlers": ["console"],
            "level": "INFO",
            "propagate": False,
        },
        "": {
            "handlers": ["console"],
            "level": "INFO",
            "propagate": False,
        },
    },
    "filters": {},
}
