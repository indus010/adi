import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;
  
  AppLocalizations(this.locale);
  
  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }
  
  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();
  
  static final Map<String, Map<String, String>> _localizedValues = {
    'en': {
      'settings': 'Settings',
      'account': 'Account',
      'manage_account_details': 'Manage your account details',
      'notifications': 'Notifications',
      'receive_updates': 'Receive updates and reminders',
      'use_dark_mode': 'Use dark mode',
      'reduce_eye_strain': 'Reduce eye strain and save battery',
      'language': 'Language',
      'privacy_security': 'Privacy & Security',
      'manage_permissions': 'Manage permissions and data',
      'about': 'About',
      'app_version': 'App version and legal info',
      'terms_conditions': 'Terms & Conditions',
      'contact_feedback': 'Contact & Feedback',
      'logout': 'Logout',
      'logout_confirmation': 'Are you sure you want to logout?',
      'cancel': 'Cancel',
      'dashboard': 'Dashboard',
      'connect_counsellor': 'Connect with Counsellor',
      'history_center': 'History Center',
      'my_wellness_plan': 'My Wellness Plan',
      'my_journal': 'My Journal',
      'schedule': 'Schedule',
      'professional_guidance': 'Professional Guidance',
      'about_us': 'About Us',
      'privacy_policy': 'Privacy Policy',
      // Login/Register
      'login': 'Login',
      'email_or_phone': 'Email or phone number',
      'password': 'Password',
      'forgot_password': 'Forgot password?',
      'enter_email_or_phone': 'Enter email or phone number',
      'enter_valid_email_or_phone': 'Enter a valid email or phone',
      'enter_password': 'Enter your password',
      'password_min_length': 'Password must be at least 6 characters',
      'sign_in': 'Sign In',
      'register': 'Register',
      'create_account': 'Create Account',
      'already_have_account': 'Already have an account?',
      'dont_have_account': "Don't have an account?",
      'full_name': 'Full Name',
      'enter_full_name': 'Enter your full name',
      'email': 'Email',
      'enter_email': 'Enter your email',
      'enter_valid_email': 'Enter a valid email',
      'phone': 'Phone',
      'enter_phone': 'Enter your phone number',
      'confirm_password': 'Confirm Password',
      'passwords_do_not_match': 'Passwords do not match',
      // Home/Dashboard
      'quick_access': 'QUICK ACCESS',
      'essential_wellness_services': 'Essential Wellness Services',
      'welcome': 'Welcome',
      'hello': 'Hello',
      'profile_completion': 'Profile Completion',
      'complete_profile': 'Complete Profile',
      'mood_tracker': 'Mood Tracker',
      'how_are_you_feeling': 'How are you feeling?',
      'upcoming_sessions': 'Upcoming Sessions',
      'no_upcoming_sessions': 'No upcoming sessions',
      'view_all': 'View All',
      // Common actions
      'save': 'Save',
      'delete': 'Delete',
      'edit': 'Edit',
      'close': 'Close',
      'back': 'Back',
      'next': 'Next',
      'previous': 'Previous',
      'submit': 'Submit',
      'retry': 'Retry',
      'loading': 'Loading...',
      'error': 'Error',
      'success': 'Success',
      'ok': 'OK',
      'yes': 'Yes',
      'no': 'No',
      // Chat/Messages
      'chat': 'Chat',
      'messages': 'Messages',
      'send_message': 'Send message',
      'type_message': 'Type a message...',
      'no_messages': 'No messages yet',
      'active': 'Active',
      'completed': 'Completed',
      'waiting': 'Waiting',
      // Calls
      'calls': 'Calls',
      'call_history': 'Call History',
      'no_call_history': 'No call history',
      // Payments/Wallet
      'payments': 'Payments',
      'wallet': 'Wallet',
      'wallet_balance': 'Wallet Balance',
      'recharge': 'Recharge',
      'minutes': 'Minutes',
      // Mood
      'mood': 'Mood',
      'mood_history': 'Mood History',
      'record_mood': 'Record Mood',
      // Common features
      'meditation': 'Meditation',
      'breathing': 'Breathing',
      'music': 'Music',
      'journal': 'Journal',
      'affirmations': 'Affirmations',
      'daily_affirmation': 'Daily Affirmation',
      'your_daily_affirmation': 'Your Daily Affirmation',
      'affirmation_copied': 'Affirmation copied to clipboard',
      'affirmation_share_subject': 'Daily Affirmation from SoulSupport',
      'affirmation_updates_daily': 'This affirmation updates automatically each day',
      'failed_to_load_affirmation': 'Failed to load daily affirmation',
      'no_affirmation_available': 'No affirmation available',
      'copy': 'Copy',
      'share': 'Share',
      'refresh': 'Refresh',
      'assessment': 'Assessment',
      'support_groups': 'Support Groups',
      // Error messages
      'unable_to_load_chat_history': 'Unable to load chat history. Please try again.',
      'unable_to_load_wallet': 'Unable to load wallet information. Please try again.',
      'unable_to_load_mood_history': 'Unable to load mood history. Please try again.',
      'unable_to_load_call_history': 'Unable to load call history. Please try again.',
      'no_chat_history_message': 'Your chat conversations with counsellors will appear here.',
      // Home screen
      'welcome_back': 'Welcome back',
      'wellness_momentum': 'Let\'s keep your wellness momentum strong today.',
      'daily_mood_checkin': 'Daily Mood Check-in',
      'tap_how_you_feel': 'Tap how you feel today and slide to fine tune.',
      'very_bad': 'Very Bad',
      'bad': 'Bad',
      'neutral': 'Neutral',
      'good': 'Good',
      'excellent': 'Excellent',
      'mood_score': 'Mood score',
      'todays_note': 'Today\'s note',
      'feeling_okay': 'Feeling okay',
      'need_support': 'Need support',
      'resets_at': 'Resets at',
      'updates_left': 'Updates left',
      'local_time': 'local time',
      'upcoming': 'Upcoming',
      'check_planned_sessions': 'Check your planned sessions and daily self-care reminders.',
      'view': 'View',
      'schedule_session': 'Schedule Session',
      'book_appointment': 'Book Appointment',
      'mental_health': 'Mental Health',
      'take_assessment': 'Take Assessment',
      'expert_connect': 'Expert Connect',
      'find_counsellor': 'Find Counsellor',
      'start_session': 'Start Session',
      'wellness_journal': 'Wellness Journal',
      'track_progress': 'Track Progress',
      'join_community': 'Join Community',
      'terms_short': 'T&C',
      'privacy_short': 'Privacy',
      'guidelines': 'Guidelines',
      'about_short': 'About',
      'daily_limit_reached': 'Daily limit reached',
      'mood_update_limit': 'You can update your mood only 3 times per day. Your limit is complete for today. Please try again after 12:00 AM.',
      'mood_updated': 'Mood updated',
      'unable_to_update_mood': 'Unable to update mood. Please try again later.',
      'profile_updated': 'Profile updated',
      'failed_to_update_profile': 'Failed to update profile',
      'soul_support_user': 'Soul Support User',
      // Feature descriptions
      'feature_my_wellness_plan': 'Personalized daily mental-wellness roadmap.\n\nSection 1: "Daily Tasks"\n• Meditation (10 min)\n• Drink 2 L Water\n• Gratitude Note\n\nSection 2: "Weekly Goals"\n• No social media after 10 PM\n• 3 Workout Days\n\nProgress bar shows completion percentage. "Add Custom Task" button available.',
      'feature_my_journal': 'Safe personal space for emotional reflection.\n\n• Add new entry (title, text, tags)\n• List of past entries with dates\n• Search or filter by tags\n\nYour private space to record thoughts and feelings.',
      'feature_schedule': 'Manage upcoming counselling sessions or self-care reminders.\n\n• Calendar view\n• List of upcoming appointments + reminders\n• "Add New Event" button\n• Option: "Notify me 30 mins before session"\n\nNever miss an important wellness moment.',
      'feature_professional_guidance': 'Resource hub for expert mental-health content.\n\nExplore:\n• Articles\n• Podcasts\n• Videos\n\nEach with title, short description, and read/listen/watch button.',
      'feature_schedule_session': 'Book a counselling session for your convenient time.\n\nSelect:\n• Date\n• Time slot\n• Session duration (30 / 45 / 60 mins)\n• Optional: choose counsellor or "auto assign"\n\nConfirms booking via email/notification. Syncs with counsellor\'s calendar.',
      'feature_mental_health': 'AI-Based Assessment to help self-evaluate mental well-being.\n\nAnswer 10–15 emotional health questions like:\n• "I\'ve been feeling anxious or restless lately."\n• "I have trouble concentrating."\n\nAI calculates score → categorizes results (Normal / Mild / Moderate / Severe).\nGenerates recommendation or next step.',
      'feature_expert_connect': 'Find and connect with counsellors based on your preferences.\n\nFilter by:\n• Male / Female counsellor\n• Expertise (Stress, Relationship, Career, Depression, etc.)\n• Rating or Language preference\n\nView counsellor profile & schedule session. AI suggests best counsellor match using your assessment.',
      'feature_meditation': 'Guided relaxation using AI-generated meditation and ambient music.\n\nCategories:\n• Relaxation\n• Sleep\n• Focus\n• Gratitude\n• Breathing\n\nAI-generated voice and Mubert music provide guided experience.',
      'feature_journal': 'Space for logging emotions and experiences.\n\n• Add entry → Title, Note, Mood emoji\n• View past entries\n• Option to mark as 3-day journal or weekly summary\n\nAI suggests writing prompts and provides tone feedback.',
      'feature_support_groups': 'Engage with a safe and anonymous community.\n\nChoose groups:\n• Anxiety\n• Career Stress\n• Relationships\n• General Wellness\n\nPost thoughts anonymously. Comment and support other members.',
      'feature_view_plan': 'Quick view of your wellness journey.\n\n• Today\'s tasks and goals\n• Progress indicators\n• Next scheduled activities\n• Quick actions to start/complete tasks',
      'feature_insights_reports': 'Weekly mood trend snapshot + activity summary.\n\n• Your overall wellness looks balanced this week\n• Activity completion stats\n• Mood trend line\n• Recommended next steps based on your data',
      'feature_mindcare_booster': 'Quick 1–2 minute instant wellness activities.\n\nChoose from:\n• Deep breathing cue (animation + audio)\n• Short music burst (AI-generated calm sound)\n• Positive affirmation (text/voice)\n\n"Breathe in peace... exhale stress... you\'re doing great."',
      'feature_advanced_care': 'Counsellor-guided pathway to specialized care.\n\nAppears when counsellor recommends doctor consultation:\n• View recommended specialist\n• See available appointment slots\n• Book consultation directly\n\nPrivate, professional, and supportive transition to deeper care.',
      'feature_recharge_room': 'Your personal self-care space for relaxation.\n\nChoose your recharge mode:\n• Breathing: AI-guided deep breathing with animation\n• Music: Calming ambient or instrumental tracks\n• Affirmations: Spoken or written positive messages\n\nAI suggests duration based on your mood data.',
      'feature_guidelines': 'Community and usage guidelines will appear here.',
      'feature_placeholder': 'This is a placeholder for "{name}". Integrate the actual feature here.',
      // Dialog messages
      'low_balance': 'Low Balance',
      'need_balance_to_chat': 'You need at least ₹{amount} to start a chat. Please recharge to continue.',
      'wallet_balance_updated': 'Wallet balance updated',
      'personal_information': 'Personal Information',
      'enter_name': 'Enter name',
      'nickname_shown_to_counsellors': 'Nickname (shown to counsellors & doctors)',
      // Form fields
      'first_name': 'First name',
      'middle_name': 'Middle name',
      'last_name': 'Last name',
      'age': 'Age',
      'gender': 'Gender',
      'male': 'Male',
      'female': 'Female',
      'other': 'Other',
      'prefer_not_to_say': 'Prefer not to say',
      'phone_number': 'Phone Number',
      'contact_details': 'Contact Details',
      'save_changes': 'Save Changes',
      'basic_info': 'Basic info',
      'too_short': 'Too short',
      'enter_valid_number': 'Enter a valid number',
      'enter_realistic_age': 'Enter a realistic age',
      'enter_valid_phone': 'Enter a valid phone number',
      'tap_send_otp_first': 'Tap "Send OTP" first',
      'enter_otp': 'Enter the OTP',
      'otp_must_be_6_digits': 'OTP must be 6 digits',
      'use_at_least_8_characters': 'Use at least 8 characters',
      'add_at_least_1_uppercase': 'Add at least 1 uppercase letter',
      'add_at_least_1_number': 'Add at least 1 number',
      'select_gender': 'Select gender',
      'otp_sent_to': 'OTP sent to',
      'failed_to_send_otp': 'Failed to send OTP',
      'please_request_otp_first': 'Please request an OTP first',
      'otp_verification_failed': 'OTP verification failed',
      'email_verified': 'Email verified',
      'please_verify_email_otp': 'Please verify your email OTP first',
      'verification_token_missing': 'Verification token missing. Please verify OTP again.',
      'must_agree_to_terms': 'You must agree to Terms & Privacy',
      'registration_failed': 'Registration failed',
      'account_created_for': 'Account created for {name}. You can now sign in.',
      'preferred_nickname': 'Preferred / Nickname (shown to counsellors)',
      // Wellness Extras
      'advanced_care_support': 'Advanced Care Support',
      'professional_guidance_when_needed': 'Professional guidance when you need it',
      'insights_reports': 'Insights & Reports',
      'mindcare_booster': 'MindCare Booster',
      'recharge_room': 'Recharge Room',
      // Form fields
      // Assessment
      'ai_mental_health_check': 'AI Mental Health Check',
      'assessment_intro': 'Take a moment to reflect on how you\'re doing. Answer a few quick questions to receive AI-guided insights on your mood and stress levels.',
      'your_ai_assessment': 'Your AI Assessment',
      'please_answer_all_questions': 'Please answer all questions before getting your assessment.',
      // About page
      'about_us_title': 'About Us',
      'our_vision': 'Our Vision',
      'our_vision_text': 'To bring mental peace and support through technology and empathy.',
      'our_approach': 'Our Approach',
      'our_approach_text': 'AI + professional counselling synergy for continuous wellbeing.',
      'our_team': 'Our Team',
      'our_team_text': 'Certified psychologists, clinical advisors, and wellness coaches.',
      'ethics': 'Ethics',
      'ethics_text': 'Confidentiality, safety, and no forced disclosure.',
      'contact_info': 'Contact Info',
      'location': 'Location: Hyderabad, India',
      // Terms & Guidelines
      'community_usage_guidelines': 'Community & Usage Guidelines',
      'our_commitment': 'Our Commitment to a Safe, Supportive Environment',
      'respect_confidentiality': 'Respect & Confidentiality',
      'responsible_communication': 'Responsible Communication',
      'content_standards': 'Content Standards',
      'terms_conditions_content': 'Terms & Conditions content placeholder. Use the actual legal content you prepared here (T&C, crisis protocol, privacy exceptions, limitations of liability).',
      // Assessment questions
      'assessment_q1': 'How have you been feeling lately?',
      'assessment_q1_o1': 'Very low',
      'assessment_q1_o2': 'Low',
      'assessment_q1_o3': 'Neutral',
      'assessment_q1_o4': 'Positive',
      'assessment_q1_o5': 'Very positive',
      'assessment_q2': 'How is your sleep quality?',
      'assessment_q2_o1': 'Poor',
      'assessment_q2_o2': 'Fair',
      'assessment_q2_o3': 'Average',
      'assessment_q2_o4': 'Good',
      'assessment_q2_o5': 'Excellent',
      'assessment_q3': 'How often do you feel anxious?',
      'assessment_q3_o1': 'Rarely',
      'assessment_q3_o2': 'Sometimes',
      'assessment_q3_o3': 'Often',
      'assessment_q3_o4': 'Very often',
      'assessment_q3_o5': 'Always',
      'assessment_q4': 'How energized do you feel during the day?',
      'assessment_q4_o1': 'Exhausted',
      'assessment_q4_o2': 'Low',
      'assessment_q4_o3': 'Moderate',
      'assessment_q4_o4': 'Energized',
      'assessment_q4_o5': 'Very energized',
      'assessment_q5': 'How supported do you feel by people around you?',
      'assessment_q5_o1': 'Not at all',
      'assessment_q5_o2': 'Rarely',
      'assessment_q5_o3': 'Sometimes',
      'assessment_q5_o4': 'Often',
      'assessment_q5_o5': 'Always',
      'assessment_q6': 'How well are you managing stress right now?',
      'assessment_q6_o1': 'Overwhelmed',
      'assessment_q6_o2': 'Struggling',
      'assessment_q6_o3': 'Coping',
      'assessment_q6_o4': 'Managing well',
      'assessment_q6_o5': 'Thriving',
      // Assessment result labels
      'assessment_score': 'Score',
      'assessment_category': 'Category',
      'assessment_recommendation': 'Recommendation',
      // Register screen - additional
      'code': 'Code',
      'phone_number_field': 'Phone number',
      'send_otp': 'Send OTP',
      'verify_email': 'Verify email',
      'verify_otp_now': 'Verify OTP Now',
      'enter_otp_code': 'Enter the OTP code sent to your email',
      'verify_otp': 'Verify OTP',
      'didnt_receive_code': 'Didn\'t receive any code? ',
      'resend_otp': 'Resend OTP',
      'security_consent': 'Security & consent',
      'i_agree_to': 'I agree to the ',
      'terms_and': ' and ',
      'privacy_policy_text': 'Privacy Policy',
      'creating_account': 'Creating account…',
      'create_account_button': 'Create account',
      'sign_up': 'Sign up',
      'enter_6_digit_code': 'Enter the 6-digit code sent to your email.',
      'resend_code': 'Resend Code',
      // Assessment feedback
      'tip': 'Tip',
      'retake_assessment': 'Retake Assessment',
      'analyzing_responses': 'Analyzing your responses...',
      'assessment_perfect_score': '🎉 Wow! You achieved a perfect score! You are in an amazing state of wellbeing!',
      'assessment_perfect_tip': 'Keep doing what you\'re doing - you\'re truly thriving! Consider sharing your positive energy with others.',
      'assessment_excellent_score': '🌟 Outstanding! You are in an excellent state of mental wellbeing!',
      'assessment_excellent_tip': 'Your positive habits are clearly working. Keep nurturing your wellbeing and inspire others around you.',
      'assessment_good_score': 'You appear to be in a positive and stable mood. Keep nurturing your wellbeing.',
      'assessment_good_tip': 'Continue your habits that work well—perhaps share your positivity with someone today.',
      'assessment_moderate_score': 'You seem slightly stressed but generally balanced.',
      'assessment_moderate_tip': 'Try a short mindfulness break or journaling to stay grounded.',
      'assessment_low_score': 'You may be experiencing some stress or low mood right now.',
      'assessment_low_tip': 'Consider reaching out to a friend and practicing deep breathing today.',
      'assessment_very_low_score': 'Your responses suggest notable stress or low mood.',
      'assessment_very_low_tip': 'It might help to speak with someone you trust or a mental health professional.',
      'confirm_password_field': 'Confirm password',
      'and': 'and',
      'could_not_save_assessment': 'Could not save assessment to server. Showing local results.',
      'assessment_normal': 'Normal',
      'assessment_mild': 'Mild',
      'assessment_moderate': 'Moderate',
      'assessment_severe': 'Severe',
    },
    'te': {
      'settings': 'సెట్టింగ్‌లు',
      'account': 'ఖాతా',
      'manage_account_details': 'మీ ఖాతా వివరాలను నిర్వహించండి',
      'notifications': 'నోటిఫికేషన్‌లు',
      'receive_updates': 'నవీకరణలు మరియు రిమైండర్‌లను స్వీకరించండి',
      'use_dark_mode': 'డార్క్ మోడ్ ఉపయోగించండి',
      'reduce_eye_strain': 'కళ్ళ ఒత్తిడిని తగ్గించండి మరియు బ్యాటరీని ఆదా చేయండి',
      'language': 'భాష',
      'privacy_security': 'గోప్యత మరియు భద్రత',
      'manage_permissions': 'అనుమతులు మరియు డేటాను నిర్వహించండి',
      'about': 'గురించి',
      'app_version': 'యాప్ వెర్షన్ మరియు చట్టపరమైన సమాచారం',
      'terms_conditions': 'నిబంధనలు మరియు షరతులు',
      'contact_feedback': 'సంప్రదింపు మరియు అభిప్రాయం',
      'logout': 'లాగ్అవుట్',
      'logout_confirmation': 'మీరు నిజంగా లాగ్అవుట్ చేయాలనుకుంటున్నారా?',
      'cancel': 'రద్దు చేయండి',
      'dashboard': 'డాష్‌బోర్డ్',
      'connect_counsellor': 'కౌన్‌సెలర్‌తో కనెక్ట్ చేయండి',
      'history_center': 'చరిత్ర కేంద్రం',
      'my_wellness_plan': 'నా ఆరోగ్య ప్రణాళిక',
      'my_journal': 'నా జర్నల్',
      'schedule': 'షెడ్యూల్',
      'professional_guidance': 'వృత్తిపరమైన మార్గదర్శకత్వం',
      'about_us': 'మా గురించి',
      'privacy_policy': 'గోప్యతా విధానం',
      // Login/Register
      'login': 'లాగిన్',
      'email_or_phone': 'ఇమెయిల్ లేదా ఫోన్ నంబర్',
      'password': 'పాస్వర్డ్',
      'forgot_password': 'పాస్వర్డ్ మర్చిపోయారా?',
      'enter_email_or_phone': 'ఇమెయిల్ లేదా ఫోన్ నంబర్ నమోదు చేయండి',
      'enter_valid_email_or_phone': 'వైధమైన ఇమెయిల్ లేదా ఫోన్ నమోదు చేయండి',
      'enter_password': 'మీ పాస్వర్డ్ నమోదు చేయండి',
      'password_min_length': 'పాస్వర్డ్ కనీసం 6 అక్షరాలుగా ఉండాలి',
      'sign_in': 'సైన్ ఇన్',
      'register': 'నమోదు',
      'create_account': 'ఖాతా సృష్టించండి',
      'already_have_account': 'ఇప్పటికే ఖాతా ఉందా?',
      'dont_have_account': 'ఖాతా లేదా?',
      'full_name': 'పూర్తి పేరు',
      'enter_full_name': 'మీ పూర్తి పేరు నమోదు చేయండి',
      'email': 'ఇమెయిల్',
      'enter_email': 'మీ ఇమెయిల్ నమోదు చేయండి',
      'enter_valid_email': 'వైధమైన ఇమెయిల్ నమోదు చేయండి',
      'phone': 'ఫోన్',
      'enter_phone': 'మీ ఫోన్ నంబర్ నమోదు చేయండి',
      'confirm_password': 'పాస్వర్డ్ నిర్ధారించండి',
      'passwords_do_not_match': 'పాస్వర్డ్‌లు సరిపోలడం లేదు',
      // Home/Dashboard
      'quick_access': 'త్వరిత ప్రవేశం',
      'essential_wellness_services': 'ముఖ్యమైన ఆరోగ్య సేవలు',
      'welcome': 'స్వాగతం',
      'hello': 'నమస్కారం',
      'profile_completion': 'ప్రొఫైల్ పూర్తి',
      'complete_profile': 'ప్రొఫైల్ పూర్తి చేయండి',
      'mood_tracker': 'మూడ్ ట్రాకర్',
      'how_are_you_feeling': 'మీరు ఎలా భావిస్తున్నారు?',
      'upcoming_sessions': 'రాబోయే సెషన్‌లు',
      'no_upcoming_sessions': 'రాబోయే సెషన్‌లు లేవు',
      'view_all': 'అన్నీ వీక్షించండి',
      // Common actions
      'save': 'సేవ్',
      'delete': 'తొలగించు',
      'edit': 'సవరించు',
      'close': 'మూసివేయి',
      'back': 'వెనక్కి',
      'next': 'తరువాత',
      'previous': 'మునుపటి',
      'submit': 'సమర్పించండి',
      'retry': 'మళ్లీ ప్రయత్నించండి',
      'loading': 'లోడ్ అవుతోంది...',
      'error': 'లోపం',
      'success': 'విజయం',
      'ok': 'సరే',
      'yes': 'అవును',
      'no': 'కాదు',
      // Chat/Messages
      'chat': 'చాట్',
      'messages': 'సందేశాలు',
      'send_message': 'సందేశం పంపండి',
      'type_message': 'సందేశం టైప్ చేయండి...',
      'no_messages': 'ఇంకా సందేశాలు లేవు',
      'active': 'సక్రియ',
      'completed': 'పూర్తయింది',
      'waiting': 'వేచి ఉంది',
      // Calls
      'calls': 'కాల్‌లు',
      'call_history': 'కాల్ చరిత్ర',
      'no_call_history': 'కాల్ చరిత్ర లేదు',
      // Payments/Wallet
      'payments': 'చెల్లింపులు',
      'wallet': 'వాలెట్',
      'wallet_balance': 'వాలెట్ బ్యాలెన్స్',
      'recharge': 'రీఛార్జ్',
      'minutes': 'నిమిషాలు',
      // Mood
      'mood': 'మూడ్',
      'mood_history': 'మూడ్ చరిత్ర',
      'record_mood': 'మూడ్ రికార్డ్ చేయండి',
      // Common features
      'meditation': 'ధ్యానం',
      'breathing': 'శ్వాస',
      'music': 'సంగీతం',
      'journal': 'జర్నల్',
      'affirmations': 'ధృవీకరణలు',
      'daily_affirmation': 'రోజువారీ ధృవీకరణ',
      'your_daily_affirmation': 'మీ రోజువారీ ధృవీకరణ',
      'affirmation_copied': 'ధృవీకరణ క్లిప్బోర్డ్‌కు కాపీ చేయబడింది',
      'affirmation_share_subject': 'SoulSupport నుండి రోజువారీ ధృవీకరణ',
      'affirmation_updates_daily': 'ఈ ధృవీకరణ ప్రతి రోజు స్వయంచాలకంగా నవీకరించబడుతుంది',
      'failed_to_load_affirmation': 'రోజువారీ ధృవీకరణను లోడ్ చేయడంలో విఫలమైంది',
      'no_affirmation_available': 'ధృవీకరణ అందుబాటులో లేదు',
      'copy': 'కాపీ',
      'share': 'షేర్',
      'refresh': 'రిఫ్రెష్',
      'assessment': 'మూల్యాంకనం',
      'support_groups': 'సహాయక సమూహాలు',
      // Error messages
      'unable_to_load_chat_history': 'చాట్ చరిత్రను లోడ్ చేయడంలో విఫలమైంది. దయచేసి మళ్లీ ప్రయత్నించండి.',
      'unable_to_load_wallet': 'వాలెట్ సమాచారాన్ని లోడ్ చేయడంలో విఫలమైంది. దయచేసి మళ్లీ ప్రయత్నించండి.',
      'unable_to_load_mood_history': 'మూడ్ చరిత్రను లోడ్ చేయడంలో విఫలమైంది. దయచేసి మళ్లీ ప్రయత్నించండి.',
      'unable_to_load_call_history': 'కాల్ చరిత్రను లోడ్ చేయడంలో విఫలమైంది. దయచేసి మళ్లీ ప్రయత్నించండి.',
      'no_chat_history_message': 'కౌన్‌సెలర్‌లతో మీ చాట్ సంభాషణలు ఇక్కడ కనిపిస్తాయి.',
      // Home screen
      'welcome_back': 'స్వాగతం',
      'wellness_momentum': 'ఈరోజు మీ ఆరోగ్య గతిని బలంగా ఉంచుదాం.',
      'daily_mood_checkin': 'రోజువారీ మూడ్ చెక్-ఇన్',
      'tap_how_you_feel': 'మీరు ఈరోజు ఎలా భావిస్తున్నారో టాప్ చేసి, సరిచేయడానికి స్లైడ్ చేయండి.',
      'very_bad': 'చాలా చెడ్డ',
      'bad': 'చెడ్డ',
      'neutral': 'తటస్థ',
      'good': 'మంచి',
      'excellent': 'అద్భుతమైన',
      'mood_score': 'మూడ్ స్కోర్',
      'todays_note': 'ఈరోజు నోట్',
      'feeling_okay': 'సరేగా ఉంది',
      'need_support': 'మద్దతు కావాలి',
      'resets_at': 'రీసెట్ చేస్తుంది',
      'updates_left': 'మిగిలిన నవీకరణలు',
      'local_time': 'స్థానిక సమయం',
      'upcoming': 'రాబోయే',
      'check_planned_sessions': 'మీ ప్రణాళికాబద్ధ సెషన్‌లు మరియు రోజువారీ స్వీయ-సంరక్షణ రిమైండర్‌లను తనిఖీ చేయండి.',
      'view': 'వీక్షించండి',
      'schedule_session': 'సెషన్ షెడ్యూల్ చేయండి',
      'book_appointment': 'అపాయింట్‌మెంట్ బుక్ చేయండి',
      'mental_health': 'మానసిక ఆరోగ్యం',
      'take_assessment': 'మూల్యాంకనం చేయండి',
      'expert_connect': 'నిపుణులతో కనెక్ట్',
      'find_counsellor': 'కౌన్‌సెలర్ కనుగొనండి',
      'start_session': 'సెషన్ ప్రారంభించండి',
      'wellness_journal': 'ఆరోగ్య జర్నల్',
      'track_progress': 'పురోగతిని ట్రాక్ చేయండి',
      'join_community': 'కమ్యూనిటీలో చేరండి',
      'terms_short': 'నిబంధనలు',
      'privacy_short': 'గోప్యత',
      'guidelines': 'మార్గదర్శకాలు',
      'about_short': 'గురించి',
      'daily_limit_reached': 'రోజువారీ పరిమితి చేరింది',
      'mood_update_limit': 'మీరు రోజుకు 3 సార్లు మాత్రమే మీ మూడ్‌ను నవీకరించవచ్చు. ఈరోజు మీ పరిమితి పూర్తయింది. దయచేసి 12:00 AM తర్వాత మళ్లీ ప్రయత్నించండి.',
      'mood_updated': 'మూడ్ నవీకరించబడింది',
      'unable_to_update_mood': 'మూడ్‌ను నవీకరించడంలో విఫలమైంది. దయచేసి తర్వాత మళ్లీ ప్రయత్నించండి.',
      'profile_updated': 'ప్రొఫైల్ నవీకరించబడింది',
      'failed_to_update_profile': 'ప్రొఫైల్‌ను నవీకరించడంలో విఫలమైంది',
      'soul_support_user': 'సౌల్ సపోర్ట్ వినియోగదారు',
      // Wellness Extras
      'advanced_care_support': 'అధునాతన సంరక్షణ మద్దతు',
      'professional_guidance_when_needed': 'మీకు అవసరమైనప్పుడు వృత్తిపరమైన మార్గదర్శకత్వం',
      'insights_reports': 'అంతర్దృష్టులు మరియు నివేదికలు',
      'mindcare_booster': 'మైండ్‌కేర్ బూస్టర్',
      'recharge_room': 'రీఛార్జ్ రూమ్',
      // Form fields
      'first_name': 'మొదటి పేరు',
      'middle_name': 'మధ్య పేరు',
      'last_name': 'చివరి పేరు',
      'age': 'వయసు',
      'gender': 'లింగం',
      'male': 'పురుషుడు',
      'female': 'స్త్రీ',
      'other': 'ఇతర',
      'prefer_not_to_say': 'చెప్పకూడదని ఇష్టపడుతున్నాను',
      'phone_number': 'ఫోన్ నంబర్',
      'contact_details': 'సంప్రదింపు వివరాలు',
      'save_changes': 'మార్పులను సేవ్ చేయండి',
      'basic_info': 'ప్రాథమిక సమాచారం',
      'too_short': 'చాలా చిన్నది',
      'enter_valid_number': 'వైధమైన సంఖ్య నమోదు చేయండి',
      'enter_realistic_age': 'వాస్తవిక వయసు నమోదు చేయండి',
      'enter_valid_phone': 'వైధమైన ఫోన్ నంబర్ నమోదు చేయండి',
      'tap_send_otp_first': 'మొదట "OTP పంపండి" నొక్కండి',
      'enter_otp': 'OTP నమోదు చేయండి',
      'otp_must_be_6_digits': 'OTP 6 అంకెలు ఉండాలి',
      'use_at_least_8_characters': 'కనీసం 8 అక్షరాలను ఉపయోగించండి',
      'add_at_least_1_uppercase': 'కనీసం 1 పెద్ద అక్షరాన్ని జోడించండి',
      'add_at_least_1_number': 'కనీసం 1 సంఖ్యను జోడించండి',
      'select_gender': 'లింగాన్ని ఎంచుకోండి',
      'otp_sent_to': 'OTP పంపబడింది',
      'failed_to_send_otp': 'OTP పంపడంలో విఫలమైంది',
      'please_request_otp_first': 'దయచేసి మొదట OTP అభ్యర్థించండి',
      'otp_verification_failed': 'OTP ధృవీకరణ విఫలమైంది',
      'email_verified': 'ఇమెయిల్ ధృవీకరించబడింది',
      'please_verify_email_otp': 'దయచేసి మొదట మీ ఇమెయిల్ OTPని ధృవీకరించండి',
      'verification_token_missing': 'ధృవీకరణ టోకెన్ లేదు. దయచేసి OTPని మళ్లీ ధృవీకరించండి.',
      'must_agree_to_terms': 'మీరు నిబంధనలు & గోప్యతకు అంగీకరించాలి',
      'registration_failed': 'నమోదు విఫలమైంది',
      'account_created_for': '{name} కోసం ఖాతా సృష్టించబడింది. మీరు ఇప్పుడు సైన్ ఇన్ చేయవచ్చు.',
      'preferred_nickname': 'ఇష్టపడిన / మారుపేరు (కౌన్‌సెలర్‌లకు చూపబడుతుంది)',
      // Assessment
      'ai_mental_health_check': 'AI మానసిక ఆరోగ్య తనిఖీ',
      'assessment_intro': 'మీరు ఎలా చేస్తున్నారో ప్రతిబింబించడానికి కొంత సమయం తీసుకోండి. మీ మూడ్ మరియు ఒత్తిడి స్థాయిలపై AI-నిర్దేశిత అంతర్దృష్టులను పొందడానికి కొన్ని త్వరిత ప్రశ్నలకు సమాధానం ఇవ్వండి.',
      'your_ai_assessment': 'మీ AI మూల్యాంకనం',
      'please_answer_all_questions': 'మీ మూల్యాంకనాన్ని పొందడానికి ముందు దయచేసి అన్ని ప్రశ్నలకు సమాధానం ఇవ్వండి.',
      // About page
      'about_us_title': 'మా గురించి',
      'our_vision': 'మా దృష్టి',
      'our_vision_text': 'సాంకేతికత మరియు సానుభూతి ద్వారా మానసిక శాంతి మరియు మద్దతును తీసుకురావడం.',
      'our_approach': 'మా విధానం',
      'our_approach_text': 'నిరంతర క్షేమం కోసం AI + వృత్తిపరమైన కౌన్‌సెలింగ్ సమన్వయం.',
      'our_team': 'మా బృందం',
      'our_team_text': 'ధృవీకరించబడిన మనస్తత్వవేత్తలు, క్లినికల్ సలహాదారులు మరియు ఆరోగ్య కోచ్‌లు.',
      'ethics': 'నీతి',
      'ethics_text': 'గోప్యత, భద్రత మరియు బలవంతంగా బహిర్గతం చేయకూడదు.',
      'contact_info': 'సంప్రదింపు సమాచారం',
      'location': 'స్థానం: హైదరాబాద్, భారతదేశం',
      // Terms & Guidelines
      'community_usage_guidelines': 'కమ్యూనిటీ & ఉపయోగ మార్గదర్శకాలు',
      'our_commitment': 'సురక్షితమైన, మద్దతు వాతావరణానికి మా కట్టుబాటు',
      'respect_confidentiality': 'గౌరవం & గోప్యత',
      'responsible_communication': 'బాధ్యతాయుతమైన కమ్యూనికేషన్',
      'content_standards': 'కంటెంట్ ప్రమాణాలు',
      'terms_conditions_content': 'నిబంధనలు & షరతులు కంటెంట్ ప్లేస్‌హోల్డర్. మీరు ఇక్కడ సిద్ధం చేసిన వాస్తవ చట్టపరమైన కంటెంట్‌ను ఉపయోగించండి (T&C, సంక్షోభ ప్రోటోకాల్, గోప్యత మినహాయింపులు, బాధ్యత పరిమితులు).',
      // Assessment questions
      'assessment_q1': 'మీరు ఇటీవల ఎలా భావిస్తున్నారు?',
      'assessment_q1_o1': 'చాలా తక్కువ',
      'assessment_q1_o2': 'తక్కువ',
      'assessment_q1_o3': 'తటస్థ',
      'assessment_q1_o4': 'సానుకూల',
      'assessment_q1_o5': 'చాలా సానుకూల',
      'assessment_q2': 'మీ నిద్ర నాణ్యత ఎలా ఉంది?',
      'assessment_q2_o1': 'చెడ్డ',
      'assessment_q2_o2': 'సరసమైన',
      'assessment_q2_o3': 'సగటు',
      'assessment_q2_o4': 'మంచి',
      'assessment_q2_o5': 'అద్భుతమైన',
      'assessment_q3': 'మీరు ఎంత తరచుగా ఆందోళన భావిస్తారు?',
      'assessment_q3_o1': 'అరుదుగా',
      'assessment_q3_o2': 'కొన్నిసార్లు',
      'assessment_q3_o3': 'తరచుగా',
      'assessment_q3_o4': 'చాలా తరచుగా',
      'assessment_q3_o5': 'ఎల్లప్పుడూ',
      'assessment_q4': 'మీరు రోజులో ఎంత శక్తివంతంగా భావిస్తారు?',
      'assessment_q4_o1': 'అలసిపోయిన',
      'assessment_q4_o2': 'తక్కువ',
      'assessment_q4_o3': 'మధ్యస్థ',
      'assessment_q4_o4': 'శక్తివంతమైన',
      'assessment_q4_o5': 'చాలా శక్తివంతమైన',
      'assessment_q5': 'మీ చుట్టూ ఉన్న వ్యక్తుల నుండి మీరు ఎంత మద్దతు భావిస్తారు?',
      'assessment_q5_o1': 'అస్సలు లేదు',
      'assessment_q5_o2': 'అరుదుగా',
      'assessment_q5_o3': 'కొన్నిసార్లు',
      'assessment_q5_o4': 'తరచుగా',
      'assessment_q5_o5': 'ఎల్లప్పుడూ',
      'assessment_q6': 'మీరు ప్రస్తుతం ఒత్తిడిని ఎంత బాగా నిర్వహిస్తున్నారు?',
      'assessment_q6_o1': 'అధికంగా',
      'assessment_q6_o2': 'పోరాడుతున్న',
      'assessment_q6_o3': 'సరిపోతున్న',
      'assessment_q6_o4': 'బాగా నిర్వహిస్తున్న',
      'assessment_q6_o5': 'వర్ధిల్లుతున్న',
      // Assessment result labels
      'assessment_score': 'స్కోర్',
      'assessment_category': 'వర్గం',
      'assessment_recommendation': 'సిఫార్సు',
      // Register screen - additional
      'code': 'కోడ్',
      'phone_number_field': 'ఫోన్ నంబర్',
      'send_otp': 'OTP పంపండి',
      'verify_email': 'ఇమెయిల్ ధృవీకరించండి',
      'verify_otp_now': 'ఇప్పుడు OTP ధృవీకరించండి',
      'enter_6_digit_code': 'మీ ఇమెయిల్‌కు పంపబడిన 6-అంకెల కోడ్‌ను నమోదు చేయండి.',
      'verify_otp': 'OTP ధృవీకరించండి',
      'didnt_receive_code': 'కోడ్ రాలేదా?',
      'resend_code': 'కోడ్‌ను మళ్లీ పంపండి',
      'security_consent': 'భద్రత & సమ్మతి',
      'confirm_password_field': 'పాస్వర్డ్ నిర్ధారించండి',
      'i_agree_to': 'నేను అంగీకరిస్తున్నాను',
      'and': 'మరియు',
      'creating_account': 'ఖాతా సృష్టిస్తోంది…',
      'sign_up': 'సైన్ అప్',
      'tip': 'చిట్కా',
      'retake_assessment': 'మూల్యాంకనాన్ని మళ్లీ తీసుకోండి',
      'could_not_save_assessment': 'సర్వర్‌కు మూల్యాంకనాన్ని సేవ్ చేయడంలో విఫలమైంది. స్థానిక ఫలితాలను చూపిస్తోంది.',
      'assessment_normal': 'సాధారణ',
      'assessment_mild': 'తేలిక',
      'assessment_moderate': 'మధ్యస్థ',
      'assessment_severe': 'తీవ్రమైన',
    },
    'hi': {
      'settings': 'सेटिंग्स',
      'account': 'खाता',
      'manage_account_details': 'अपने खाता विवरण प्रबंधित करें',
      'notifications': 'सूचनाएं',
      'receive_updates': 'अपडेट और अनुस्मारक प्राप्त करें',
      'use_dark_mode': 'डार्क मोड का उपयोग करें',
      'reduce_eye_strain': 'आंखों के तनाव को कम करें और बैटरी बचाएं',
      'language': 'भाषा',
      'privacy_security': 'गोपनीयता और सुरक्षा',
      'manage_permissions': 'अनुमतियां और डेटा प्रबंधित करें',
      'about': 'के बारे में',
      'app_version': 'ऐप संस्करण और कानूनी जानकारी',
      'terms_conditions': 'नियम और शर्तें',
      'contact_feedback': 'संपर्क और प्रतिक्रिया',
      'logout': 'लॉगआउट',
      'logout_confirmation': 'क्या आप वाकई लॉगआउट करना चाहते हैं?',
      'cancel': 'रद्द करें',
      'dashboard': 'डैशबोर्ड',
      'connect_counsellor': 'काउंसलर से जुड़ें',
      'history_center': 'इतिहास केंद्र',
      'my_wellness_plan': 'मेरी कल्याण योजना',
      'my_journal': 'मेरी पत्रिका',
      'schedule': 'अनुसूची',
      'professional_guidance': 'पेशेवर मार्गदर्शन',
      'about_us': 'हमारे बारे में',
      'privacy_policy': 'गोपनीयता नीति',
      // Login/Register
      'login': 'लॉगिन',
      'email_or_phone': 'ईमेल या फोन नंबर',
      'password': 'पासवर्ड',
      'forgot_password': 'पासवर्ड भूल गए?',
      'enter_email_or_phone': 'ईमेल या फोन नंबर दर्ज करें',
      'enter_valid_email_or_phone': 'वैध ईमेल या फोन दर्ज करें',
      'enter_password': 'अपना पासवर्ड दर्ज करें',
      'password_min_length': 'पासवर्ड कम से कम 6 अक्षर का होना चाहिए',
      'sign_in': 'साइन इन',
      'register': 'पंजीकरण',
      'create_account': 'खाता बनाएं',
      'already_have_account': 'पहले से खाता है?',
      'dont_have_account': 'खाता नहीं है?',
      'full_name': 'पूरा नाम',
      'enter_full_name': 'अपना पूरा नाम दर्ज करें',
      'email': 'ईमेल',
      'enter_email': 'अपना ईमेल दर्ज करें',
      'enter_valid_email': 'वैध ईमेल दर्ज करें',
      'phone': 'फोन',
      'enter_phone': 'अपना फोन नंबर दर्ज करें',
      'confirm_password': 'पासवर्ड की पुष्टि करें',
      'passwords_do_not_match': 'पासवर्ड मेल नहीं खाते',
      // Home/Dashboard
      'quick_access': 'त्वरित पहुंच',
      'essential_wellness_services': 'आवश्यक कल्याण सेवाएं',
      'welcome': 'स्वागत है',
      'hello': 'नमस्ते',
      'profile_completion': 'प्रोफ़ाइल पूर्णता',
      'complete_profile': 'प्रोफ़ाइल पूरी करें',
      'mood_tracker': 'मूड ट्रैकर',
      'how_are_you_feeling': 'आप कैसा महसूस कर रहे हैं?',
      'upcoming_sessions': 'आगामी सत्र',
      'no_upcoming_sessions': 'कोई आगामी सत्र नहीं',
      'view_all': 'सभी देखें',
      // Common actions
      'save': 'सहेजें',
      'delete': 'हटाएं',
      'edit': 'संपादित करें',
      'close': 'बंद करें',
      'back': 'वापस',
      'next': 'अगला',
      'previous': 'पिछला',
      'submit': 'जमा करें',
      'retry': 'पुनः प्रयास करें',
      'loading': 'लोड हो रहा है...',
      'error': 'त्रुटि',
      'success': 'सफलता',
      'ok': 'ठीक है',
      'yes': 'हाँ',
      'no': 'नहीं',
      // Chat/Messages
      'chat': 'चैट',
      'messages': 'संदेश',
      'send_message': 'संदेश भेजें',
      'type_message': 'संदेश टाइप करें...',
      'no_messages': 'अभी तक कोई संदेश नहीं',
      'active': 'सक्रिय',
      'completed': 'पूर्ण',
      'waiting': 'प्रतीक्षा',
      // Calls
      'calls': 'कॉल',
      'call_history': 'कॉल इतिहास',
      'no_call_history': 'कोई कॉल इतिहास नहीं',
      // Payments/Wallet
      'payments': 'भुगतान',
      'wallet': 'वॉलेट',
      'wallet_balance': 'वॉलेट बैलेंस',
      'recharge': 'रिचार्ज',
      'minutes': 'मिनट',
      // Mood
      'mood': 'मूड',
      'mood_history': 'मूड इतिहास',
      'record_mood': 'मूड रिकॉर्ड करें',
      // Common features
      'meditation': 'ध्यान',
      'breathing': 'सांस लेना',
      'music': 'संगीत',
      'journal': 'जर्नल',
      'affirmations': 'पुष्टिकरण',
      'daily_affirmation': 'दैनिक पुष्टिकरण',
      'your_daily_affirmation': 'आपका दैनिक पुष्टिकरण',
      'affirmation_copied': 'पुष्टिकरण क्लिपबोर्ड पर कॉपी किया गया',
      'affirmation_share_subject': 'SoulSupport से दैनिक पुष्टिकरण',
      'affirmation_updates_daily': 'यह पुष्टिकरण हर दिन स्वचालित रूप से अपडेट होता है',
      'failed_to_load_affirmation': 'दैनिक पुष्टिकरण लोड करने में विफल',
      'no_affirmation_available': 'कोई पुष्टिकरण उपलब्ध नहीं',
      'copy': 'कॉपी',
      'share': 'साझा करें',
      'refresh': 'रीफ़्रेश',
      'assessment': 'मूल्यांकन',
      'support_groups': 'सहायता समूह',
      // Error messages
      'unable_to_load_chat_history': 'चैट इतिहास लोड करने में असमर्थ। कृपया पुनः प्रयास करें।',
      'unable_to_load_wallet': 'वॉलेट जानकारी लोड करने में असमर्थ। कृपया पुनः प्रयास करें।',
      'unable_to_load_mood_history': 'मूड इतिहास लोड करने में असमर्थ। कृपया पुनः प्रयास करें।',
      'unable_to_load_call_history': 'कॉल इतिहास लोड करने में असमर्थ। कृपया पुनः प्रयास करें।',
      'no_chat_history_message': 'काउंसलर के साथ आपकी चैट बातचीत यहां दिखाई जाएगी।',
      // Home screen
      'welcome_back': 'वापसी पर स्वागत है',
      'wellness_momentum': 'आज अपनी कल्याण गति को मजबूत रखें।',
      'daily_mood_checkin': 'दैनिक मूड चेक-इन',
      'tap_how_you_feel': 'आज आप कैसा महसूस कर रहे हैं, टैप करें और ठीक करने के लिए स्लाइड करें।',
      'very_bad': 'बहुत बुरा',
      'bad': 'बुरा',
      'neutral': 'तटस्थ',
      'good': 'अच्छा',
      'excellent': 'उत्कृष्ट',
      'mood_score': 'मूड स्कोर',
      'todays_note': 'आज का नोट',
      'feeling_okay': 'ठीक लग रहा है',
      'need_support': 'समर्थन चाहिए',
      'resets_at': 'रीसेट होता है',
      'updates_left': 'शेष अपडेट',
      'local_time': 'स्थानीय समय',
      'upcoming': 'आगामी',
      'check_planned_sessions': 'अपने नियोजित सत्रों और दैनिक आत्म-देखभाल अनुस्मारकों की जांच करें।',
      'view': 'देखें',
      'schedule_session': 'सत्र निर्धारित करें',
      'book_appointment': 'अपॉइंटमेंट बुक करें',
      'mental_health': 'मानसिक स्वास्थ्य',
      'take_assessment': 'मूल्यांकन करें',
      'expert_connect': 'विशेषज्ञ से जुड़ें',
      'find_counsellor': 'काउंसलर खोजें',
      'start_session': 'सत्र शुरू करें',
      'wellness_journal': 'कल्याण जर्नल',
      'track_progress': 'प्रगति ट्रैक करें',
      'join_community': 'समुदाय में शामिल हों',
      'terms_short': 'नियम',
      'privacy_short': 'गोपनीयता',
      'guidelines': 'दिशानिर्देश',
      'about_short': 'के बारे में',
      'daily_limit_reached': 'दैनिक सीमा पहुंच गई',
      'mood_update_limit': 'आप दिन में केवल 3 बार अपना मूड अपडेट कर सकते हैं। आज आपकी सीमा पूरी हो गई है। कृपया 12:00 AM के बाद पुनः प्रयास करें।',
      'mood_updated': 'मूड अपडेट हो गया',
      'unable_to_update_mood': 'मूड अपडेट करने में असमर्थ। कृपया बाद में पुनः प्रयास करें।',
      'profile_updated': 'प्रोफ़ाइल अपडेट हो गई',
      'failed_to_update_profile': 'प्रोफ़ाइल अपडेट करने में विफल',
      'soul_support_user': 'सोल सपोर्ट उपयोगकर्ता',
      // Wellness Extras
      'advanced_care_support': 'उन्नत देखभाल सहायता',
      'professional_guidance_when_needed': 'जब आपको इसकी आवश्यकता हो तो पेशेवर मार्गदर्शन',
      'insights_reports': 'अंतर्दृष्टि और रिपोर्ट',
      'mindcare_booster': 'माइंडकेयर बूस्टर',
      'recharge_room': 'रिचार्ज रूम',
      // Form fields
      'first_name': 'पहला नाम',
      'middle_name': 'मध्य नाम',
      'last_name': 'अंतिम नाम',
      'age': 'उम्र',
      'gender': 'लिंग',
      'male': 'पुरुष',
      'female': 'महिला',
      'other': 'अन्य',
      'prefer_not_to_say': 'कहना पसंद नहीं',
      'phone_number': 'फोन नंबर',
      'contact_details': 'संपर्क विवरण',
      'save_changes': 'परिवर्तन सहेजें',
      'basic_info': 'मूल जानकारी',
      'too_short': 'बहुत छोटा',
      'enter_valid_number': 'वैध संख्या दर्ज करें',
      'enter_realistic_age': 'वास्तविक उम्र दर्ज करें',
      'enter_valid_phone': 'वैध फोन नंबर दर्ज करें',
      'tap_send_otp_first': 'पहले "OTP भेजें" टैप करें',
      'enter_otp': 'OTP दर्ज करें',
      'otp_must_be_6_digits': 'OTP 6 अंकों का होना चाहिए',
      'use_at_least_8_characters': 'कम से कम 8 अक्षरों का उपयोग करें',
      'add_at_least_1_uppercase': 'कम से कम 1 बड़ा अक्षर जोड़ें',
      'add_at_least_1_number': 'कम से कम 1 संख्या जोड़ें',
      'select_gender': 'लिंग चुनें',
      'otp_sent_to': 'OTP भेजा गया',
      'failed_to_send_otp': 'OTP भेजने में विफल',
      'please_request_otp_first': 'कृपया पहले OTP अनुरोध करें',
      'otp_verification_failed': 'OTP सत्यापन विफल',
      'email_verified': 'ईमेल सत्यापित',
      'please_verify_email_otp': 'कृपया पहले अपना ईमेल OTP सत्यापित करें',
      'verification_token_missing': 'सत्यापन टोकन गुम है। कृपया OTP को फिर से सत्यापित करें।',
      'must_agree_to_terms': 'आपको नियम और गोपनीयता से सहमत होना चाहिए',
      'registration_failed': 'पंजीकरण विफल',
      'account_created_for': '{name} के लिए खाता बनाया गया। अब आप साइन इन कर सकते हैं।',
      'preferred_nickname': 'पसंदीदा / उपनाम (काउंसलर को दिखाया जाता है)',
      // Assessment
      'ai_mental_health_check': 'AI मानसिक स्वास्थ्य जांच',
      'assessment_intro': 'एक पल के लिए सोचें कि आप कैसा कर रहे हैं। अपने मूड और तनाव के स्तर पर AI-निर्देशित अंतर्दृष्टि प्राप्त करने के लिए कुछ त्वरित प्रश्नों के उत्तर दें।',
      'your_ai_assessment': 'आपका AI मूल्यांकन',
      'please_answer_all_questions': 'कृपया अपना मूल्यांकन प्राप्त करने से पहले सभी प्रश्नों के उत्तर दें।',
      // About page
      'about_us_title': 'हमारे बारे में',
      'our_vision': 'हमारी दृष्टि',
      'our_vision_text': 'तकनीक और सहानुभूति के माध्यम से मानसिक शांति और समर्थन लाना।',
      'our_approach': 'हमारा दृष्टिकोण',
      'our_approach_text': 'निरंतर कल्याण के लिए AI + पेशेवर परामर्श सहयोग।',
      'our_team': 'हमारी टीम',
      'our_team_text': 'प्रमाणित मनोवैज्ञानिक, नैदानिक सलाहकार और कल्याण कोच।',
      'ethics': 'नैतिकता',
      'ethics_text': 'गोपनीयता, सुरक्षा और कोई जबरदस्ती प्रकटीकरण नहीं।',
      'contact_info': 'संपर्क जानकारी',
      'location': 'स्थान: हैदराबाद, भारत',
      // Terms & Guidelines
      'community_usage_guidelines': 'समुदाय और उपयोग दिशानिर्देश',
      'our_commitment': 'एक सुरक्षित, सहायक वातावरण के लिए हमारी प्रतिबद्धता',
      'respect_confidentiality': 'सम्मान और गोपनीयता',
      'responsible_communication': 'जिम्मेदार संचार',
      'content_standards': 'सामग्री मानक',
      'terms_conditions_content': 'नियम और शर्तें सामग्री प्लेसहोल्डर। यहां आपके द्वारा तैयार की गई वास्तविक कानूनी सामग्री का उपयोग करें (T&C, संकट प्रोटोकॉल, गोपनीयता अपवाद, देयता की सीमाएं)।',
      // Assessment questions
      'assessment_q1': 'आप हाल ही में कैसा महसूस कर रहे हैं?',
      'assessment_q1_o1': 'बहुत कम',
      'assessment_q1_o2': 'कम',
      'assessment_q1_o3': 'तटस्थ',
      'assessment_q1_o4': 'सकारात्मक',
      'assessment_q1_o5': 'बहुत सकारात्मक',
      'assessment_q2': 'आपकी नींद की गुणवत्ता कैसी है?',
      'assessment_q2_o1': 'खराब',
      'assessment_q2_o2': 'ठीक',
      'assessment_q2_o3': 'औसत',
      'assessment_q2_o4': 'अच्छा',
      'assessment_q2_o5': 'उत्कृष्ट',
      'assessment_q3': 'आप कितनी बार चिंतित महसूस करते हैं?',
      'assessment_q3_o1': 'शायद ही कभी',
      'assessment_q3_o2': 'कभी-कभी',
      'assessment_q3_o3': 'अक्सर',
      'assessment_q3_o4': 'बहुत अक्सर',
      'assessment_q3_o5': 'हमेशा',
      'assessment_q4': 'आप दिन के दौरान कितना ऊर्जावान महसूस करते हैं?',
      'assessment_q4_o1': 'थका हुआ',
      'assessment_q4_o2': 'कम',
      'assessment_q4_o3': 'मध्यम',
      'assessment_q4_o4': 'ऊर्जावान',
      'assessment_q4_o5': 'बहुत ऊर्जावान',
      'assessment_q5': 'आप अपने आस-पास के लोगों से कितना समर्थित महसूस करते हैं?',
      'assessment_q5_o1': 'बिल्कुल नहीं',
      'assessment_q5_o2': 'शायद ही कभी',
      'assessment_q5_o3': 'कभी-कभी',
      'assessment_q5_o4': 'अक्सर',
      'assessment_q5_o5': 'हमेशा',
      'assessment_q6': 'आप अभी तनाव का प्रबंधन कितना अच्छा कर रहे हैं?',
      'assessment_q6_o1': 'अभिभूत',
      'assessment_q6_o2': 'संघर्ष कर रहे',
      'assessment_q6_o3': 'सामना कर रहे',
      'assessment_q6_o4': 'अच्छी तरह से प्रबंधन',
      'assessment_q6_o5': 'फल-फूल रहे',
      // Assessment result labels
      'assessment_score': 'स्कोर',
      'assessment_category': 'श्रेणी',
      'assessment_recommendation': 'सिफारिश',
      // Register screen - additional
      'code': 'कोड',
      'phone_number_field': 'फोन नंबर',
      'send_otp': 'OTP भेजें',
      'verify_email': 'ईमेल सत्यापित करें',
      'verify_otp_now': 'अभी OTP सत्यापित करें',
      'enter_6_digit_code': 'अपने ईमेल पर भेजे गए 6-अंकीय कोड दर्ज करें।',
      'resend_otp': 'OTP पुनः भेजें',
      // Assessment feedback
      'tip': 'सुझाव',
      'retake_assessment': 'मूल्यांकन पुनः लें',
      'analyzing_responses': 'आपके उत्तरों का विश्लेषण कर रहे हैं...',
      'assessment_perfect_score': '🎉 वाह! आपने एक सही स्कोर हासिल किया! आप अद्भुत कल्याण की स्थिति में हैं!',
      'assessment_perfect_tip': 'जो आप कर रहे हैं वह जारी रखें - आप वास्तव में फल-फूल रहे हैं! दूसरों के साथ अपनी सकारात्मक ऊर्जा साझा करने पर विचार करें।',
      'assessment_excellent_score': '🌟 उत्कृष्ट! आप मानसिक कल्याण की उत्कृष्ट स्थिति में हैं!',
      'assessment_excellent_tip': 'आपकी सकारात्मक आदतें स्पष्ट रूप से काम कर रही हैं। अपने कल्याण को पोषित करना जारी रखें और अपने आस-पास के लोगों को प्रेरित करें।',
      'assessment_good_score': 'आप सकारात्मक और स्थिर मूड में दिखाई दे रहे हैं। अपने कल्याण को पोषित करना जारी रखें।',
      'assessment_good_tip': 'अपनी आदतों को जारी रखें जो अच्छी तरह से काम करती हैं—शायद आज किसी के साथ अपनी सकारात्मकता साझा करें।',
      'assessment_moderate_score': 'आप थोड़ा तनावग्रस्त लग रहे हैं लेकिन आम तौर पर संतुलित हैं।',
      'assessment_moderate_tip': 'ग्राउंडेड रहने के लिए एक छोटा माइंडफुलनेस ब्रेक या जर्नलिंग आज़माएं।',
      'assessment_low_score': 'आप अभी कुछ तनाव या कम मूड का अनुभव कर रहे होंगे।',
      'assessment_low_tip': 'एक दोस्त से संपर्क करने और आज गहरी सांस लेने का अभ्यास करने पर विचार करें।',
      'assessment_very_low_score': 'आपके उत्तर उल्लेखनीय तनाव या कम मूड का सुझाव देते हैं।',
      'assessment_very_low_tip': 'किसी विश्वसनीय व्यक्ति या मानसिक स्वास्थ्य पेशेवर से बात करना मददगार हो सकता है।',
      'enter_otp_code': 'अपने ईमेल पर भेजा गया OTP कोड दर्ज करें',
      'verify_otp': 'OTP सत्यापित करें',
      'didnt_receive_code': 'कोई कोड नहीं मिला? ',
      'security_consent': 'सुरक्षा और सहमति',
      'i_agree_to': 'मैं इससे सहमत हूं ',
      'terms_and': ' और ',
      'privacy_policy_text': 'गोपनीयता नीति',
      'creating_account': 'खाता बना रहे हैं…',
      'create_account_button': 'खाता बनाएं',
      'sign_up': 'साइन अप',
      'resend_code': 'कोड पुनः भेजें',
      'confirm_password_field': 'पासवर्ड की पुष्टि करें',
      'and': 'और',
      'could_not_save_assessment': 'सर्वर पर मूल्यांकन सहेज नहीं सके। स्थानीय परिणाम दिखा रहे हैं।',
      'assessment_normal': 'सामान्य',
      'assessment_mild': 'हल्का',
      'assessment_moderate': 'मध्यम',
      'assessment_severe': 'गंभीर',
    },
  };
  
  String translate(String key) {
    return _localizedValues[locale.languageCode]?[key] ?? 
           _localizedValues['en']?[key] ?? 
           key;
  }
  
  // Getters for common strings
  String get settings => translate('settings');
  String get account => translate('account');
  String get manageAccountDetails => translate('manage_account_details');
  String get notifications => translate('notifications');
  String get receiveUpdates => translate('receive_updates');
  String get useDarkMode => translate('use_dark_mode');
  String get reduceEyeStrain => translate('reduce_eye_strain');
  String get language => translate('language');
  String get privacySecurity => translate('privacy_security');
  String get managePermissions => translate('manage_permissions');
  String get about => translate('about');
  String get appVersion => translate('app_version');
  String get termsConditions => translate('terms_conditions');
  String get contactFeedback => translate('contact_feedback');
  String get logout => translate('logout');
  String get logoutConfirmation => translate('logout_confirmation');
  String get cancel => translate('cancel');
  String get dashboard => translate('dashboard');
  String get connectCounsellor => translate('connect_counsellor');
  String get historyCenter => translate('history_center');
  String get myWellnessPlan => translate('my_wellness_plan');
  String get myJournal => translate('my_journal');
  String get schedule => translate('schedule');
  String get professionalGuidance => translate('professional_guidance');
  String get aboutUs => translate('about_us');
  String get privacyPolicy => translate('privacy_policy');
  // Login/Register
  String get login => translate('login');
  String get emailOrPhone => translate('email_or_phone');
  String get password => translate('password');
  String get forgotPassword => translate('forgot_password');
  String get enterEmailOrPhone => translate('enter_email_or_phone');
  String get enterValidEmailOrPhone => translate('enter_valid_email_or_phone');
  String get enterPassword => translate('enter_password');
  String get passwordMinLength => translate('password_min_length');
  String get signIn => translate('sign_in');
  String get register => translate('register');
  String get createAccount => translate('create_account');
  String get alreadyHaveAccount => translate('already_have_account');
  String get dontHaveAccount => translate('dont_have_account');
  String get fullName => translate('full_name');
  String get enterFullName => translate('enter_full_name');
  String get email => translate('email');
  String get enterEmail => translate('enter_email');
  String get enterValidEmail => translate('enter_valid_email');
  String get phone => translate('phone');
  String get enterPhone => translate('enter_phone');
  String get confirmPassword => translate('confirm_password');
  String get passwordsDoNotMatch => translate('passwords_do_not_match');
  // Home/Dashboard
  String get quickAccess => translate('quick_access');
  String get essentialWellnessServices => translate('essential_wellness_services');
  String get welcome => translate('welcome');
  String get hello => translate('hello');
  String get profileCompletion => translate('profile_completion');
  String get completeProfile => translate('complete_profile');
  String get moodTracker => translate('mood_tracker');
  String get howAreYouFeeling => translate('how_are_you_feeling');
  String get upcomingSessions => translate('upcoming_sessions');
  String get noUpcomingSessions => translate('no_upcoming_sessions');
  String get viewAll => translate('view_all');
  // Common actions
  String get save => translate('save');
  String get delete => translate('delete');
  String get edit => translate('edit');
  String get close => translate('close');
  String get back => translate('back');
  String get next => translate('next');
  String get previous => translate('previous');
  String get submit => translate('submit');
  String get retry => translate('retry');
  String get loading => translate('loading');
  String get error => translate('error');
  String get success => translate('success');
  String get ok => translate('ok');
  String get yes => translate('yes');
  String get no => translate('no');
  // Chat/Messages
  String get chat => translate('chat');
  String get messages => translate('messages');
  String get sendMessage => translate('send_message');
  String get typeMessage => translate('type_message');
  String get noMessages => translate('no_messages');
  String get active => translate('active');
  String get completed => translate('completed');
  String get waiting => translate('waiting');
  // Calls
  String get calls => translate('calls');
  String get callHistory => translate('call_history');
  String get noCallHistory => translate('no_call_history');
  // Payments/Wallet
  String get payments => translate('payments');
  String get wallet => translate('wallet');
  String get walletBalance => translate('wallet_balance');
  String get recharge => translate('recharge');
  String get minutes => translate('minutes');
  // Mood
  String get mood => translate('mood');
  String get moodHistory => translate('mood_history');
  String get recordMood => translate('record_mood');
  // Common features
  String get meditation => translate('meditation');
  String get breathing => translate('breathing');
  String get music => translate('music');
  String get journal => translate('journal');
  String get affirmations => translate('affirmations');
  String get dailyAffirmation => translate('daily_affirmation');
  String get yourDailyAffirmation => translate('your_daily_affirmation');
  String get affirmationCopied => translate('affirmation_copied');
  String get affirmationShareSubject => translate('affirmation_share_subject');
  String get affirmationUpdatesDaily => translate('affirmation_updates_daily');
  String get failedToLoadAffirmation => translate('failed_to_load_affirmation');
  String get noAffirmationAvailable => translate('no_affirmation_available');
  String get copy => translate('copy');
  String get share => translate('share');
  String get refresh => translate('refresh');
  String get assessment => translate('assessment');
  String get supportGroups => translate('support_groups');
  // Home screen
  String get welcomeBack => translate('welcome_back');
  String get wellnessMomentum => translate('wellness_momentum');
  String get dailyMoodCheckin => translate('daily_mood_checkin');
  String get tapHowYouFeel => translate('tap_how_you_feel');
  String get veryBad => translate('very_bad');
  String get bad => translate('bad');
  String get neutral => translate('neutral');
  String get good => translate('good');
  String get excellent => translate('excellent');
  String get moodScore => translate('mood_score');
  String get todaysNote => translate('todays_note');
  String get feelingOkay => translate('feeling_okay');
  String get needSupport => translate('need_support');
  String get resetsAt => translate('resets_at');
  String get updatesLeft => translate('updates_left');
  String get localTime => translate('local_time');
  String get upcoming => translate('upcoming');
  String get checkPlannedSessions => translate('check_planned_sessions');
  String get view => translate('view');
  String get scheduleSession => translate('schedule_session');
  String get bookAppointment => translate('book_appointment');
  String get mentalHealth => translate('mental_health');
  String get takeAssessment => translate('take_assessment');
  String get expertConnect => translate('expert_connect');
  String get findCounsellor => translate('find_counsellor');
  String get startSession => translate('start_session');
  String get wellnessJournal => translate('wellness_journal');
  String get findJournals => translate('Find Journals');
  String get joinCommunity => translate('join_community');
  String get termsShort => translate('terms_short');
  String get privacyShort => translate('privacy_short');
  String get guidelines => translate('guidelines');
  String get aboutShort => translate('about_short');
  String get dailyLimitReached => translate('daily_limit_reached');
  String get moodUpdateLimit => translate('mood_update_limit');
  String get moodUpdated => translate('mood_updated');
  String get unableToUpdateMood => translate('unable_to_update_mood');
  String get profileUpdated => translate('profile_updated');
  String get failedToUpdateProfile => translate('failed_to_update_profile');
  String get soulSupportUser => translate('soul_support_user');
  // Wellness Extras
  String get advancedCareSupport => translate('advanced_care_support');
  String get professionalGuidanceWhenNeeded => translate('professional_guidance_when_needed');
  String get insightsReports => translate('insights_reports');
  String get mindcareBooster => translate('mindcare_booster');
  String get rechargeRoom => translate('recharge_room');
  // Form fields
  String get firstName => translate('first_name');
  String get middleName => translate('middle_name');
  String get lastName => translate('last_name');
  String get age => translate('age');
  String get gender => translate('gender');
  String get male => translate('male');
  String get female => translate('female');
  String get other => translate('other');
  String get preferNotToSay => translate('prefer_not_to_say');
  String get phoneNumber => translate('phone_number');
  String get contactDetails => translate('contact_details');
  String get saveChanges => translate('save_changes');
  String get basicInfo => translate('basic_info');
  String get tooShort => translate('too_short');
  String get enterValidNumber => translate('enter_valid_number');
  String get enterRealisticAge => translate('enter_realistic_age');
  String get enterValidPhone => translate('enter_valid_phone');
  String get tapSendOtpFirst => translate('tap_send_otp_first');
  String get enterOtp => translate('enter_otp');
  String get otpMustBe6Digits => translate('otp_must_be_6_digits');
  String get useAtLeast8Characters => translate('use_at_least_8_characters');
  String get addAtLeast1Uppercase => translate('add_at_least_1_uppercase');
  String get addAtLeast1Number => translate('add_at_least_1_number');
  String get selectGender => translate('select_gender');
  String get otpSentTo => translate('otp_sent_to');
  String get failedToSendOtp => translate('failed_to_send_otp');
  String get pleaseRequestOtpFirst => translate('please_request_otp_first');
  String get otpVerificationFailed => translate('otp_verification_failed');
  String get emailVerified => translate('email_verified');
  String get pleaseVerifyEmailOtp => translate('please_verify_email_otp');
  String get verificationTokenMissing => translate('verification_token_missing');
  String get mustAgreeToTerms => translate('must_agree_to_terms');
  String get registrationFailed => translate('registration_failed');
  String accountCreatedFor(String name) => translate('account_created_for').replaceAll('{name}', name);
  String get preferredNickname => translate('preferred_nickname');
  // Assessment
  String get wellnessPulse => translate('Wellness Pulse');
  String get assessmentIntro => translate('assessment_intro');
  String get yourAiAssessment => translate('your_ai_assessment');
  String get pleaseAnswerAllQuestions => translate('please_answer_all_questions');
  // About page
  String get aboutUsTitle => translate('about_us_title');
  String get ourVision => translate('our_vision');
  String get ourVisionText => translate('our_vision_text');
  String get ourApproach => translate('our_approach');
  String get ourApproachText => translate('our_approach_text');
  String get ourTeam => translate('our_team');
  String get ourTeamText => translate('our_team_text');
  String get ethics => translate('ethics');
  String get ethicsText => translate('ethics_text');
  String get contactInfo => translate('contact_info');
  String get location => translate('location');
  // Terms & Guidelines
  String get communityUsageGuidelines => translate('community_usage_guidelines');
  String get ourCommitment => translate('our_commitment');
  String get respectConfidentiality => translate('respect_confidentiality');
  String get responsibleCommunication => translate('responsible_communication');
  String get contentStandards => translate('content_standards');
  String get termsConditionsContent => translate('terms_conditions_content');
  // Additional getters for profile edit
  String get personalInformation => translate('personal_information');
  String get enterName => translate('enter_name');
  String get nicknameShownToCounsellors => translate('nickname_shown_to_counsellors');
  // Assessment
  String get assessmentQ1 => translate('assessment_q1');
  String get assessmentQ1O1 => translate('assessment_q1_o1');
  String get assessmentQ1O2 => translate('assessment_q1_o2');
  String get assessmentQ1O3 => translate('assessment_q1_o3');
  String get assessmentQ1O4 => translate('assessment_q1_o4');
  String get assessmentQ1O5 => translate('assessment_q1_o5');
  String get assessmentQ2 => translate('assessment_q2');
  String get assessmentQ2O1 => translate('assessment_q2_o1');
  String get assessmentQ2O2 => translate('assessment_q2_o2');
  String get assessmentQ2O3 => translate('assessment_q2_o3');
  String get assessmentQ2O4 => translate('assessment_q2_o4');
  String get assessmentQ2O5 => translate('assessment_q2_o5');
  String get assessmentQ3 => translate('assessment_q3');
  String get assessmentQ3O1 => translate('assessment_q3_o1');
  String get assessmentQ3O2 => translate('assessment_q3_o2');
  String get assessmentQ3O3 => translate('assessment_q3_o3');
  String get assessmentQ3O4 => translate('assessment_q3_o4');
  String get assessmentQ3O5 => translate('assessment_q3_o5');
  String get assessmentQ4 => translate('assessment_q4');
  String get assessmentQ4O1 => translate('assessment_q4_o1');
  String get assessmentQ4O2 => translate('assessment_q4_o2');
  String get assessmentQ4O3 => translate('assessment_q4_o3');
  String get assessmentQ4O4 => translate('assessment_q4_o4');
  String get assessmentQ4O5 => translate('assessment_q4_o5');
  String get assessmentQ5 => translate('assessment_q5');
  String get assessmentQ5O1 => translate('assessment_q5_o1');
  String get assessmentQ5O2 => translate('assessment_q5_o2');
  String get assessmentQ5O3 => translate('assessment_q5_o3');
  String get assessmentQ5O4 => translate('assessment_q5_o4');
  String get assessmentQ5O5 => translate('assessment_q5_o5');
  String get assessmentQ6 => translate('assessment_q6');
  String get assessmentQ6O1 => translate('assessment_q6_o1');
  String get assessmentQ6O2 => translate('assessment_q6_o2');
  String get assessmentQ6O3 => translate('assessment_q6_o3');
  String get assessmentQ6O4 => translate('assessment_q6_o4');
  String get assessmentQ6O5 => translate('assessment_q6_o5');
  String get assessmentScore => translate('assessment_score');
  String get assessmentCategory => translate('assessment_category');
  String get assessmentRecommendation => translate('assessment_recommendation');
  String get assessmentNormal => translate('assessment_normal');
  String get assessmentMild => translate('assessment_mild');
  String get assessmentModerate => translate('assessment_moderate');
  String get assessmentSevere => translate('assessment_severe');
  // Register screen - additional
  String get code => translate('code');
  String get phoneNumberField => translate('phone_number_field');
  String get sendOtp => translate('send_otp');
  String get verifyEmail => translate('verify_email');
  String get verifyOtpNow => translate('verify_otp_now');
  String get enter6DigitCode => translate('enter_6_digit_code');
  String get verifyOtp => translate('verify_otp');
  String get didntReceiveCode => translate('didnt_receive_code');
  String get resendCode => translate('resend_code');
  String get securityConsent => translate('security_consent');
  String get confirmPasswordField => translate('confirm_password_field');
  String get iAgreeTo => translate('i_agree_to');
  String get and => translate('and');
  String get creatingAccount => translate('creating_account');
  String get signUp => translate('sign_up');
  String get tip => translate('tip');
  String get retakeAssessment => translate('retake_assessment');
  String get couldNotSaveAssessment => translate('could_not_save_assessment');
  String get resendOtp => translate('resend_otp');
  String get termsAnd => translate('terms_and');
  String get privacyPolicyText => translate('privacy_policy_text');
  String get createAccountButton => translate('create_account_button');
  String get getMyAssessment => translate('get_my_assessment');
  String get analyzingResponses => translate('analyzing_responses');
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();
  
  @override
  bool isSupported(Locale locale) {
    return ['en', 'te', 'hi'].contains(locale.languageCode);
  }
  
  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }
  
  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

