"""
Show sample chat and call data with duration information.
"""
from django.core.management.base import BaseCommand
from api.models import Chat, Call


class Command(BaseCommand):
    help = 'Display sample chat and call data with duration'

    def handle(self, *args, **options):
        # Check Chats
        self.stdout.write('\n=== Recent Chats ===')
        chats = Chat.objects.all().order_by('-created_at')[:5]
        
        if not chats:
            self.stdout.write('No chats found in database')
        else:
            for chat in chats:
                self.stdout.write(f'\nChat ID: {chat.id}')
                self.stdout.write(f'  Status: {chat.status}')
                self.stdout.write(f'  Started: {chat.started_at}')
                self.stdout.write(f'  Ended: {chat.ended_at}')
                self.stdout.write(f'  Duration (minutes): {chat.duration_minutes}')
                self.stdout.write(f'  Current Duration: {chat.current_duration_minutes} minutes')
                self.stdout.write(f'  Billed Amount: ₹{chat.billed_amount}')
                self.stdout.write(f'  Is Billed: {chat.is_billed}')
        
        # Check Calls
        self.stdout.write('\n\n=== Recent Calls ===')
        calls = Call.objects.all().order_by('-created_at')[:5]
        
        if not calls:
            self.stdout.write('No calls found in database')
        else:
            for call in calls:
                self.stdout.write(f'\nCall ID: {call.id}')
                self.stdout.write(f'  Status: {call.status}')
                self.stdout.write(f'  Started: {call.started_at}')
                self.stdout.write(f'  Ended: {call.ended_at}')
                self.stdout.write(f'  Duration (seconds): {call.duration_seconds}')
                self.stdout.write(f'  Duration (formatted): {call.duration_formatted}')
        
        # Statistics
        self.stdout.write('\n\n=== Statistics ===')
        total_chats = Chat.objects.count()
        chats_with_duration = Chat.objects.filter(duration_minutes__gt=0).count()
        total_calls = Call.objects.count()
        calls_with_duration = Call.objects.filter(duration_seconds__gt=0).count()
        
        self.stdout.write(f'Total Chats: {total_chats}')
        self.stdout.write(f'Chats with duration > 0: {chats_with_duration}')
        self.stdout.write(f'Total Calls: {total_calls}')
        self.stdout.write(f'Calls with duration > 0: {calls_with_duration}')
