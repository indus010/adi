#!/usr/bin/env python
import os
import django

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'uca.settings')
django.setup()

from api.models import UpcomingSession
from django.utils import timezone
from datetime import timedelta

now = timezone.now()
last_24h = now - timedelta(hours=24)

print(f'Total UpcomingSession count: {UpcomingSession.objects.count()}')
print(f'Scheduled sessions: {UpcomingSession.objects.filter(session_status="scheduled").count()}')
print(f'Last 24 hours: {last_24h}')

recent = UpcomingSession.objects.filter(session_status='scheduled', created_at__gte=last_24h).order_by('-created_at')[:5]
print(f'Recent scheduled sessions (created in last 24h): {recent.count()}')

for s in recent:
    print(f'  ID={s.id}, User={s.user.username if s.user else None}, Created={s.created_at}, Start={s.start_time}')

all_scheduled = UpcomingSession.objects.filter(session_status='scheduled')
print(f'\nAll scheduled sessions in DB: {all_scheduled.count()}')
for s in all_scheduled[:10]:
    print(f'  ID={s.id}, User={s.user.username if s.user else None}, Created={s.created_at}, Start={s.start_time}')

