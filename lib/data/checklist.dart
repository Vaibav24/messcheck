/// The 14 inspection points from the warden's paper form, in English + Tamil.
class ChecklistItem {
  final int no; // 1..14, same numbering as the paper form
  final String titleEn;
  final String titleTa;
  final String detailEn;
  final String detailTa;

  const ChecklistItem({
    required this.no,
    required this.titleEn,
    required this.titleTa,
    required this.detailEn,
    required this.detailTa,
  });

  String title(String lang) => lang == 'ta' ? titleTa : titleEn;
  String detail(String lang) => lang == 'ta' ? detailTa : detailEn;
}

class ChecklistSection {
  final int no; // 1..6
  final String titleEn;
  final String titleTa;
  final String icon;
  final List<ChecklistItem> items;

  const ChecklistSection({
    required this.no,
    required this.titleEn,
    required this.titleTa,
    required this.icon,
    required this.items,
  });

  String title(String lang) => lang == 'ta' ? titleTa : titleEn;
}

const List<ChecklistSection> checklist = [
  ChecklistSection(
    no: 1,
    icon: '🧑‍🍳',
    titleEn: 'Worker Hygiene & Discipline',
    titleTa: 'பணியாளர் சுகாதாரம் மற்றும் ஒழுக்கம்',
    items: [
      ChecklistItem(
        no: 1,
        titleEn: 'Personal Hygiene',
        titleTa: 'தனிப்பட்ட சுகாதாரம்',
        detailEn:
            'Clean uniform/apron, hairnet/cap, short clean nails, hands washed, gloves worn, no jewelry.',
        detailTa:
            'சுத்தமான சீருடை / மேலங்கி, தலைமுடி வலை / தொப்பி, வெட்டப்பட்ட சுத்தமான நகங்கள், கழுவிய கைகள், கையுறைகள்; நகைகள் அணியாமை.',
      ),
      ChecklistItem(
        no: 2,
        titleEn: 'Health & Safety',
        titleTa: 'உடல்நலம் மற்றும் பாதுகாப்பு',
        detailEn:
            'Waterproof band-aids on cuts, no sick workers handling food, personal hygiene during shift.',
        detailTa:
            'காயங்களில் நீர்ப்புகாத ஒட்டுக் கட்டு; நோயுற்ற பணியாளர்கள் உணவைக் கையாளாமை; பணி நேரத்தில் தனிப்பட்ட சுகாதாரம்.',
      ),
      ChecklistItem(
        no: 3,
        titleEn: 'Staff Discipline',
        titleTa: 'பணியாளர் ஒழுக்கம்',
        detailEn:
            'No smoking/tobacco/pan, punctuality, attendance log updated, no mobile phone use during service.',
        detailTa:
            'புகைத்தல் / புகையிலை / பான் தவிர்த்தல்; நேரம் தவறாமை; வருகைப் பதிவேடு புதுப்பித்தல்; உணவு பரிமாறும்போது கைப்பேசி பயன்படுத்தாமை.',
      ),
    ],
  ),
  ChecklistSection(
    no: 2,
    icon: '🍳',
    titleEn: 'Kitchen Preparation & Sanitation',
    titleTa: 'சமையலறை தயாரிப்பு மற்றும் தூய்மை',
    items: [
      ChecklistItem(
        no: 4,
        titleEn: 'Kitchen Sanitation',
        titleTa: 'சமையலறைத் தூய்மை',
        detailEn:
            'Floors clean & dry, clean walls/windows, counters disinfected, clean utensils, pest free.',
        detailTa:
            'சுத்தமான, உலர்ந்த தரை; சுத்தமான சுவர்கள் / ஜன்னல்கள்; கிருமி நீக்கப்பட்ட மேடைகள்; சுத்தமான பாத்திரங்கள்; பூச்சிகள் இல்லாமை.',
      ),
      ChecklistItem(
        no: 5,
        titleEn: 'Food Handling & Equipment',
        titleTa: 'உணவு கையாளுதல் மற்றும் உபகரணங்கள்',
        detailEn:
            'Raw & cooked food separated; washed veggies; clean oil used; safe gas/electrical equipment.',
        detailTa:
            'சமைக்காத மற்றும் சமைத்த உணவுகளைத் தனித்தனியாக வைத்தல்; கழுவிய காய்கறிகள்; சுத்தமான எண்ணெய்; பாதுகாப்பான எரிவாயு / மின் உபகரணங்கள்.',
      ),
      ChecklistItem(
        no: 6,
        titleEn: 'Waste Management',
        titleTa: 'கழிவு மேலாண்மை',
        detailEn:
            'Immediate waste disposal in covered biodegradable bags; no clutter in cooking areas.',
        detailTa:
            'கழிவுகளை மூடப்பட்ட, மக்கும் பைகளில் உடனடியாக அகற்றுதல்; சமையல் பகுதிகளில் தேவையற்ற பொருட்கள் இல்லாமை.',
      ),
    ],
  ),
  ChecklistSection(
    no: 3,
    icon: '🌾',
    titleEn: 'Raw Material & Storage',
    titleTa: 'மூலப்பொருட்கள் மற்றும் சேமிப்பு',
    items: [
      ChecklistItem(
        no: 7,
        titleEn: 'Ingredient Quality',
        titleTa: 'உணவுப் பொருட்களின் தரம்',
        detailEn:
            'Fresh vegetables/fruits, good quality rice, pulses & flour; no expired/damaged materials.',
        detailTa:
            'புதிய காய்கறிகள் / பழங்கள்; தரமான அரிசி, பருப்பு மற்றும் மாவு; காலாவதியான / சேதமடைந்த பொருட்கள் இல்லாமை.',
      ),
      ChecklistItem(
        no: 8,
        titleEn: 'Storage Practices',
        titleTa: 'சேமிப்பு முறைகள்',
        detailEn:
            'FIFO method followed; clean containers covered; elevated storage racks; clean fridge/freezer.',
        detailTa:
            'முதலில் வந்ததை முதலில் பயன்படுத்துதல் (FIFO); சுத்தமான, மூடிய கொள்கலன்கள்; தரையிலிருந்து உயர்த்தப்பட்ட சேமிப்பு அடுக்குகள்; சுத்தமான குளிர்சாதனப் பெட்டி / உறைவிப்பான்.',
      ),
    ],
  ),
  ChecklistSection(
    no: 4,
    icon: '🍛',
    titleEn: 'Food Quality & Menu Compliance',
    titleTa: 'உணவுத் தரம் மற்றும் உணவுப்பட்டியல் இணக்கம்',
    items: [
      ChecklistItem(
        no: 9,
        titleEn: 'Menu & Portioning',
        titleTa: 'உணவுப்பட்டியல் மற்றும் பரிமாறும் அளவு',
        detailEn:
            'Cooked per approved menu; sufficient quantity for students; uniform serving portions; approved menu changes.',
        detailTa:
            'அங்கீகரிக்கப்பட்ட உணவுப்பட்டியலின் படி சமைத்தல்; மாணவர்களுக்குப் போதுமான அளவு; சீரான பரிமாறும் அளவு; உணவுப்பட்டியல் மாற்றங்களுக்கு ஒப்புதல்.',
      ),
      ChecklistItem(
        no: 10,
        titleEn: 'Quality, Temp & Samples',
        titleTa: 'தரம், வெப்பநிலை மற்றும் மாதிரிகள்',
        detailEn:
            'Served hot at proper temp; good taste, smell & look; clean drinking water; daily food samples preserved.',
        detailTa:
            'உரிய வெப்பநிலையில் சூடாகப் பரிமாறுதல்; நல்ல சுவை, மணம் மற்றும் தோற்றம்; சுத்தமான குடிநீர்; தினசரி உணவு மாதிரிகளைப் பாதுகாத்தல்.',
      ),
    ],
  ),
  ChecklistSection(
    no: 5,
    icon: '🍽️',
    titleEn: 'Dining Hall & Serving Area',
    titleTa: 'உணவரங்கம் மற்றும் பரிமாறும் பகுதி',
    items: [
      ChecklistItem(
        no: 11,
        titleEn: 'Dining Cleanliness',
        titleTa: 'உணவரங்கத் தூய்மை',
        detailEn:
            'Tables cleaned before service; floors mopped; clean serving tables & covered containers; good lighting.',
        detailTa:
            'பரிமாறும் முன் மேசைகளைச் சுத்தம் செய்தல்; தரையைத் துடைத்தல்; சுத்தமான பரிமாறும் மேசைகள் மற்றும் மூடிய கொள்கலன்கள்; போதிய வெளிச்சம்.',
      ),
      ChecklistItem(
        no: 12,
        titleEn: 'Handwash & Bins',
        titleTa: 'கை கழுவும் வசதி மற்றும் குப்பைத்தொட்டிகள்',
        detailEn:
            'Functional handwash facilities with soap available; adequate dustbins available & regularly emptied.',
        detailTa:
            'சோப்புடன் செயல்படும் கை கழுவும் வசதி; போதுமான குப்பைத்தொட்டிகள்; அவற்றைத் தொடர்ந்து காலி செய்தல்.',
      ),
    ],
  ),
  ChecklistSection(
    no: 6,
    icon: '🧯',
    titleEn: 'Safety, Equipment & Registers',
    titleTa: 'பாதுகாப்பு, உபகரணங்கள் மற்றும் பதிவேடுகள்',
    items: [
      ChecklistItem(
        no: 13,
        titleEn: 'Safety & Emergency',
        titleTa: 'பாதுகாப்பு மற்றும் அவசரநிலை',
        detailEn:
            'No LPG gas leaks, cylinders safely stored, valid fire extinguishers, clear emergency exits, first aid kit.',
        detailTa:
            'எல்பிஜி எரிவாயுக் கசிவு இல்லாமை; பாதுகாப்பாக வைக்கப்பட்ட சிலிண்டர்கள்; செல்லுபடியாகும் தீயணைப்பான்கள்; தடையற்ற அவசர வெளியேறும் வழிகள்; முதலுதவிப் பெட்டி.',
      ),
      ChecklistItem(
        no: 14,
        titleEn: 'Registers & Feedback',
        titleTa: 'பதிவேடுகள் மற்றும் கருத்துகள்',
        detailEn:
            'Attendance, cleaning, pest control, sample, complaint, and inspection registers maintained & updated.',
        detailTa:
            'வருகை, தூய்மை, பூச்சிக் கட்டுப்பாடு, உணவு மாதிரி, புகார் மற்றும் ஆய்வுப் பதிவேடுகளைப் பராமரித்து புதுப்பித்தல்.',
      ),
    ],
  ),
];

/// All 14 items in order.
final List<ChecklistItem> allItems = [
  for (final s in checklist) ...s.items,
];

ChecklistItem itemByNo(int no) => allItems.firstWhere((i) => i.no == no);

const int totalItems = 14;
