# Generated manually
from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ('api', '0011_remove_hold_from_breathing_session'),
    ]

    operations = [
        migrations.AddField(
            model_name='counsellorprofile',
            name='account_status',
            field=models.CharField(
                choices=[
                    ('active', 'Active'),
                    ('blocked', 'Blocked'),
                    ('suspended', 'Suspended'),
                ],
                default='active',
                help_text='Account status: active, blocked, or suspended',
                max_length=20,
            ),
        ),
    ]

