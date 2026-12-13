
import 'package:flutter/widgets.dart';

/// Presentation-only translations.
/// Category IDs and subject relationships remain unchanged.
const Map<String, Map<String, String>> _categoryNames = {
  'en': {
    'principles': 'Principles of Religion',
    'branches': 'Branches of Religion',
    'quran': 'Quranic Studies and Exegesis',
    'hadith': 'Hadith and Narrations',
    'politics': 'Politics and Economics',
    'culture': 'Culture and Society',
    'education': 'Seminary and University',
    'literature': 'Poetry and Literature',
    'other': 'Other Specialized Subjects',
  },
  'fa': {
    'principles': 'اصول دین',
    'branches': 'فروع دین',
    'quran': 'علوم قرآنی و تفاسیر',
    'hadith': 'حدیث و روایات',
    'politics': 'سیاست و اقتصاد',
    'culture': 'فرهنگ و اجتماع',
    'education': 'حوزه و دانشگاه',
    'literature': 'شعر و ادبیات',
    'other': 'سایر موضوعات تخصصی',
  },
  'ar': {
    'principles': 'أصول الدين',
    'branches': 'فروع الدين',
    'quran': 'العلوم القرآنية والتفسير',
    'hadith': 'الحديث والروايات',
    'politics': 'السياسة والاقتصاد',
    'culture': 'الثقافة والمجتمع',
    'education': 'الحوزة والجامعة',
    'literature': 'الشعر والأدب',
    'other': 'موضوعات تخصصية أخرى',
  },
  'ur': {
    'principles': 'اصولِ دین',
    'branches': 'فروعِ دین',
    'quran': 'قرآنی علوم اور تفاسیر',
    'hadith': 'حدیث اور روایات',
    'politics': 'سیاست اور معیشت',
    'culture': 'ثقافت اور معاشرہ',
    'education': 'حوزہ اور یونیورسٹی',
    'literature': 'شاعری اور ادب',
    'other': 'دیگر خصوصی موضوعات',
  },
  'es': {
    'principles': 'Principios de la religión',
    'branches': 'Ramas de la religión',
    'quran': 'Estudios coránicos y exégesis',
    'hadith': 'Hadices y narraciones',
    'politics': 'Política y economía',
    'culture': 'Cultura y sociedad',
    'education': 'Seminario y universidad',
    'literature': 'Poesía y literatura',
    'other': 'Otros temas especializados',
  },
  'az': {
    'principles': 'Dinin əsasları',
    'branches': 'Dinin hökmləri',
    'quran': 'Quran elmləri və təfsirlər',
    'hadith': 'Hədis və rəvayətlər',
    'politics': 'Siyasət və iqtisadiyyat',
    'culture': 'Mədəniyyət və cəmiyyət',
    'education': 'Hövzə və universitet',
    'literature': 'Şeir və ədəbiyyat',
    'other': 'Digər ixtisaslaşmış mövzular',
  },
  'tr': {
    'principles': 'Dinin İnanç Esasları',
    'branches': 'Dinin Uygulama Esasları',
    'quran': 'Kur’an İlimleri ve Tefsirler',
    'hadith': 'Hadis ve Rivayetler',
    'politics': 'Siyaset ve Ekonomi',
    'culture': 'Kültür ve Toplum',
    'education': 'Medrese ve Üniversite',
    'literature': 'Şiir ve Edebiyat',
    'other': 'Diğer Uzmanlık Konuları',
  },
};

const Map<String, Map<String, String>> _subjectUi = {
  'en': {
    'page_title': 'Subjects & Keywords',
    'all_categories': 'Show all categories',
    'load_error': 'Unable to load the subject index.',
    'no_subjects': 'No subjects could be extracted from the Persian book titles yet.',
    'intro': 'Browse books by their bibliographic subjects. Translated editions remain grouped under the same subject.',
    'subjects_count': 'subjects',
    'editions_count': 'editions',
    'search_books': 'Search related books',
    'related_editions': 'related editions',
    'no_books': 'No books were found for this subject or search term.',
    'unknown_language': 'Unknown language',
    'book_id': 'Book ID',
  },
  'fa': {
    'page_title': 'موضوعات و کلیدواژه‌ها',
    'all_categories': 'نمایش همه دسته‌بندی‌ها',
    'load_error': 'بارگذاری نمایه موضوعات انجام نشد.',
    'no_subjects': 'هنوز موضوعی از عنوان فارسی کتاب‌ها استخراج نشده است.',
    'intro': 'کتاب‌ها را بر اساس موضوعات کتاب‌شناختی مرور کنید. ترجمه‌های یک اثر زیر همان موضوع گروه‌بندی می‌شوند.',
    'subjects_count': 'موضوع',
    'editions_count': 'نسخه',
    'search_books': 'جستجوی کتاب‌های مرتبط',
    'related_editions': 'نسخه مرتبط',
    'no_books': 'کتابی با این موضوع یا عبارت جستجو پیدا نشد.',
    'unknown_language': 'زبان نامشخص',
    'book_id': 'شناسه کتاب',
  },
  'ar': {
    'page_title': 'الموضوعات والكلمات المفتاحية',
    'all_categories': 'عرض جميع التصنيفات',
    'load_error': 'تعذر تحميل فهرس الموضوعات.',
    'no_subjects': 'لم يتم استخراج موضوعات من العناوين الفارسية بعد.',
    'intro': 'تصفح الكتب حسب موضوعاتها الببليوغرافية. تبقى الطبعات المترجمة للعمل نفسه ضمن الموضوع ذاته.',
    'subjects_count': 'موضوعات',
    'editions_count': 'طبعات',
    'search_books': 'البحث عن الكتب ذات الصلة',
    'related_editions': 'طبعات ذات صلة',
    'no_books': 'لم يتم العثور على كتب لهذا الموضوع أو لعبارة البحث.',
    'unknown_language': 'لغة غير معروفة',
    'book_id': 'معرّف الكتاب',
  },
  'ur': {
    'page_title': 'موضوعات اور کلیدی الفاظ',
    'all_categories': 'تمام زمرے دکھائیں',
    'load_error': 'موضوعات کی فہرست لوڈ نہیں ہو سکی۔',
    'no_subjects': 'ابھی فارسی کتابی عنوانات سے کوئی موضوع اخذ نہیں کیا جا سکا۔',
    'intro': 'کتابوں کو ان کے کتابیاتی موضوعات کے مطابق دیکھیں۔ ایک ہی تصنیف کے تراجم اسی موضوع کے تحت رہیں گے۔',
    'subjects_count': 'موضوعات',
    'editions_count': 'ایڈیشن',
    'search_books': 'متعلقہ کتابیں تلاش کریں',
    'related_editions': 'متعلقہ ایڈیشن',
    'no_books': 'اس موضوع یا تلاش کے لیے کوئی کتاب نہیں ملی۔',
    'unknown_language': 'نامعلوم زبان',
    'book_id': 'کتاب کی شناخت',
  },
  'es': {
    'page_title': 'Temas y palabras clave',
    'all_categories': 'Mostrar todas las categorías',
    'load_error': 'No se pudo cargar el índice de temas.',
    'no_subjects': 'Todavía no se han podido extraer temas de los títulos persas.',
    'intro': 'Explora los libros por sus temas bibliográficos. Las ediciones traducidas de una misma obra permanecen agrupadas.',
    'subjects_count': 'temas',
    'editions_count': 'ediciones',
    'search_books': 'Buscar libros relacionados',
    'related_editions': 'ediciones relacionadas',
    'no_books': 'No se encontraron libros para este tema o búsqueda.',
    'unknown_language': 'Idioma desconocido',
    'book_id': 'ID del libro',
  },
  'az': {
    'page_title': 'Mövzular və açar sözlər',
    'all_categories': 'Bütün kateqoriyaları göstər',
    'load_error': 'Mövzu indeksi yüklənə bilmədi.',
    'no_subjects': 'Hələlik farsca kitab başlıqlarından mövzu çıxarılmayıb.',
    'intro': 'Kitabları biblioqrafik mövzularına görə nəzərdən keçirin. Eyni əsərin tərcümələri eyni mövzu altında qruplaşdırılır.',
    'subjects_count': 'mövzu',
    'editions_count': 'nəşr',
    'search_books': 'Əlaqəli kitabları axtar',
    'related_editions': 'əlaqəli nəşrlər',
    'no_books': 'Bu mövzu və ya axtarış üçün kitab tapılmadı.',
    'unknown_language': 'Naməlum dil',
    'book_id': 'Kitab ID-si',
  },
  'tr': {
    'page_title': 'Konular ve Anahtar Kelimeler',
    'all_categories': 'Tüm kategorileri göster',
    'load_error': 'Konu dizini yüklenemedi.',
    'no_subjects': 'Henüz Farsça kitap başlıklarından konu çıkarılamadı.',
    'intro': 'Kitaplara bibliyografik konularına göre göz atın. Aynı eserin çeviri baskıları aynı konu altında gruplanır.',
    'subjects_count': 'konu',
    'editions_count': 'baskı',
    'search_books': 'İlgili kitapları ara',
    'related_editions': 'ilgili baskı',
    'no_books': 'Bu konu veya arama için kitap bulunamadı.',
    'unknown_language': 'Bilinmeyen dil',
    'book_id': 'Kitap Kimliği',
  },
};

String _uiLanguage(BuildContext context) {
  final code = Localizations.localeOf(context).languageCode;
  return _subjectUi.containsKey(code) ? code : 'en';
}

String subjectUi(BuildContext context, String key) {
  final language = _uiLanguage(context);
  return _subjectUi[language]?[key] ??
      _subjectUi['en']![key] ??
      key;
}

String localizedSubjectCategory(
  BuildContext context,
  String categoryId,
  String fallback,
) {
  final language = _uiLanguage(context);
  return _categoryNames[language]?[categoryId] ??
      _categoryNames['en']?[categoryId] ??
      fallback;
}
