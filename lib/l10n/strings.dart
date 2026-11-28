import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Holds the current language ('en' or 'ta') and saves it on the phone.
class LangController extends ChangeNotifier {
  LangController._();
  static final LangController instance = LangController._();

  static const _key = 'lang';
  String _lang = 'en';
  String get lang => _lang;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _lang = prefs.getString(_key) ?? 'en';
  }

  Future<void> set(String lang) async {
    if (lang == _lang) return;
    _lang = lang;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, lang);
  }

  void toggle() => set(_lang == 'en' ? 'ta' : 'en');
}

/// Puts the language in the widget tree so every screen rebuilds on switch.
class LangScope extends InheritedNotifier<LangController> {
  const LangScope({super.key, required super.child})
      : super(notifier: LangController.instance);

  static String of(BuildContext context) {
    context.dependOnInheritedWidgetOfExactType<LangScope>();
    return LangController.instance.lang;
  }
}

extension Tr on BuildContext {
  /// Current language code: 'en' or 'ta'.
  String get lang => LangScope.of(this);

  /// Translated text for [key].
  String tr(String key) {
    final entry = _strings[key];
    if (entry == null) return key;
    return entry[lang] ?? entry['en'] ?? key;
  }
}

const Map<String, Map<String, String>> _strings = {
  // General
  'appName': {'en': 'MessCheck', 'ta': 'மெஸ்செக்'},
  'appTagline': {
    'en': 'Daily hostel mess inspection',
    'ta': 'தினசரி விடுதி உணவக ஆய்வு',
  },
  'next': {'en': 'Next', 'ta': 'அடுத்து'},
  'back': {'en': 'Back', 'ta': 'பின்செல்'},
  'save': {'en': 'Save', 'ta': 'சேமி'},
  'cancel': {'en': 'Cancel', 'ta': 'ரத்து'},
  'retry': {'en': 'Try again', 'ta': 'மீண்டும் முயல்க'},
  'logout': {'en': 'Log out', 'ta': 'வெளியேறு'},
  'logoutConfirm': {
    'en': 'Log out of MessCheck?',
    'ta': 'மெஸ்செக்கிலிருந்து வெளியேறவா?',
  },
  'pass': {'en': 'Pass', 'ta': 'சரி'},
  'fail': {'en': 'Fail', 'ta': 'குறை'},
  'today': {'en': 'Today', 'ta': 'இன்று'},
  'required': {'en': 'Required', 'ta': 'கட்டாயம்'},
  'optional': {'en': 'optional', 'ta': 'விருப்பம்'},
  'noInternet': {
    'en': 'No internet. Your answers are saved on this phone. Try again when you have signal.',
    'ta': 'இணைய இணைப்பு இல்லை. உங்கள் பதில்கள் இந்தக் கைப்பேசியில் சேமிக்கப்பட்டுள்ளன. இணைப்பு கிடைத்ததும் மீண்டும் முயலவும்.',
  },
  'somethingWrong': {
    'en': 'Something went wrong. Please try again.',
    'ta': 'ஏதோ தவறு நடந்தது. மீண்டும் முயலவும்.',
  },

  // Login
  'login': {'en': 'Log in', 'ta': 'உள்நுழை'},
  'register': {'en': 'Create account', 'ta': 'கணக்கை உருவாக்கு'},
  'email': {'en': 'Email', 'ta': 'மின்னஞ்சல்'},
  'password': {'en': 'Password', 'ta': 'கடவுச்சொல்'},
  'haveAccount': {
    'en': 'Already have an account? Log in',
    'ta': 'ஏற்கனவே கணக்கு உள்ளதா? உள்நுழைக',
  },
  'noAccount': {
    'en': 'New inspector? Create an account',
    'ta': 'புதிய ஆய்வாளரா? கணக்கை உருவாக்குக',
  },
  'forgotPassword': {'en': 'Forgot password?', 'ta': 'கடவுச்சொல் மறந்துவிட்டதா?'},
  'resetSent': {
    'en': 'Password reset link sent to your email.',
    'ta': 'கடவுச்சொல் மீட்டமைப்பு இணைப்பு உங்கள் மின்னஞ்சலுக்கு அனுப்பப்பட்டது.',
  },
  'enterEmailFirst': {
    'en': 'Type your email above first.',
    'ta': 'முதலில் மேலே உங்கள் மின்னஞ்சலை உள்ளிடவும்.',
  },
  'oneTimeLogin': {
    'en': 'You only need to log in once on this phone.',
    'ta': 'இந்தக் கைப்பேசியில் ஒருமுறை மட்டும் உள்நுழைந்தால் போதும்.',
  },
  'errInvalidEmail': {'en': 'Enter a valid email.', 'ta': 'சரியான மின்னஞ்சலை உள்ளிடவும்.'},
  'errShortPassword': {
    'en': 'Password must be at least 6 characters.',
    'ta': 'கடவுச்சொல் குறைந்தது 6 எழுத்துகள் இருக்க வேண்டும்.',
  },
  'errWrongLogin': {
    'en': 'Wrong email or password.',
    'ta': 'மின்னஞ்சல் அல்லது கடவுச்சொல் தவறு.',
  },
  'errEmailInUse': {
    'en': 'An account with this email already exists. Log in instead.',
    'ta': 'இந்த மின்னஞ்சலுடன் ஏற்கனவே கணக்கு உள்ளது. உள்நுழையவும்.',
  },

  // Profile setup
  'setupTitle': {'en': 'Tell us about you', 'ta': 'உங்களைப் பற்றி'},
  'setupSubtitle': {
    'en': 'Only once. The warden will see these details.',
    'ta': 'ஒருமுறை மட்டும். இந்த விவரங்களை காப்பாளர் பார்ப்பார்.',
  },
  'yourName': {'en': 'Your full name', 'ta': 'உங்கள் முழுப் பெயர்'},
  'phone': {'en': 'Phone number', 'ta': 'கைப்பேசி எண்'},
  'whichMess': {
    'en': 'Which mess do you inspect?',
    'ta': 'நீங்கள் எந்த உணவகத்தை ஆய்வு செய்கிறீர்கள்?',
  },
  'designation': {
    'en': 'Designation (e.g. Mess Inspector, Asst. Warden)',
    'ta': 'பதவி (எ.கா. உணவக ஆய்வாளர், உதவி காப்பாளர்)',
  },
  'continue': {'en': 'Continue', 'ta': 'தொடர்க'},
  'yourRole': {'en': 'You are the', 'ta': 'உங்கள் பதவி'},
  'roleMess': {'en': 'Mess Inspector', 'ta': 'உணவக ஆய்வாளர்'},
  'roleAsst': {'en': 'Asst. Mess Inspector', 'ta': 'உதவி உணவக ஆய்வாளர்'},
  'pickRole': {'en': 'Pick your role', 'ta': 'உங்கள் பதவியைத் தேர்ந்தெடுக்கவும்'},
  'pickMess': {'en': 'Pick your mess', 'ta': 'உங்கள் உணவகத்தைத் தேர்ந்தெடுக்கவும்'},
  'errPhone': {'en': 'Enter a 10-digit phone number.', 'ta': '10 இலக்க கைப்பேசி எண்ணை உள்ளிடவும்.'},

  // Pending approval
  'pendingTitle': {'en': 'Waiting for approval', 'ta': 'ஒப்புதலுக்காகக் காத்திருக்கிறது'},
  'pendingBody': {
    'en': 'Your account has been sent to the warden. You can start inspections once he approves it. This screen updates on its own.',
    'ta': 'உங்கள் கணக்கு காப்பாளருக்கு அனுப்பப்பட்டது. அவர் ஒப்புதல் அளித்ததும் ஆய்வுகளைத் தொடங்கலாம். இந்தத் திரை தானாகவே புதுப்பிக்கப்படும்.',
  },
  'removedTitle': {'en': 'Access removed', 'ta': 'அணுகல் நீக்கப்பட்டது'},
  'removedBody': {
    'en': 'The warden has removed your access. Contact the warden if this is a mistake.',
    'ta': 'காப்பாளர் உங்கள் அணுகலை நீக்கியுள்ளார். இது தவறு என்றால் காப்பாளரைத் தொடர்பு கொள்ளவும்.',
  },

  // Inspector home
  'hello': {'en': 'Hello', 'ta': 'வணக்கம்'},
  'todayInspection': {'en': "Today's inspection", 'ta': 'இன்றைய ஆய்வு'},
  'notDoneYet': {'en': 'Not done yet', 'ta': 'இன்னும் செய்யவில்லை'},
  'startInspection': {'en': 'Start inspection', 'ta': 'ஆய்வைத் தொடங்கு'},
  'continueDraft': {'en': 'Continue where you left off', 'ta': 'விட்ட இடத்திலிருந்து தொடர்க'},
  'submittedBy': {'en': 'Submitted by', 'ta': 'சமர்ப்பித்தவர்'},
  'at': {'en': 'at', 'ta': 'நேரம்'},
  'viewReport': {'en': 'View report', 'ta': 'அறிக்கையைப் பார்'},
  'pastInspections': {'en': 'Past inspections', 'ta': 'முந்தைய ஆய்வுகள்'},
  'noInspectionsYet': {'en': 'No inspections yet.', 'ta': 'இதுவரை ஆய்வுகள் இல்லை.'},
  'morningOnly': {
    'en': 'One inspection per mess every morning.',
    'ta': 'ஒவ்வொரு காலையும் ஒரு உணவகத்திற்கு ஒரு ஆய்வு.',
  },

  // Form
  'stepDetails': {'en': 'Details', 'ta': 'விவரங்கள்'},
  'stepChecklist': {'en': 'Checklist', 'ta': 'ஆய்வுப் பட்டியல்'},
  'leftToAnswer': {'en': '{n} left', 'ta': 'இன்னும் {n}'},
  'stepDefects': {'en': 'Defects & actions', 'ta': 'குறைபாடுகள் & நடவடிக்கைகள்'},
  'stepReview': {'en': 'Review & submit', 'ta': 'சரிபார்த்து சமர்ப்பி'},
  'stepOf': {'en': 'Step {a} of {b}', 'ta': 'படி {a} / {b}'},
  'messName': {'en': 'Mess', 'ta': 'உணவகம்'},
  'date': {'en': 'Date', 'ta': 'தேதி'},
  'shift': {'en': 'Shift', 'ta': 'பணி நேரம்'},
  'morning': {'en': 'Morning', 'ta': 'காலை'},
  'type': {'en': 'Type', 'ta': 'வகை'},
  'college': {'en': 'College', 'ta': 'கல்லூரி'},
  'contractor': {'en': 'Contractor', 'ta': 'ஒப்பந்ததாரர்'},
  'contractorName': {'en': 'Contractor name', 'ta': 'ஒப்பந்ததாரரின் பெயர்'},
  'studentsFed': {'en': 'No. of students fed', 'ta': 'உணவருந்திய மாணவர் எண்ணிக்கை'},
  'auditTime': {'en': 'Audit time', 'ta': 'ஆய்வு நேரம்'},
  'asstSupervisor': {'en': 'Asst. supervisor', 'ta': 'உதவி மேற்பார்வையாளர்'},
  'messSupervisor': {'en': 'Mess supervisor', 'ta': 'உணவக மேற்பார்வையாளர்'},
  'supervisorSeen': {
    'en': 'Mess supervisor has seen this inspection',
    'ta': 'உணவக மேற்பார்வையாளர் இந்த ஆய்வைப் பார்த்துவிட்டார்',
  },
  'addNote': {'en': 'What was wrong? (optional)', 'ta': 'என்ன குறை? (விருப்பம்)'},
  'answerAll': {
    'en': 'Mark Pass or Fail for every point to continue.',
    'ta': 'தொடர, ஒவ்வொரு புள்ளிக்கும் சரி அல்லது குறை என்று குறிக்கவும்.',
  },
  'fillRequired': {
    'en': 'Please fill the required fields.',
    'ta': 'கட்டாயப் புலங்களை நிரப்பவும்.',
  },
  'defectsHint': {
    'en': 'Failed points are added here automatically. Fill the action taken, who is responsible and the target date.',
    'ta': 'குறையாகக் குறிக்கப்பட்டவை தானாக இங்கே சேர்க்கப்படும். எடுத்த நடவடிக்கை, பொறுப்பான நபர் மற்றும் இலக்குத் தேதியை நிரப்பவும்.',
  },
  'noDefects': {
    'en': 'All points passed 🎉 No defects to report. You can still add one below.',
    'ta': 'அனைத்தும் சரி 🎉 குறைபாடுகள் இல்லை. தேவைப்பட்டால் கீழே சேர்க்கலாம்.',
  },
  'defect': {'en': 'Defect / non-compliance', 'ta': 'கண்டறியப்பட்ட குறைபாடு / விதிமீறல்'},
  'actionTaken': {'en': 'Immediate corrective action taken', 'ta': 'உடனடியாக மேற்கொண்ட திருத்த நடவடிக்கை'},
  'responsible': {'en': 'Responsible person', 'ta': 'பொறுப்பான நபர்'},
  'targetDate': {'en': 'Target date', 'ta': 'இலக்குத் தேதி'},
  'pickDate': {'en': 'Pick date', 'ta': 'தேதியைத் தேர்ந்தெடு'},
  'addDefect': {'en': 'Add another defect', 'ta': 'மேலும் ஒரு குறைபாட்டைச் சேர்'},
  'remove': {'en': 'Remove', 'ta': 'நீக்கு'},
  'score': {'en': 'Checklist status', 'ta': 'ஆய்வு முடிவு'},
  'passOutOf': {'en': '{n} / 14 Pass', 'ta': '{n} / 14 சரி'},
  'overallRating': {'en': 'Overall rating', 'ta': 'ஒட்டுமொத்த மதிப்பீடு'},
  'satisfactory': {'en': 'Satisfactory', 'ta': 'திருப்திகரம்'},
  'actionRequired': {'en': 'Action required', 'ta': 'நடவடிக்கை தேவை'},
  'iConfirm': {
    'en': 'I confirm this inspection is true and correct. (This is your signature.)',
    'ta': 'இந்த ஆய்வு உண்மையானது மற்றும் சரியானது என்று உறுதிப்படுத்துகிறேன். (இதுவே உங்கள் கையொப்பம்.)',
  },
  'submit': {'en': 'Submit inspection', 'ta': 'ஆய்வைச் சமர்ப்பி'},
  'submitWarning': {
    'en': 'You cannot edit after submitting.',
    'ta': 'சமர்ப்பித்த பிறகு திருத்த முடியாது.',
  },
  'submitConfirmTitle': {'en': 'Submit now?', 'ta': 'இப்போது சமர்ப்பிக்கவா?'},
  'submitted': {'en': 'Inspection submitted ✅', 'ta': 'ஆய்வு சமர்ப்பிக்கப்பட்டது ✅'},
  'alreadySubmitted': {
    'en': "Today's inspection for this mess was already submitted by someone else.",
    'ta': 'இந்த உணவகத்தின் இன்றைய ஆய்வு ஏற்கனவே வேறொருவரால் சமர்ப்பிக்கப்பட்டது.',
  },
  'leaveForm': {
    'en': 'Leave the form? Your answers stay saved on this phone.',
    'ta': 'படிவத்தை விட்டு வெளியேறவா? உங்கள் பதில்கள் இந்தக் கைப்பேசியில் சேமிக்கப்பட்டிருக்கும்.',
  },
  'leave': {'en': 'Leave', 'ta': 'வெளியேறு'},
  'stay': {'en': 'Stay', 'ta': 'இரு'},
  'failedPoints': {'en': 'Failed points', 'ta': 'குறையான புள்ளிகள்'},
  'inspector': {'en': 'Inspector', 'ta': 'ஆய்வாளர்'},
  'note': {'en': 'Note', 'ta': 'குறிப்பு'},
  'exportPdf': {'en': 'Share PDF', 'ta': 'PDF பகிர்'},
  'report': {'en': 'Inspection report', 'ta': 'ஆய்வு அறிக்கை'},
  'yes': {'en': 'Yes', 'ta': 'ஆம்'},
  'no': {'en': 'No', 'ta': 'இல்லை'},

  // Warden
  'wardenDashboard': {'en': 'Warden dashboard', 'ta': 'காப்பாளர் பலகை'},
  'overview': {'en': 'Messes', 'ta': 'உணவகங்கள்'},
  'inspectors': {'en': 'Inspectors', 'ta': 'ஆய்வாளர்கள்'},
  'submittedCount': {'en': '{a} of {b} messes submitted', 'ta': '{b} உணவகங்களில் {a} சமர்ப்பித்துள்ளன'},
  'pending': {'en': 'Pending', 'ta': 'நிலுவையில்'},
  'pendingApproval': {'en': 'Waiting for your approval', 'ta': 'உங்கள் ஒப்புதலுக்காகக் காத்திருப்பவை'},
  'approved': {'en': 'Approved inspectors', 'ta': 'ஒப்புதல் பெற்ற ஆய்வாளர்கள்'},
  'approve': {'en': 'Approve', 'ta': 'ஒப்புதல் அளி'},
  'reject': {'en': 'Remove', 'ta': 'நீக்கு'},
  'removeAccessConfirm': {
    'en': 'Remove this inspector\'s access? They will not be able to submit inspections.',
    'ta': 'இந்த ஆய்வாளரின் அணுகலை நீக்கவா? அவர்களால் ஆய்வுகளைச் சமர்ப்பிக்க முடியாது.',
  },
  'changeMess': {'en': 'Change mess', 'ta': 'உணவகத்தை மாற்று'},
  'noPendingInspectors': {'en': 'No one waiting. 👍', 'ta': 'யாரும் காத்திருக்கவில்லை. 👍'},
  'noInspectors': {'en': 'No approved inspectors yet.', 'ta': 'இதுவரை ஒப்புதல் பெற்ற ஆய்வாளர்கள் இல்லை.'},
  'last30': {'en': 'Last 30 inspections', 'ta': 'கடைசி 30 ஆய்வுகள்'},
  'avgScore': {'en': 'Average score', 'ta': 'சராசரி மதிப்பெண்'},
  'passRate': {'en': 'Satisfactory days', 'ta': 'திருப்திகரமான நாட்கள்'},
  'mostFailed': {'en': 'Most failed points', 'ta': 'அதிகம் குறையான புள்ளிகள்'},
  'timesFailed': {'en': '{n}× failed', 'ta': '{n} முறை குறை'},
  'history': {'en': 'History', 'ta': 'வரலாறு'},
  'nothingFailed': {'en': 'Nothing failed. Great going! 🎉', 'ta': 'எதுவும் குறையில்லை. அருமை! 🎉'},
};

/// Fills {placeholders} in a translated string.
String fill(String s, Map<String, Object> values) {
  var out = s;
  values.forEach((k, v) => out = out.replaceAll('{$k}', '$v'));
  return out;
}
