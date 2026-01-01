"""
Django management command to populate 30 mental health affirmations.
These affirmations are designed for SoulSupport - a mental health and wellbeing platform.
"""
from django.core.management.base import BaseCommand
from api.models import Affirmation


class Command(BaseCommand):
    help = 'Populate 30 mental health affirmations for daily use'

    def add_arguments(self, parser):
        parser.add_argument(
            '--replace',
            action='store_true',
            help='Replace existing affirmations instead of skipping duplicates',
        )

    def handle(self, *args, **options):
        replace = options['replace']
        
        # 30 carefully curated affirmations for mental health and wellbeing
        affirmations_data = [
            {
                'text': 'I am worthy of love, care, and respect exactly as I am.',
                'category': 'self-love',
                'order': 1,
            },
            {
                'text': 'I have the strength to face whatever comes my way today.',
                'category': 'strength',
                'order': 2,
            },
            {
                'text': 'I am allowed to take breaks and rest when I need to.',
                'category': 'self-care',
                'order': 3,
            },
            {
                'text': 'My feelings are valid, and I honor them with compassion.',
                'category': 'emotional-wellness',
                'order': 4,
            },
            {
                'text': 'I am growing and learning every single day.',
                'category': 'growth',
                'order': 5,
            },
            {
                'text': 'I breathe in peace and exhale tension with each breath.',
                'category': 'calm',
                'order': 6,
            },
            {
                'text': 'I am capable of creating positive change in my life.',
                'category': 'empowerment',
                'order': 7,
            },
            {
                'text': 'I choose to focus on what I can control and let go of what I cannot.',
                'category': 'acceptance',
                'order': 8,
            },
            {
                'text': 'I am enough, just as I am in this moment.',
                'category': 'self-acceptance',
                'order': 9,
            },
            {
                'text': 'I deserve happiness and I am taking steps toward it.',
                'category': 'happiness',
                'order': 10,
            },
            {
                'text': 'I am resilient and can recover from challenges.',
                'category': 'resilience',
                'order': 11,
            },
            {
                'text': 'I trust myself to make decisions that are right for me.',
                'category': 'self-trust',
                'order': 12,
            },
            {
                'text': 'I am surrounded by support, even when I feel alone.',
                'category': 'support',
                'order': 13,
            },
            {
                'text': 'I am patient with myself as I navigate my journey.',
                'category': 'patience',
                'order': 14,
            },
            {
                'text': 'I release the need to be perfect and embrace my authentic self.',
                'category': 'authenticity',
                'order': 15,
            },
            {
                'text': 'I am grateful for the small moments of joy in my day.',
                'category': 'gratitude',
                'order': 16,
            },
            {
                'text': 'I honor my boundaries and protect my energy.',
                'category': 'boundaries',
                'order': 17,
            },
            {
                'text': 'I am healing, and healing is not linear—that is okay.',
                'category': 'healing',
                'order': 18,
            },
            {
                'text': 'I choose kindness toward myself, especially on difficult days.',
                'category': 'self-compassion',
                'order': 19,
            },
            {
                'text': 'I am connected to my inner wisdom and intuition.',
                'category': 'wisdom',
                'order': 20,
            },
            {
                'text': 'I allow myself to feel all emotions without judgment.',
                'category': 'emotional-freedom',
                'order': 21,
            },
            {
                'text': 'I am building a life that aligns with my values and dreams.',
                'category': 'purpose',
                'order': 22,
            },
            {
                'text': 'I celebrate my progress, no matter how small it may seem.',
                'category': 'celebration',
                'order': 23,
            },
            {
                'text': 'I am open to receiving help and support when I need it.',
                'category': 'support-seeking',
                'order': 24,
            },
            {
                'text': 'I am present in this moment and grounded in the here and now.',
                'category': 'mindfulness',
                'order': 25,
            },
            {
                'text': 'I release comparison and focus on my unique path.',
                'category': 'self-acceptance',
                'order': 26,
            },
            {
                'text': 'I am worthy of all the good things life has to offer.',
                'category': 'self-worth',
                'order': 27,
            },
            {
                'text': 'I trust the process of my journey, even when it is unclear.',
                'category': 'trust',
                'order': 28,
            },
            {
                'text': 'I am creating space for peace and calm in my daily life.',
                'category': 'peace',
                'order': 29,
            },
            {
                'text': 'I am proud of myself for showing up, even when it is hard.',
                'category': 'courage',
                'order': 30,
            },
        ]
        
        created_count = 0
        updated_count = 0
        skipped_count = 0
        
        for aff_data in affirmations_data:
            # Check if affirmation with same text already exists
            existing = Affirmation.objects.filter(text=aff_data['text']).first()
            
            if existing:
                if replace:
                    # Update existing affirmation
                    existing.category = aff_data['category']
                    existing.order = aff_data['order']
                    existing.is_active = True
                    existing.save()
                    updated_count += 1
                    self.stdout.write(
                        self.style.WARNING(f'Updated: "{aff_data["text"][:50]}..."')
                    )
                else:
                    skipped_count += 1
                    self.stdout.write(
                        self.style.WARNING(f'Skipped (already exists): "{aff_data["text"][:50]}..."')
                    )
            else:
                # Create new affirmation
                Affirmation.objects.create(**aff_data)
                created_count += 1
                self.stdout.write(
                    self.style.SUCCESS(f'Created: "{aff_data["text"][:50]}..."')
                )
        
        self.stdout.write(self.style.SUCCESS("\n" + "=" * 80))
        self.stdout.write(self.style.SUCCESS("AFFIRMATIONS POPULATION SUMMARY"))
        self.stdout.write(self.style.SUCCESS("=" * 80))
        self.stdout.write(f'Created: {created_count}')
        self.stdout.write(f'Updated: {updated_count}')
        self.stdout.write(f'Skipped: {skipped_count}')
        self.stdout.write(f'Total affirmations in database: {Affirmation.objects.count()}')
        self.stdout.write(self.style.SUCCESS("=" * 80))

