# Generated manually for adding social media links to SupportGroup

from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ('api', '0009_counsellorprofile_profile_photo_and_more'),
    ]

    operations = [
        migrations.AddField(
            model_name='supportgroup',
            name='discord_link',
            field=models.URLField(blank=True, help_text='Discord community link'),
        ),
        migrations.AddField(
            model_name='supportgroup',
            name='telegram_link',
            field=models.URLField(blank=True, help_text='Telegram community link'),
        ),
        migrations.AddField(
            model_name='supportgroup',
            name='whatsapp_link',
            field=models.URLField(blank=True, help_text='WhatsApp community link'),
        ),
        migrations.AddField(
            model_name='supportgroup',
            name='instagram_link',
            field=models.URLField(blank=True, help_text='Instagram community link'),
        ),
    ]

