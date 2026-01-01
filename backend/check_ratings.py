from api.models import SessionRating, CounsellorProfile
from django.contrib.auth import get_user_model
from django.db.models import Avg

User = get_user_model()
counsellor = User.objects.filter(counsellorprofile__isnull=False).first()

if counsellor:
    print(f'Counsellor: {counsellor.username}')
    print(f'Profile Rating: {counsellor.counsellorprofile.rating}')
    
    ratings = SessionRating.objects.filter(counsellor=counsellor)
    print(f'Total Ratings: {ratings.count()}')
    
    avg = ratings.aggregate(Avg('rating'))
    print(f'Calculated Average: {avg}')
    
    ratings_list = list(ratings.values('rating', 'user__username', 'feedback', 'created_at'))
    print(f'\nIndividual Ratings:')
    for r in ratings_list:
        print(f"  - Rating: {r['rating']}/5 from {r['user__username']} at {r['created_at']}")
        if r['feedback']:
            print(f"    Feedback: {r['feedback']}")
else:
    print('No counsellor found')
