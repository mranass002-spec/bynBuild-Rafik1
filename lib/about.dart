// عدّل هذا الملف فقط لتغيير بيانات المطور والروابط.

const String developedByLabel = 'تطوير بواسطة';
const String developerName = 'السيد انس';
const String appVersion = '1.3.0';

class AboutLink {
  const AboutLink(this.title, this.url, [this.icon = Icons.link]);
  final String title;
  final String url;
  final IconData icon;
}

// أضف روابطك هنا. أزل علامة // من المثال وعدّل العنوان والرابط.
const List<AboutLink> aboutLinks = [
  // AboutLink('تيليجرام', 'https://t.me/اسمك', Icons.send),
  // AboutLink('إنستجرام', 'https://instagram.com/اسمك', Icons.camera_alt_outlined),
  // AboutLink('الموقع', 'https://example.com', Icons.language),
];