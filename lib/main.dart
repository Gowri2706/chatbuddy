// lib/main.dart
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';

void main() {
  runApp(const ChattyCollege());
}

class ChattyCollege extends StatelessWidget {
  const ChattyCollege({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "ChatBuddy - APCM College",
      theme: ThemeData(
        brightness: Brightness.light,
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int pageIndex = 0;

  final pages = [
    const ChatScreen(),
    const CollegeWebView(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: pages[pageIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: pageIndex,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.chat), label: "Chat"),
          NavigationDestination(icon: Icon(Icons.web), label: "Website"),
        ],
        onDestinationSelected: (value) {
          setState(() => pageIndex = value);
        },
      ),
    );
  }
}

// -----------------------
// CHAT SCREEN with Voice + TTS
// -----------------------
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  TextEditingController msgCtrl = TextEditingController();
  List<Map<String, String>> chat = [];
  String selectedLang = "en"; // default English

  // voice + tts
  late stt.SpeechToText _speech;
  bool _speechAvailable = false;
  bool _isListening = false;
  String _lastWords = '';
  late FlutterTts _tts;
  bool _ttsEnabled = true; // toggle speak responses

  // -----------------------
  // College info map
  // -----------------------
  final Map<String, Map<String, String>> _collegeAnswers = {
    "hi": {
      "en": "Hi! How can I help you?",
      "ta": "ஹாய்! நான் உங்களுக்கு எப்படி உதவலாம்?"
    },
    "oii": {
      "en": "Hey there! How can I help you today?",
      "ta": "வணக்கம்! இன்று உங்களுக்கு எப்படி உதவலாம்?"
    },
    "hlo": {
      "en": "Hello! What would you like to know about our college?",
      "ta": "வணக்கம்! எங்கள் கல்லூரியைப் பற்றி நீங்கள் என்ன அறிய விரும்புகிறீர்கள்?"
    },
    "greeting": {
      "en": "Hi 👋! I’m Chatbuddy, your A.P.C. Mahalaxmi College info assistant. How can I help you today?",
      "ta": "வணக்கம் 👋! நான் Chatbuddy, உங்கள் A.P.C. மகாலட்சுமி மகளிர் கல்லூரி தகவல் உதவியாளர். இன்று உங்களுக்கு எப்படி உதவலாம்?"
    },
    "name": {
      "en": "A.P.C. Mahalaxmi College for Women",
      "ta": "ஏ.பி.சி. மகாலட்சுமி மகளிர் கல்லூரி"
    },
    "founder": {
      "en": "The founder is Kulapathi A. P. C. Veerabahu.",
      "ta": "நிறுவனர் குலபதி ஏ.பி.சி. வீரபாகு ஆவார்."
    },
    "principal": {
      "en": "The principal is Dr. N. Meenakumari.",
      "ta": "கல்லூரியின் முதல்வர் டாக்டர் என். மீனாகுமாரி ஆவார்."
    },
    "courses": {
      "en": "The college offers a wide range of programmes in Arts, Science, and Commerce at UG, PG, and Research levels including B.A., B.Sc., B.Com., M.A., M.Sc., M.Com., M.Phil., and Ph.D.",
      "ta": "இக்கல்லூரி கலை, அறிவியல் மற்றும் வர்த்தகப் பிரிவுகளில் இளநிலை, முதுநிலை மற்றும் ஆராய்ச்சி நிலைகளில் B.A., B.Sc., B.Com., M.A., M.Sc., M.Com., M.Phil., மற்றும் Ph.D. போன்ற பல்வேறு பாடப்பிரிவுகளை வழங்குகிறது."
    },
    "courses science": {
      "en": "Science departments include Physics, Chemistry, Mathematics, Zoology, and Computer Science.",
      "ta": "அறிவியல் துறைகள்: இயற்பியல், இரசாயனவியல், கணிதம், உயிரியல் மற்றும் கணினி அறிவியல் ஆகியவை அடங்கும்."
    },
    "courses arts commerce": {
      "en": "Arts and Commerce departments include Tamil, English, History, and Commerce.",
      "ta": "கலை மற்றும் வர்த்தகப் பிரிவுகள்: தமிழ், ஆங்கிலம், வரலாறு மற்றும் வர்த்தகம்."
    },
    "phone": {
      "en": "College phone number: 0461-2345655.",
      "ta": "கல்லூரி தொலைபேசி எண்: 0461-2345655."
    },
    "students": {
      "en": "There are around 1,958 happy students enrolled as of 2025.",
      "ta": "2025 நிலவரப்படி, சுமார் 1,958 மாணவிகள் இக்கல்லூரியில் கல்வி பயில்கின்றனர்."
    },
    "programs offered": {
      "en": "The college currently offers 23 programmes in various disciplines.",
      "ta": "கல்லூரி தற்போது பல துறைகளில் மொத்தம் 23 பாடத்திட்டங்களை வழங்குகிறது."
    },
    "phd awards": {
      "en": "In the past 5 years, the college has produced over 50 Ph.D. awardees.",
      "ta": "கடந்த 5 ஆண்டுகளில், 50-க்கும் மேற்பட்ட மாணவர்கள் Ph.D. பட்டம் பெற்றுள்ளனர்."
    },
    "established": {
      "en": "The college was established in the year 1973.",
      "ta": "இக்கல்லூரி 1973 ஆம் ஆண்டு நிறுவப்பட்டது."
    },
    "affiliation": {
      "en": "It is affiliated with Manonmaniam Sundaranar University, Tirunelveli.",
      "ta": "இது திருநெல்வேலி மனோன்மணியம் சுந்தரனார் பல்கலைக்கழகத்துடன் இணைக்கப்பட்டுள்ளது."
    },
    "address": {
      "en": "Thalamuthu Nagar, Sankaraperi, Ettayapuram Road, Thoothukudi – 628002",
      "ta": "தளமுத்து நகர், சங்கரபேரி, எட்டயபுரம் சாலை, தூத்துக்குடி – 628002"
    },
    "apcm": {
      "en": "A.P.C. Mahalaxmi College for Women is a leading institution for women’s education in Thoothukudi, Tamil Nadu. It offers Arts, Science, and Commerce programs and is committed to empowering women through education.",
      "ta": "ஏ.பி.சி. மகாலட்சுமி மகளிர் கல்லூரி என்பது தூத்துக்குடி மாவட்டத்தில் பெண்களின் கல்விக்காக முன்னணி கல்வி நிறுவனமாகும். கலை, அறிவியல் மற்றும் வர்த்தகப் பிரிவுகளில் பாடத்திட்டங்களை வழங்குகிறது மற்றும் பெண்களை கல்வி மூலம் வலுவூட்டுவது இதன் நோக்கமாகும்."
    },
    "motto": {
      "en": "To provide access to quality education to underprivileged girls from rural areas and empower them with knowledge and skills.",
      "ta": "ஊரகப் பகுதிகளில் வசிக்கும் பின்தங்கிய மாணவிகளுக்கு தரமான கல்வியை வழங்கி, அவர்களை அறிவு மற்றும் திறமைகளால் வலுப்படுத்துவதே இதன் நோக்கம்."
    },
    "ugc recognition": {
      "en": "The college is recognized by the University Grants Commission (UGC) under sections 2(f) & 12(B).",
      "ta": "இக்கல்லூரி பல்கலைக்கழக மானியம் ஆணையத்தால் (UGC) 2(f) மற்றும் 12(B) பிரிவுகளின் கீழ் அங்கீகரிக்கப்பட்டுள்ளது."
    },
    "ranking": {
      "en": "The college was ranked among the top 100 colleges in India by NIRF in 2024 (Rank 78) and 2025 (Rank 88).",
      "ta": "இந்தியாவின் சிறந்த 100 கல்லூரிகளில் ஒன்றாக 2024 (78வது இடம்) மற்றும் 2025 (88வது இடம்) ஆம் ஆண்டுகளில் NIRF தரவரிசையில் இடம்பெற்றது."
    },
    "campus size": {
      "en": "The campus spreads over 11 acres and accommodates around 2,200 students.",
      "ta": "இக்கல்லூரி வளாகம் 11 ஏக்கர் பரப்பளவில் அமைந்துள்ளது மற்றும் சுமார் 2,200 மாணவிகளை தங்க வைக்கிறது."
    },
    "departments": {
      "en": "The college has 19 departments offering a variety of programmes in Arts, Science, and Commerce.",
      "ta": "கலை, அறிவியல் மற்றும் வர்த்தகப் பிரிவுகளில் பல்வேறு பாடங்களை வழங்கும் 19 துறைகள் கல்லூரியில் உள்ளன."
    },
    "departments list": {
      "en": "Departments include Tamil, English, History, Economics, Commerce, Mathematics, Physics, Chemistry, Zoology, Botany, Computer Science, and Information Technology.",
      "ta": "துறைகள்: தமிழ், ஆங்கிலம், வரலாறு, பொருளியல், வர்த்தகம், கணிதம், இயற்பியல், இரசாயனவியல், உயிரியல், தாவரவியல், கணினி அறிவியல், மற்றும் தகவல் தொழில்நுட்பம்."
    },
    "faculty": {
      "en": "The college has over 120 well-qualified faculty members dedicated to teaching and research.",
      "ta": "120க்கும் மேற்பட்ட தகுதியான ஆசிரியர்கள் கற்பித்தல் மற்றும் ஆராய்ச்சியில் ஈடுபட்டுள்ளனர்."
    },
    "library": {
      "en": "The central library houses more than 50,000 books, 75 journals, and provides digital access to online databases.",
      "ta": "மத்திய நூலகத்தில் 50,000க்கும் மேற்பட்ட புத்தகங்கள், 75 இதழ்கள் உள்ளன மற்றும் இணையவழி தரவுத்தள அணுகலும் வழங்கப்படுகிறது."
    },
    "lab facilities": {
      "en": "All science departments have fully equipped laboratories for practical learning and experimentation.",
      "ta": "அனைத்து அறிவியல் துறைகளிலும் பயிற்சி மற்றும் பரிசோதனைகளுக்கான முழுமையான ஆய்வக வசதிகள் உள்ளன."
    },
    "computer lab": {
      "en": "The Computer Science department has advanced computer labs with high-speed internet and modern software tools.",
      "ta": "கணினி அறிவியல் துறையில் அதிநவீன கணினிகள், அதிவேக இணையம் மற்றும் மென்பொருள் கருவிகளுடன் கூடிய ஆய்வகங்கள் உள்ளன."
    },
    "smart classrooms": {
      "en": "Smart classrooms with LCD projectors and audio systems are available for interactive teaching.",
      "ta": "இணையதளத்துடன் கூடிய LCD ப்ரொஜெக்டர் மற்றும் ஒலி அமைப்புகள் கொண்ட ஸ்மார்ட் வகுப்பறைகள் கற்பித்தலுக்காக உள்ளன."
    },
    "seminar hall": {
      "en": "The seminar hall hosts guest lectures, workshops, and conferences regularly.",
      "ta": "விருந்தினர் சொற்பொழிவுகள், பணிமனை வகுப்புகள் மற்றும் மாநாடுகள் நடக்கும் செமினார் மண்டபம் கல்லூரியில் உள்ளது."
    },
    "hostel": {
      "en": "The college has a well-maintained hostel for girls with hygienic food and 24/7 security.",
      "ta": "கல்லூரியில் மாணவிகளுக்கான சுத்தமான உணவு மற்றும் 24/7 பாதுகாப்புடன் கூடிய சிறந்த விடுதி வசதி உள்ளது."
    },
    "canteen": {
      "en": "The canteen provides healthy and affordable food options for students and staff.",
      "ta": "கேன்டீனில் மாணவிகளுக்கும் பணியாளர்களுக்கும் ஆரோக்கியமான மற்றும் மலிவான உணவு வகைகள் வழங்கப்படுகின்றன."
    },
    "sports": {
      "en": "The college encourages sports and has facilities for athletics, volleyball, badminton, and kabaddi.",
      "ta": "கல்லூரி விளையாட்டுகளை ஊக்குவிக்கிறது; தடகள, வாலிபால், பேட்மிண்டன் மற்றும் கபடி போன்ற விளையாட்டுகளுக்கான வசதிகள் உள்ளன."
    },
    "clubs": {
      "en": "Various clubs such as NCC, NSS, YRC, Rotaract, and Eco Club provide opportunities for student involvement.",
      "ta": "NCC, NSS, YRC, Rotaract, மற்றும் சுற்றுச்சூழல் கழகம் போன்ற பல கழகங்கள் மாணவர்களின் பங்களிப்பை ஊக்குவிக்கின்றன."
    },
    "nss": {
      "en": "The NSS unit conducts community service, blood donation camps, and awareness programmes.",
      "ta": "தேசிய சேவைத் திட்டம் சமூக சேவை, இரத்த தான முகாம் மற்றும் விழிப்புணர்வு நிகழ்ச்சிகளை நடத்துகிறது."
    },
    "events": {
      "en": "Annual events include College Day, Cultural Fest, Science Expo, and Sports Day.",
      "ta": "ஆண்டு நிகழ்வுகளில் கல்லூரி நாள், கலாச்சார விழா, அறிவியல் கண்காட்சி மற்றும் விளையாட்டு நாள் அடங்கும்."
    },
    "placement": {
      "en": "The placement cell assists students in securing jobs through campus recruitment drives.",
      "ta": "தொழில்வாய்ப்பு மையம் மாணவர்களுக்கு வளாக ஆட்சேர்ப்பு வாயிலாக வேலை வாய்ப்புகளை வழங்க உதவுகிறது."
    },
    "placement partners": {
      "en": "Recruiters include TCS, Wipro, Infosys, HCL, and local industries.",
      "ta": "பணியமர்த்தும் நிறுவனங்களில் TCS, Wipro, Infosys, HCL மற்றும் உள்ளூர் தொழில்துறைகள் அடங்கும்."
    },
    "internship": {
      "en": "Students are encouraged to undertake internships during their final year to gain real-world experience.",
      "ta": "மாணவிகள் தங்களின் இறுதி ஆண்டில் தொழில்நுட்ப அனுபவம் பெற பயிற்சி வேலைகளை மேற்கொள்ள ஊக்குவிக்கப்படுகின்றனர்."
    },
    "research": {
      "en": "The institution promotes research with dedicated research centres and funded projects.",
      "ta": "இந்நிறுவனம் ஆராய்ச்சியை ஊக்குவிக்க சிறப்பு மையங்களும் நிதி உதவியுடன் கூடிய திட்டங்களும் கொண்டுள்ளது."
    },
    "women empowerment": {
      "en": "Women Empowerment Cell conducts workshops on leadership, self-defense, and skill development.",
      "ta": "பெண்கள் வலுவூட்டல் மையம் தலைமைத்துவம், சுய பாதுகாப்பு மற்றும் திறன் மேம்பாட்டுக்கான பணிமனைகளை நடத்துகிறது."
    },
    "anti ragging": {
      "en": "An active Anti-Ragging Cell ensures a safe and supportive campus environment.",
      "ta": "சுறுசுறுப்பான எதிர்ப்பு-ராகிங் குழு பாதுகாப்பான மற்றும் ஆதரவான வளாக சூழலை உறுதிப்படுத்துகிறது."
    },
    "grievance cell": {
      "en": "The Grievance Redressal Cell helps students resolve issues related to academics or campus life.",
      "ta": "புகார் தீர்க்கும் குழு மாணவர்களின் கல்வி மற்றும் வளாகம் சார்ந்த பிரச்சனைகளை தீர்க்க உதவுகிறது."
    },
    "counselling": {
      "en": "The college offers counselling and mentoring services for student well-being.",
      "ta": "மாணவர்களின் நலனுக்காக ஆலோசனை மற்றும் வழிகாட்டல் சேவைகள் வழங்கப்படுகின்றன."
    },
    "scholarships": {
      "en": "Scholarships include the A.P.C. Mahalaxmi Ammal Memorial Scholarship and various government-funded schemes for meritorious and economically disadvantaged students.",
      "ta": "திறமையான மற்றும் பொருளாதார ரீதியாக பின்தங்கிய மாணவிகளுக்காக ஏ.பி.சி. மகாலட்சுமி அம்மாள் நினைவு உதவித்தொகை மற்றும் அரசின் பல்வேறு நிதி உதவித் திட்டங்கள் வழங்கப்படுகின்றன."
    },
    "achievements": {
      "en": "The college has consistently ranked among the top 100 colleges in India by NIRF and has received awards for excellence in women’s education.",
      "ta": "இந்தக் கல்லூரி NIRF தரவரிசையில் இந்தியாவின் முதல் 100 கல்லூரிகளில் தொடர்ந்து இடம்பிடித்துள்ளது மற்றும் பெண்கள் கல்வியில் சிறந்த பங்களிப்புக்காக விருதுகளை பெற்றுள்ளது."
    },
    "nirf ranking": {
      "en": "The college was ranked 78th in NIRF 2024 and 88th in NIRF 2025.",
      "ta": "NIRF 2024-ல் 78வது இடமும், 2025-ல் 88வது இடமும் இந்தக் கல்லூரி பெற்றுள்ளது."
    },
    "naac accreditation": {
      "en": "The college is accredited with an 'A+' grade by NAAC for its outstanding academic and infrastructural standards.",
      "ta": "கல்லூரி அதன் கல்வி மற்றும் கட்டமைப்பு தரத்திற்காக NAAC ஆல் 'A+' தரச்சான்று பெற்றுள்ளது."
    },
    "vision": {
      "en": "To empower rural women through quality higher education and holistic development.",
      "ta": "தரமான உயர்கல்வி மற்றும் முழுமையான வளர்ச்சியின் மூலம் கிராமப்புறப் பெண்களை வலுவூட்டுதல்."
    },
    "mission": {
      "en": "To provide accessible education, promote research, enhance employability, and inculcate social responsibility among women students.",
      "ta": "பெண்மாணவிகளுக்கான கல்வி அணுகலை மேம்படுத்தி, ஆராய்ச்சியை ஊக்குவித்து, வேலைவாய்ப்பு திறனை உயர்த்தி, சமூக பொறுப்புணர்வை வளர்த்தல்."
    },
    "motto": {
      "en": "To provide access to quality education to underprivileged girls from rural areas and empower them with knowledge and skills.",
      "ta": "கிராமப்புறங்களில் இருந்து வரும் பின்தங்கிய மாணவிகளுக்கு தரமான கல்வி வாய்ப்பை வழங்கி, அறிவு மற்றும் திறன்களால் அவர்களை வலுவூட்டுதல்."
    },
    "research achievements": {
      "en": "In the last five years, the college has produced over 50 Ph.D. awardees and completed several funded research projects.",
      "ta": "கடந்த ஐந்து ஆண்டுகளில், இந்தக் கல்லூரி 50க்கும் மேற்பட்ட முனைவர் பட்டம் பெற்றவர்களை உருவாக்கி, பல நிதியுதவி ஆராய்ச்சி திட்டங்களை நிறைவு செய்துள்ளது."
    },
    "phd awards": {
      "en": "More than 50 Ph.D. degrees have been awarded in the last five years.",
      "ta": "கடந்த ஐந்து ஆண்டுகளில் 50க்கும் மேற்பட்ட முனைவர் பட்டங்கள் வழங்கப்பட்டுள்ளன."
    },
    "programs offered": {
      "en": "The college currently offers 23 programmes in various disciplines at UG, PG, and Research levels.",
      "ta": "கல்லூரியில் தற்போது பல்வேறு துறைகளில் 23 பட்ட, மேல்பட்ட மற்றும் ஆராய்ச்சி படிப்புகள் வழங்கப்படுகின்றன."
    },
    "students": {
      "en": "There are around 1,958 students enrolled in the college as of 2025.",
      "ta": "2025 நிலவரப்படி கல்லூரியில் சுமார் 1,958 மாணவிகள் பயிலும்."
    },
    "campus size": {
      "en": "The college campus spans 11 acres with academic blocks, playgrounds, hostels, and gardens.",
      "ta": "கல்லூரி வளாகம் 11 ஏக்கர் பரப்பளவில் கல்வி கட்டடங்கள், விளையாட்டு மைதானம், விடுதிகள் மற்றும் தோட்டங்களைக் கொண்டுள்ளது."
    },
    "ugc recognition": {
      "en": "The college is recognized by the University Grants Commission (UGC) under sections 2(f) and 12(B).",
      "ta": "கல்லூரி பல்கலைக்கழக மானிய ஆணையத்தின் 2(f) மற்றும் 12(B) பிரிவுகளின் கீழ் அங்கீகரிக்கப்பட்டுள்ளது."
    },
    "affiliation": {
      "en": "It is affiliated with Manonmaniam Sundaranar University, Tirunelveli.",
      "ta": "இது திருநெல்வேலியின் மணோன்மணியம் சுந்தரனார் பல்கலைக்கழகத்துடன் இணைக்கப்பட்டுள்ளது."
    },
    "email": {
      "en": "principal@apcmcollege.ac.in",
      "ta": "principal@apcmcollege.ac.in"
    },
    "phone": {
      "en": "0461-2345655",
      "ta": "0461-2345655"
    },
    "website": {
      "en": "https://apcmcollege.ac.in/",
      "ta": "https://apcmcollege.ac.in/"
    },
    "address": {
      "en": "Thalamuthu Nagar, Sankaraperi, Ettayapuram Road, Thoothukudi – 628002",
      "ta": "தளமுத்து நகர், சங்கரபேரி, எட்டயபுரம் சாலை, தூத்துக்குடி – 628002"
    },
    "history": {
      "en": "A.P.C. Mahalaxmi College for Women is a premier institution for women’s education in Thoothukudi, Tamil Nadu, established in 1973 with a mission to empower rural women through education.",
      "ta": "ஏ.பி.சி. மகாலட்சுமி மகளிர் கல்லூரி என்பது 1973-ஆம் ஆண்டு நிறுவப்பட்ட, தூத்துக்குடியில் பெண்கள் கல்விக்கான முன்னணி கல்வி நிறுவனம் ஆகும். கிராமப்புறப் பெண்களை கல்வியின் மூலம் வலுவூட்டுவதே இதன் நோக்கமாகும்."
    },
    "principal": {
      "en": "The principal is Dr. N. Meenakumari.",
      "ta": "கல்லூரியின் முதல்வர் டாக்டர் என். மீனாகுமாரி ஆவார்."
    },
    "founder": {
      "en": "The founder is Kulapathi A. P. C. Veerabahu.",
      "ta": "நிறுவனர் குலபதி ஏ.பி.சி. வீரபாகு ஆவார்."
    }
  };


  @override
  void initState() {
    super.initState();
    loadChat();
    loadLang();
    _initSpeech();
    _initTts();

    // ✅ Fixed greeting logic for nested map
    Future.delayed(Duration.zero, () {
      final greetingMap = _collegeAnswers["greeting"];
      final greeting = greetingMap?[selectedLang];
      if (greeting != null) {
        setState(() {
          chat.add({"sender": "bot", "msg": greeting});
        });
        _speak(greeting);
      }
    });
  }


  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  Future loadLang() async {
    final sp = await SharedPreferences.getInstance();
    setState(() {
      selectedLang = sp.getString("lang") ?? "en";
    });
  }

  Future saveLang(String lang) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString("lang", lang);
    setState(() => selectedLang = lang);
  }

  Future loadChat() async {
    final sp = await SharedPreferences.getInstance();
    final data = sp.getStringList("chat") ?? [];
    setState(() {
      chat = data.map((e) {
        final parts = e.split("||");
        return {"sender": parts[0], "msg": parts[1]};
      }).toList();
    });
  }

  Future saveChat() async {
    final sp = await SharedPreferences.getInstance();
    final data = chat.map((e) => "${e['sender']}||${e['msg']}").toList();
    await sp.setStringList("chat", data);
  }

  Future<void> _initSpeech() async {
    _speech = stt.SpeechToText();
    _speechAvailable = await _speech.initialize();
    setState(() {});
  }

  void _startListening() async {
    if (!_speechAvailable) await _initSpeech();
    if (_speechAvailable && !_isListening) {
      setState(() {
        _isListening = true;
        _lastWords = '';
      });
      _speech.listen(
        onResult: (result) {
          setState(() {
            _lastWords = result.recognizedWords;
            msgCtrl.text = _lastWords;
          });
          if (result.finalResult) {
            _stopListening();
            _onSendText(_lastWords);
          }
        },
        localeId: selectedLang == "ta" ? 'ta-IN' : 'en-US',
        partialResults: true,
      );
    }
  }

  void _stopListening() {
    if (_isListening) {
      _speech.stop();
      setState(() => _isListening = false);
    }
  }

  void _initTts() {
    _tts = FlutterTts();
    _tts.setSpeechRate(0.45);
    _tts.setVolume(1.0);
    _tts.setPitch(1.0);
  }

  Future<void> _speak(String text) async {
    if (!_ttsEnabled || text.isEmpty) return;
    final langCode = selectedLang == "ta" ? "ta-IN" : "en-US";
    await _tts.setLanguage(langCode);
    await _tts.speak(text);
  }

  String botReply(String q) {
    q = q.toLowerCase().trim();
    for (var key in _collegeAnswers.keys) {
      if (q.contains(key)) {
        return _collegeAnswers[key]?[selectedLang] ?? "";
      }
    }
    return selectedLang == "ta"
        ? "மன்னிக்கவும், இந்த bot APCM கல்லூரி தொடர்பான கேள்விகளுக்கே பதில் தரும்."
        : "Sorry, this bot answers only APCM college related questions.";
  }


  void _onSendText(String text) {
    if (text.trim().isEmpty) return;
    setState(() => chat.add({"sender": "user", "msg": text.trim()}));
    final reply = botReply(text);
    setState(() => chat.add({"sender": "bot", "msg": reply}));
    saveChat();
    _speak(reply);
    msgCtrl.clear();
  }

  void _showMenuOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.chat_bubble_outline),
            title: const Text("New Chat"),
            onTap: () {
              setState(() => chat.clear());
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.save_alt),
            title: const Text("Save History"),
            onTap: () {
              saveChat();
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: Icon(_ttsEnabled ? Icons.volume_up : Icons.volume_off),
            title: Text(_ttsEnabled ? "Mute Speaker" : "Enable Speaker"),
            onTap: () {
              setState(() => _ttsEnabled = !_ttsEnabled);
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.language),
            title: const Text("Change Language"),
            onTap: () {
              Navigator.pop(context);
              chooseLanguage();
            },
          ),
        ],
      ),
    );
  }

  void chooseLanguage() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: const Text("English"),
            onTap: () => saveLang("en").then((_) {
              Navigator.pop(context);
            }),
          ),
          ListTile(
            title: const Text("தமிழ்"),
            onTap: () => saveLang("ta").then((_) {
              Navigator.pop(context);
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildChatBubble(Map<String, String> m) {
    final isUser = m['sender'] == "user";
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isUser ? Colors.blue : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          m['msg'] ?? '',
          style: TextStyle(color: isUser ? Colors.white : Colors.black),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("ChatBuddy – APCM College"),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: _showMenuOptions,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              itemCount: chat.length,
              itemBuilder: (_, i) => _buildChatBubble(chat[i]),
            ),
          ),
          if (_isListening)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text(
                          _lastWords.isEmpty ? "Listening..." : _lastWords)),
                ],
              ),
            ),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                IconButton(
                  onPressed: _isListening ? _stopListening : _startListening,
                  icon: Icon(_isListening ? Icons.mic : Icons.mic_none),
                  color: _isListening ? Colors.red : Colors.black54,
                ),
                Expanded(
                  child: TextField(
                    controller: msgCtrl,
                    decoration: const InputDecoration(
                      hintText: "Type your question...",
                      contentPadding:
                      EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    onSubmitted: _onSendText,
                  ),
                ),
                IconButton(
                  onPressed: () => _onSendText(msgCtrl.text),
                  icon: const Icon(Icons.send),
                )
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CollegeWebView extends StatelessWidget {
  const CollegeWebView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = WebViewController()
      ..loadRequest(Uri.parse("https://apcmcollege.ac.in/"))
      ..setJavaScriptMode(JavaScriptMode.unrestricted);
    return Scaffold(body: WebViewWidget(controller: controller));
  }
}