// """
// Service for translating database content based on user's selected language.
// This service handles translation of content that comes from the backend database.
// """
import 'package:flutter/material.dart';
import 'language_service.dart';
import '../l10n/app_localizations.dart';

class ContentTranslationService {
  static final ContentTranslationService _instance = ContentTranslationService._();
  static ContentTranslationService get instance => _instance;
  ContentTranslationService._();

  final LanguageService _languageService = LanguageService.instance;

  /// Translate affirmation text based on current language
  /// If translation is not available, returns original text
  String translateAffirmation(String englishText, BuildContext? context) {
    final locale = _languageService.locale;
    
    // If English, return as-is
    if (locale.languageCode == 'en') {
      return englishText;
    }

    // Try to get translation from context if available
    if (context != null) {
      final l10n = AppLocalizations.of(context);
      if (l10n != null) {
        // Check if there's a specific translation key for this affirmation
        // For now, we'll use a simple mapping approach
        final translation = _getAffirmationTranslation(englishText, locale.languageCode);
        if (translation != null) {
          return translation;
        }
      }
    }

    // Fallback: return original text
    return englishText;
  }

  /// Get translation for a specific affirmation text
  String? _getAffirmationTranslation(String englishText, String languageCode) {
    // Map of English affirmations to translations
    // This should be expanded with all 30 affirmations
    final translations = _affirmationTranslations[languageCode];
    if (translations == null) return null;
    
    return translations[englishText.toLowerCase().trim()];
  }

  /// Translation maps for affirmations
  /// Format: languageCode -> {english_text: translated_text}
  /// Note: Keys are normalized (lowercase, trimmed) for matching
  static const Map<String, Map<String, String>> _affirmationTranslations = {
    'te': {
      // Telugu translations for all 30 affirmations
      'i am worthy of love, care, and respect exactly as i am.': 
        'నేను నన్ను నేను ఎలా ఉన్నానో అలాగే ప్రేమ, సంరక్షణ మరియు గౌరవానికి అర్హుడిని.',
      'i have the strength to face whatever comes my way today.': 
        'ఈరోజు నా దారిలో వచ్చేది ఏదైనా ఎదుర్కోవడానికి నాకు శక్తి ఉంది.',
      'i am allowed to take breaks and rest when i need to.': 
        'నాకు అవసరమైనప్పుడు విరామాలు తీసుకోవడానికి మరియు విశ్రాంతి తీసుకోవడానికి నాకు అనుమతి ఉంది.',
      'my feelings are valid, and i honor them with compassion.': 
        'నా భావనలు చెల్లుబాటు అయ్యేవి, మరియు నేను వాటిని కరుణతో గౌరవిస్తున్నాను.',
      'i am growing and learning every single day.': 
        'నేను ప్రతి రోజు వృద్ధి చెందుతున్నాను మరియు నేర్చుకుంటున్నాను.',
      'i breathe in peace and exhale tension with each breath.': 
        'నేను ప్రతి శ్వాసతో శాంతిని పీల్చుకుంటున్నాను మరియు ఉద్రేకాన్ని వదిలివేస్తున్నాను.',
      'i am capable of creating positive change in my life.': 
        'నా జీవితంలో సానుకూల మార్పును సృష్టించగల సామర్థ్యం నాకు ఉంది.',
      'i choose to focus on what i can control and let go of what i cannot.': 
        'నేను నా నియంత్రణలో ఉన్న వాటిపై దృష్టి పెట్టడానికి ఎంచుకుంటున్నాను మరియు నా నియంత్రణలో లేని వాటిని వదిలివేస్తున్నాను.',
      'i am enough, just as i am in this moment.': 
        'ఈ క్షణంలో నేను ఎలా ఉన్నానో అలాగే నేను సరిపోతున్నాను.',
      'i deserve happiness and i am taking steps toward it.': 
        'నేను ఆనందానికి అర్హుడిని మరియు దాని వైపు అడుగులు వేస్తున్నాను.',
      'i am resilient and can recover from challenges.': 
        'నేను స్థితిస్థాపకత కలిగి ఉన్నాను మరియు సవాళ్ల నుండి కోలుకోగలను.',
      'i trust myself to make decisions that are right for me.': 
        'నాకు సరైన నిర్ణయాలు తీసుకోవడానికి నేను నన్ను విశ్వసిస్తున్నాను.',
      'i am surrounded by support, even when i feel alone.': 
        'నేను ఒంటరిగా భావించినప్పటికీ, నేను మద్దతుతో చుట్టుముట్టబడి ఉన్నాను.',
      'i am patient with myself as i navigate my journey.': 
        'నేను నా ప్రయాణంలో నడుస్తున్నప్పుడు నాకు ఓర్పు ఉంది.',
      'i release the need to be perfect and embrace my authentic self.': 
        'నేను పరిపూర్ణత అవసరాన్ని విడిచిపెట్టి నా నిజమైన స్వీయతను ఆలింగనం చేసుకుంటున్నాను.',
      'i am grateful for the small moments of joy in my day.': 
        'నా రోజులోని చిన్న ఆనంద క్షణాలకు నేను కృతజ్ఞత చెందుతున్నాను.',
      'i honor my boundaries and protect my energy.': 
        'నేను నా సరిహద్దులను గౌరవిస్తున్నాను మరియు నా శక్తిని రక్షిస్తున్నాను.',
      'i am healing, and healing is not linear—that is okay.': 
        'నేను నయం కావడంలో ఉన్నాను, మరియు నయం సరళంగా లేదు—అది సరే.',
      'i choose kindness toward myself, especially on difficult days.': 
        'నేను నాకు దయను ఎంచుకుంటున్నాను, ముఖ్యంగా కష్టమైన రోజులలో.',
      'i am connected to my inner wisdom and intuition.': 
        'నేను నా అంతర్గత జ్ఞానం మరియు అంతర్దృష్టితో అనుసంధానించబడి ఉన్నాను.',
      'i allow myself to feel all emotions without judgment.': 
        'నేను తీర్పు లేకుండా అన్ని భావోద్వేగాలను అనుభవించడానికి నాకు అనుమతిస్తున్నాను.',
      'i am building a life that aligns with my values and dreams.': 
        'నేను నా విలువలు మరియు కలలతో సమలేఖనం చేసే జీవితాన్ని నిర్మిస్తున్నాను.',
      'i celebrate my progress, no matter how small it may seem.': 
        'అది ఎంత చిన్నదిగా అనిపించినప్పటికీ, నేను నా పురోగతిని జరుపుకుంటున్నాను.',
      'i am open to receiving help and support when i need it.': 
        'నాకు అవసరమైనప్పుడు సహాయం మరియు మద్దతును స్వీకరించడానికి నేను తెరచి ఉన్నాను.',
      'i am present in this moment and grounded in the here and now.': 
        'నేను ఈ క్షణంలో ఉన్నాను మరియు ఇక్కడ మరియు ఇప్పుడు నేలపై నిలబడి ఉన్నాను.',
      'i release comparison and focus on my unique path.': 
        'నేను పోలికను విడిచిపెట్టి నా ప్రత్యేక మార్గంపై దృష్టి పెడుతున్నాను.',
      'i am worthy of all the good things life has to offer.': 
        'జీవితం అందించే అన్ని మంచి విషయాలకు నేను అర్హుడిని.',
      'i trust the process of my journey, even when it is unclear.': 
        'అది అస్పష్టంగా ఉన్నప్పటికీ, నేను నా ప్రయాణ ప్రక్రియను విశ్వసిస్తున్నాను.',
      'i am creating space for peace and calm in my daily life.': 
        'నేను నా రోజువారీ జీవితంలో శాంతి మరియు ప్రశాంతతకు స్థలాన్ని సృష్టిస్తున్నాను.',
      'i am proud of myself for showing up, even when it is hard.': 
        'అది కష్టంగా ఉన్నప్పటికీ, నేను కనిపించడానికి నేను గర్వపడుతున్నాను.',
    },
    'hi': {
      // Hindi translations for all 30 affirmations
      'i am worthy of love, care, and respect exactly as i am.': 
        'मैं जैसा हूं वैसा ही प्रेम, देखभाल और सम्मान का हकदार हूं।',
      'i have the strength to face whatever comes my way today.': 
        'आज मेरे रास्ते में जो कुछ भी आएगा उसका सामना करने की मुझमें ताकत है।',
      'i am allowed to take breaks and rest when i need to.': 
        'मुझे जरूरत पड़ने पर ब्रेक लेने और आराम करने की अनुमति है।',
      'my feelings are valid, and i honor them with compassion.': 
        'मेरी भावनाएं वैध हैं, और मैं उन्हें करुणा के साथ सम्मान देता हूं।',
      'i am growing and learning every single day.': 
        'मैं हर दिन बढ़ रहा हूं और सीख रहा हूं।',
      'i breathe in peace and exhale tension with each breath.': 
        'मैं हर सांस के साथ शांति में सांस लेता हूं और तनाव छोड़ता हूं।',
      'i am capable of creating positive change in my life.': 
        'मैं अपने जीवन में सकारात्मक बदलाव लाने में सक्षम हूं।',
      'i choose to focus on what i can control and let go of what i cannot.': 
        'मैं उस पर ध्यान केंद्रित करना चुनता हूं जिसे मैं नियंत्रित कर सकता हूं और जिसे मैं नियंत्रित नहीं कर सकता उसे छोड़ देता हूं।',
      'i am enough, just as i am in this moment.': 
        'मैं इस क्षण में जैसा हूं वैसा ही पर्याप्त हूं।',
      'i deserve happiness and i am taking steps toward it.': 
        'मैं खुशी का हकदार हूं और मैं उसकी ओर कदम बढ़ा रहा हूं।',
      'i am resilient and can recover from challenges.': 
        'मैं लचीला हूं और चुनौतियों से उबर सकता हूं।',
      'i trust myself to make decisions that are right for me.': 
        'मैं खुद पर भरोसा करता हूं कि मैं अपने लिए सही निर्णय ले सकूं।',
      'i am surrounded by support, even when i feel alone.': 
        'मैं समर्थन से घिरा हुआ हूं, भले ही मैं अकेला महसूस करूं।',
      'i am patient with myself as i navigate my journey.': 
        'मैं अपनी यात्रा में आगे बढ़ते हुए खुद के साथ धैर्यवान हूं।',
      'i release the need to be perfect and embrace my authentic self.': 
        'मैं सही होने की आवश्यकता को छोड़ देता हूं और अपने वास्तविक स्व को गले लगाता हूं।',
      'i am grateful for the small moments of joy in my day.': 
        'मैं अपने दिन के छोटे-छोटे खुशी के क्षणों के लिए आभारी हूं।',
      'i honor my boundaries and protect my energy.': 
        'मैं अपनी सीमाओं का सम्मान करता हूं और अपनी ऊर्जा की रक्षा करता हूं।',
      'i am healing, and healing is not linear—that is okay.': 
        'मैं ठीक हो रहा हूं, और ठीक होना रैखिक नहीं है—यह ठीक है।',
      'i choose kindness toward myself, especially on difficult days.': 
        'मैं खुद के प्रति दया चुनता हूं, खासकर मुश्किल दिनों में।',
      'i am connected to my inner wisdom and intuition.': 
        'मैं अपनी आंतरिक बुद्धि और अंतर्ज्ञान से जुड़ा हूं।',
      'i allow myself to feel all emotions without judgment.': 
        'मैं खुद को बिना निर्णय के सभी भावनाओं को महसूस करने की अनुमति देता हूं।',
      'i am building a life that aligns with my values and dreams.': 
        'मैं एक ऐसा जीवन बना रहा हूं जो मेरे मूल्यों और सपनों के अनुरूप है।',
      'i celebrate my progress, no matter how small it may seem.': 
        'मैं अपनी प्रगति का जश्न मनाता हूं, चाहे वह कितनी भी छोटी लगे।',
      'i am open to receiving help and support when i need it.': 
        'मुझे जरूरत पड़ने पर मदद और समर्थन प्राप्त करने के लिए मैं खुला हूं।',
      'i am present in this moment and grounded in the here and now.': 
        'मैं इस क्षण में मौजूद हूं और यहां और अभी में जमीन पर हूं।',
      'i release comparison and focus on my unique path.': 
        'मैं तुलना को छोड़ देता हूं और अपने अनूठे रास्ते पर ध्यान केंद्रित करता हूं।',
      'i am worthy of all the good things life has to offer.': 
        'मैं जीवन के सभी अच्छी चीजों का हकदार हूं।',
      'i trust the process of my journey, even when it is unclear.': 
        'मैं अपनी यात्रा की प्रक्रिया पर भरोसा करता हूं, भले ही वह अस्पष्ट हो।',
      'i am creating space for peace and calm in my daily life.': 
        'मैं अपने दैनिक जीवन में शांति और शांति के लिए जगह बना रहा हूं।',
      'i am proud of myself for showing up, even when it is hard.': 
        'मैं खुद पर गर्व करता हूं कि मैं दिखाई दिया, भले ही यह मुश्किल हो।',
    },
  };

  /// Translate generic text content
  String translateText(String text, BuildContext? context) {
    final locale = _languageService.locale;
    
    if (locale.languageCode == 'en') {
      return text;
    }

    // For now, return original text
    // This can be expanded with a translation database or API
    return text;
  }

  /// Get current language code
  String get currentLanguageCode => _languageService.locale.languageCode;
}

