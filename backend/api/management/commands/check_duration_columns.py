"""
Check if duration columns exist in Chat and Call tables.
"""
from django.core.management.base import BaseCommand
from django.db import connection


class Command(BaseCommand):
    help = 'Check if duration columns exist in api_chat and api_call tables'

    def handle(self, *args, **options):
        with connection.cursor() as cursor:
            # Check api_chat table
            self.stdout.write('\n=== Checking api_chat table ===')
            cursor.execute("""
                SELECT column_name, data_type 
                FROM information_schema.columns 
                WHERE table_name = 'api_chat' 
                ORDER BY ordinal_position
            """)
            chat_columns = cursor.fetchall()
            
            has_duration_minutes = False
            for col_name, col_type in chat_columns:
                if col_name == 'duration_minutes':
                    has_duration_minutes = True
                    self.stdout.write(self.style.SUCCESS(f'  ✓ {col_name}: {col_type}'))
                elif 'duration' in col_name or 'billed' in col_name:
                    self.stdout.write(f'  • {col_name}: {col_type}')
            
            if not has_duration_minutes:
                self.stdout.write(self.style.ERROR('  ✗ duration_minutes column NOT FOUND'))
            
            # Check api_call table
            self.stdout.write('\n=== Checking api_call table ===')
            cursor.execute("""
                SELECT column_name, data_type 
                FROM information_schema.columns 
                WHERE table_name = 'api_call' 
                ORDER BY ordinal_position
            """)
            call_columns = cursor.fetchall()
            
            has_duration_seconds = False
            for col_name, col_type in call_columns:
                if col_name == 'duration_seconds':
                    has_duration_seconds = True
                    self.stdout.write(self.style.SUCCESS(f'  ✓ {col_name}: {col_type}'))
                elif 'duration' in col_name:
                    self.stdout.write(f'  • {col_name}: {col_type}')
            
            if not has_duration_seconds:
                self.stdout.write(self.style.ERROR('  ✗ duration_seconds column NOT FOUND'))
            
            # Summary
            self.stdout.write('\n=== Summary ===')
            if has_duration_minutes and has_duration_seconds:
                self.stdout.write(self.style.SUCCESS('✓ All duration columns exist!'))
            else:
                self.stdout.write(self.style.WARNING('⚠ Some duration columns are missing. Run migrations.'))
