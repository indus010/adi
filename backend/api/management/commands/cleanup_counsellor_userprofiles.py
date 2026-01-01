"""
Management command to remove UserProfile entries for counsellors.

Counsellors are employees and should not have UserProfile entries.
This command identifies and removes any existing UserProfile entries
that belong to users who are counsellors.
"""
from django.core.management.base import BaseCommand
from django.contrib.auth.models import User
from api.models import CounsellorProfile, UserProfile


class Command(BaseCommand):
    help = 'Remove UserProfile entries for users who are counsellors'

    def add_arguments(self, parser):
        parser.add_argument(
            '--dry-run',
            action='store_true',
            help='Show what would be deleted without actually deleting',
        )
        parser.add_argument(
            '--force',
            action='store_true',
            help='Skip confirmation prompt',
        )

    def handle(self, *args, **options):
        dry_run = options['dry_run']
        force = options['force']

        # Get all counsellor user IDs
        counsellor_user_ids = list(
            CounsellorProfile.objects.values_list('user_id', flat=True)
        )

        if not counsellor_user_ids:
            self.stdout.write(
                self.style.SUCCESS('No counsellors found in the database.')
            )
            return

        # Find UserProfile entries for counsellors
        counsellor_profiles = UserProfile.objects.filter(
            user_id__in=counsellor_user_ids
        )

        count = counsellor_profiles.count()

        if count == 0:
            self.stdout.write(
                self.style.SUCCESS(
                    '✅ No UserProfile entries found for counsellors. Database is clean!'
                )
            )
            return

        # Show what will be deleted
        self.stdout.write(
            self.style.WARNING(
                f'\n{"="*80}\n'
                f'Found {count} UserProfile entry/entries for counsellors:\n'
                f'{"="*80}'
            )
        )

        for profile in counsellor_profiles.select_related('user'):
            user = profile.user
            counsellor_profile = user.counsellorprofile
            self.stdout.write(
                f'  • User ID: {user.id} | Username: {user.username} | '
                f'Email: {user.email} | '
                f'Specialization: {counsellor_profile.specialization}'
            )

        if dry_run:
            self.stdout.write(
                self.style.WARNING(
                    f'\n[DRY RUN] Would delete {count} UserProfile entry/entries.\n'
                    'Run without --dry-run to actually delete them.'
                )
            )
            return

        # Confirm deletion
        if not force:
            self.stdout.write(
                self.style.WARNING(
                    f'\n⚠️  This will delete {count} UserProfile entry/entries for counsellors.'
                )
            )
            confirm = input('Are you sure you want to proceed? (yes/no): ')
            if confirm.lower() not in ['yes', 'y']:
                self.stdout.write(
                    self.style.ERROR('Operation cancelled.')
                )
                return

        # Delete the UserProfile entries
        deleted_count, _ = counsellor_profiles.delete()

        self.stdout.write(
            self.style.SUCCESS(
                f'\n✅ Successfully deleted {deleted_count} UserProfile entry/entries '
                f'for counsellors.\n'
                f'Counsellors now only have CounsellorProfile entries, as intended.'
            )
        )

