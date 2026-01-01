from django.contrib.auth import get_user_model
from api.models import SessionRating, CounsellorProfile
from django.db.models import Avg

User = get_user_model()

# Get counselor
counselor = User.objects.filter(counsellorprofile__isnull=False).first()

if counselor:
    print(f"Counselor: {counselor.username}")
    
    # Get all ratings
    ratings = SessionRating.objects.filter(counsellor=counselor)
    print(f"Total ratings: {ratings.count()}")
    
    if ratings.exists():
        print("\nRatings:")
        for r in ratings:
            print(f"  - {r.rating}/5 from {r.user.username} (created: {r.created_at})")
        
        # Calculate average
        avg_rating = ratings.aggregate(Avg('rating'))['rating__avg']
        print(f"\nCalculated average: {avg_rating}")
        
        # Update profile
        profile = counselor.counsellorprofile
        old_rating = profile.rating
        profile.rating = round(avg_rating, 2)
        profile.save()
        
        print(f"\nProfile updated:")
        print(f"  Old rating: {old_rating}")
        print(f"  New rating: {profile.rating}")
        print("✅ Rating calculation completed successfully!")
    else:
        print("⚠️ No ratings found for this counselor")
        print("Submit some ratings first, then run this script again")
else:
    print("❌ No counselor found in database")
