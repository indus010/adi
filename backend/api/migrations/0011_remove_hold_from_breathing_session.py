# Generated manually to remove hold fields from BreathingSession

from django.db import migrations


class Migration(migrations.Migration):

    dependencies = [
        ('api', '0010_supportgroup_social_media_links'),
    ]

    operations = [
        migrations.RemoveField(
            model_name='breathingsession',
            name='hold_seconds',
        ),
        migrations.RemoveField(
            model_name='breathingsession',
            name='hold_count',
        ),
    ]

