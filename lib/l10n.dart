class S {
  final bool ur;
  const S(this.ur);
  String t(String en, String urdu) => ur ? urdu : en;
  String get appName => 'Media Downloader';
  String get home => t('Home', 'ہوم');
  String get downloads => t('Downloads', 'ڈاؤن لوڈز');
  String get library => t('Library', 'لائبریری');
  String get settings => t('Settings', 'سیٹنگز');
  String get pasteHint => t(
    'Paste a direct media file link (MP4, MP3, JPG…)',
    'براہِ راست میڈیا فائل کا لنک لگائیں (MP4، MP3، JPG…)',
  );
  String get paste => t('Paste', 'پیسٹ کریں');
  String get analyze => t('Analyze', 'جانچیں');
  String get download => t('Download', 'ڈاؤن لوڈ کریں');
  String get analyzing => t('Analyzing link…', 'لنک کی جانچ ہو رہی ہے…');
  String get authorize => t(
    'I confirm this file is mine or I have explicit permission to download it.',
    'میں تصدیق کرتا ہوں کہ یہ فائل میری ہے یا مجھے اسے ڈاؤن لوڈ کرنے کی واضح اجازت ہے۔',
  );
  String get recent => t('Recent downloads', 'حالیہ ڈاؤن لوڈز');
  String get history => t('History', 'تاریخ');
  String get queue => t('Download queue', 'ڈاؤن لوڈ قطار');
  String get emptyQueue => t(
    'No downloads yet. Paste a link on Home.',
    'ابھی کوئی ڈاؤن لوڈ نہیں۔ ہوم پر لنک لگائیں۔',
  );
  String get emptyLibrary =>
      t('No downloaded files yet.', 'ابھی کوئی ڈاؤن لوڈ شدہ فائل نہیں۔');
  String get emptyHistory => t('History is empty.', 'تاریخ خالی ہے۔');
  String get pause => t('Pause', 'روکیں');
  String get resume => t('Resume', 'جاری رکھیں');
  String get cancel => t('Cancel', 'منسوخ کریں');
  String get retry => t('Retry', 'دوبارہ کوشش');
  String get open => t('Open', 'کھولیں');
  String get delete => t('Delete', 'حذف کریں');
  String get theme => t('Theme', 'تھیم');
  String get light => t('Light', 'روشن');
  String get dark => t('Dark', 'تاریک');
  String get system => t('System', 'سسٹم');
  String get language => t('Language', 'زبان');
  String get english => 'English';
  String get urdu => 'اردو';
  String get downloadFolder => t('Download folder', 'ڈاؤن لوڈ فولڈر');
  String get change => t('Change', 'بدلیں');
  String get qualityPref => t('Quality preference', 'معیار کی ترجیح');
  String get qualityNote => t(
    'For direct files the original quality is downloaded as-is; this preference is saved for your reference and never fakes a conversion.',
    'براہِ راست فائلوں میں اصل معیار ہی ڈاؤن لوڈ ہوتا ہے؛ یہ ترجیح صرف محفوظ رہتی ہے، کوئی جعلی تبدیلی نہیں ہوتی۔',
  );
  String get best => t('Best available', 'بہترین دستیاب');
  String get storage =>
      t('Storage used by downloads', 'ڈاؤن لوڈز کی استعمال شدہ جگہ');
  String get clearHistory => t('Clear history', 'تاریخ صاف کریں');
  String get platformTitle => t('Platform link detected', 'پلیٹ فارم لنک ملا');
  String get platformBody => t(
    'This is a YouTube / social platform page, not a direct file. This app does not extract streams or bypass platform rules. Download your own videos via YouTube Studio, or use YouTube Premium offline downloads inside the official app.',
    'یہ یوٹیوب / سوشل پلیٹ فارم کا صفحہ ہے، براہِ راست فائل نہیں۔ یہ ایپ اسٹریم نہیں نکالتی اور پلیٹ فارم کے قوانین نہیں توڑتی۔ اپنی ویڈیوز یوٹیوب اسٹوڈیو سے ڈاؤن لوڈ کریں، یا سرکاری ایپ میں یوٹیوب پریمیم آف لائن استعمال کریں۔',
  );
  String get openBrowser => t('Open in browser', 'براؤزر میں کھولیں');
  String get invalidUrl => t(
    'Please enter a valid http/https link.',
    'براہ کرم درست http/https لنک درج کریں۔',
  );
  String get notDirect => t(
    'This link is a web page, not a direct media file. Paste a direct MP4/MP3/image file link you own or are authorized to download.',
    'یہ لنک ویب صفحہ ہے، براہِ راست میڈیا فائل نہیں۔ اپنی یا اجازت یافتہ MP4/MP3/تصویر فائل کا براہِ راست لنک لگائیں۔',
  );
  String get size => t('Size', 'سائز');
  String get type => t('Type', 'قسم');
  String get fileName => t('File name', 'فائل کا نام');
  String get unknown => t('Unknown', 'نامعلوم');
  String get addedQueue =>
      t('Added to download queue', 'ڈاؤن لوڈ قطار میں شامل ہو گیا');
  String get checkAuthorize => t(
    'Please tick the authorization confirmation first.',
    'پہلے اجازت کی تصدیق پر نشان لگائیں۔',
  );
  String get heroTitle => t(
    'Download your own media, safely',
    'اپنا میڈیا محفوظ طریقے سے ڈاؤن لوڈ کریں',
  );
  String get heroSub => t(
    'Direct files you own or are authorized for — with pause, resume and history. No DRM or platform bypass.',
    'اپنی یا اجازت یافتہ براہِ راست فائلیں — روکنے، جاری رکھنے اور تاریخ کے ساتھ۔ کوئی DRM یا پلیٹ فارم بائی پاس نہیں۔',
  );
  String get videos => t('Videos', 'ویڈیوز');
  String get images => t('Images', 'تصاویر');
  String get audio => t('Audio', 'آڈیو');
  String get other => t('Other', 'دیگر');
  String get all => t('All', 'تمام');
  String get refresh => t('Refresh', 'تازہ کریں');
  String get files => t('files', 'فائلیں');
  String get legalNote => t(
    'Only download content you own or have explicit permission for.',
    'صرف وہی مواد ڈاؤن لوڈ کریں جو آپ کا ہو یا جس کی واضح اجازت ہو۔',
  );
  String get androidFolderNote => t(
    'On Android, files are saved in the app folder (visible in your file manager under Android/data).',
    'اینڈرائیڈ پر فائلیں ایپ فولڈر میں محفوظ ہوتی ہیں (فائل مینیجر میں Android/data کے اندر نظر آتی ہیں)۔',
  );
}
