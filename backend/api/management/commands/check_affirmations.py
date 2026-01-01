"""
Django management command to check existing affirmations in the database.
"""
from django.core.management.base import BaseCommand
from api.models import Affirmation


class Command(BaseCommand):
    help = 'Check existing affirmations in the database'

    def handle(self, *args, **options):
        self.stdout.write(self.style.SUCCESS("\n" + "=" * 80))
        self.stdout.write(self.style.SUCCESS("AFFIRMATIONS DATABASE CHECK"))
        self.stdout.write(self.style.SUCCESS("=" * 80))
        
        total_count = Affirmation.objects.count()
        active_count = Affirmation.objects.filter(is_active=True).count()
        
        self.stdout.write(f"\nTotal Affirmations: {total_count}")
        self.stdout.write(f"Active Affirmations: {active_count}")
        self.stdout.write(f"Inactive Affirmations: {total_count - active_count}")
        
        if total_count == 0:
            self.stdout.write(self.style.WARNING("\n⚠️  NO AFFIRMATIONS FOUND IN DATABASE!"))
            self.stdout.write("   Run: python manage.py populate_affirmations")
        else:
            self.stdout.write(self.style.SUCCESS(f"\n✅ Found {total_count} affirmations in database"))
            
            # Show all affirmations
            self.stdout.write("\n" + "=" * 80)
            self.stdout.write("ALL AFFIRMATIONS:")
            self.stdout.write("=" * 80)
            
            affirmations = Affirmation.objects.all().order_by('order', 'id')
            for idx, aff in enumerate(affirmations, 1):
                status = "✓" if aff.is_active else "✗"
                self.stdout.write(f"\n{idx}. [{status}] ID: {aff.id} | Order: {aff.order}")
                self.stdout.write(f"   Category: {aff.category or 'N/A'}")
                self.stdout.write(f"   Text: {aff.text[:70]}..." if len(aff.text) > 70 else f"   Text: {aff.text}")
            
            self.stdout.write("\n" + "=" * 80)
            self.stdout.write("SUMMARY")
            self.stdout.write("=" * 80)
            self.stdout.write(f"Total: {total_count}")
            self.stdout.write(f"Active: {active_count}")
            self.stdout.write(f"Inactive: {total_count - active_count}")
            
            if total_count < 30:
                self.stdout.write(self.style.WARNING(f"\n⚠️  Only {total_count} affirmations found. Expected 30."))
                self.stdout.write("   Run: python manage.py populate_affirmations")
            elif total_count == 30:
                self.stdout.write(self.style.SUCCESS("\n✅ Perfect! You have exactly 30 affirmations."))
            else:
                self.stdout.write(self.style.WARNING(f"\n⚠️  You have {total_count} affirmations (more than expected 30)."))

