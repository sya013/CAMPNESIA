
import 'package:flutter/material.dart';

// Aset gambar Camping Guide
class GuideAssets {
  static const String hero =
      'assets/images/guides/hero_camping.jpg';

  static const String beginner =
      'assets/images/guides/guide_pemula.jpg';

  static const String checklist =
      'assets/images/guides/guide_checklist.jpg';

  static const String tent =
      'assets/images/guides/guide_tenda.jpg';

  static const String safety =
      'assets/images/guides/guide_keamanan.jpg';

  static const String preparation =
      'assets/images/guides/guide_persiapan.jpg';
}

// Palet warna Camping Guide
class GuideColors {
  static const Color primary = Color(0xFF214D5E);
  static const Color forest = Color(0xFF28735C);
  static const Color teal = Color(0xFF1F5D6B);
  static const Color orange = Color(0xFFE9B66D);
  static const Color terracotta = Color(0xFFB65A47);
  static const Color olive = Color(0xFF657A38);

  static const Color background = Color(0xFFFAFCFB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF24324A);
  static const Color textSecondary = Color(0xFF69766F);
  static const Color border = Color(0xFFE4EAE6);
}

// Model bagian materi
class GuideSection {
  final String title;
  final String content;

  const GuideSection({
    required this.title,
    required this.content,
  });
}

// Model Camping Guide
class CampingGuide {
  final String id;
  final String title;
  final String description;
  final String label;
  final String image;
  final IconData icon;
  final Color color;
  final Color backgroundColor;
  final String introduction;
  final List<GuideSection> sections;
  final String tip;

  const CampingGuide({
    required this.id,
    required this.title,
    required this.description,
    required this.label,
    required this.image,
    required this.icon,
    required this.color,
    required this.backgroundColor,
    required this.introduction,
    required this.sections,
    required this.tip,
  });
}

const List<CampingGuide> campingGuides = [
  // 1. Panduan Camping Pemula
  CampingGuide(
    id: 'beginner',
    title: 'Panduan Camping Pemula',
    description:
        'Kenali dasar-dasar camping sebelum memulai petualangan.',
    label: 'PEMULA',
    image: GuideAssets.beginner,
    icon: Icons.terrain_outlined,
    color: Color(0xFF28735C),
    backgroundColor: Color(0xFFE4EFE8),
    introduction:
        'Camping merupakan kegiatan berkemah di alam terbuka '
        'yang dapat dilakukan bersama keluarga, teman, maupun '
        'komunitas. Bagi pemula, persiapan yang tepat sangat '
        'penting untuk mendapatkan pengalaman camping yang '
        'aman dan nyaman.',
    sections: [
      GuideSection(
        title: 'Pilih lokasi yang sesuai',
        content:
            'Pilih lokasi camping dengan akses yang mudah, '
            'fasilitas memadai, serta pengelolaan yang jelas. '
            'Hindari lokasi terpencil atau jalur pendakian '
            'yang sulit jika belum memiliki pengalaman.',
      ),
      GuideSection(
        title: 'Tentukan waktu camping',
        content:
            'Sesuaikan waktu keberangkatan dengan kondisi cuaca '
            'dan waktu luang. Untuk pengalaman pertama, '
            'camping selama satu malam di lokasi yang mudah '
            'diakses dapat menjadi pilihan.',
      ),
      GuideSection(
        title: 'Siapkan perlengkapan dasar',
        content:
            'Bawa tenda, sleeping bag, matras, lampu, '
            'pakaian ganti, makanan, air minum, serta '
            'perlengkapan pertolongan pertama.',
      ),
      GuideSection(
        title: 'Camping bersama teman',
        content:
            'Ajak teman yang memiliki pengalaman camping. '
            'Diskusikan pembagian tugas dan kebutuhan '
            'perlengkapan sebelum berangkat.',
      ),
      GuideSection(
        title: 'Jaga kebersihan lingkungan',
        content:
            'Bawa kembali seluruh sampah, jangan merusak '
            'tanaman, dan patuhi peraturan yang berlaku '
            'di area perkemahan.',
      ),
    ],
    tip:
        'Mulailah dari destinasi camping dengan tingkat '
        'kesulitan mudah dan fasilitas yang memadai.',
  ),

  // 2. Checklist Perlengkapan
  CampingGuide(
    id: 'checklist',
    title: 'Checklist Perlengkapan',
    description:
        'Pastikan tidak ada perlengkapan yang tertinggal.',
    label: 'CHECKLIST',
    image: GuideAssets.checklist,
    icon: Icons.checklist_rounded,
    color: Color(0xFF1F5D6B),
    backgroundColor: Color(0xFFDCEEEF),
    introduction:
        'Periksa seluruh perlengkapan sebelum berangkat '
        'agar kegiatan camping berjalan dengan lebih nyaman.',
    sections: [],
    tip:
        'Sesuaikan perlengkapan dengan lokasi, durasi, '
        'jumlah peserta, dan kondisi cuaca.',
  ),

  // 3. Cara Mendirikan Tenda
  CampingGuide(
    id: 'tent',
    title: 'Cara Mendirikan Tenda',
    description:
        'Pelajari langkah mendirikan tenda dengan benar.',
    label: 'TUTORIAL',
    image: GuideAssets.tent,
    icon: Icons.cabin_outlined,
    color: Color(0xFFA66B29),
    backgroundColor: Color(0xFFFFF0DA),
    introduction:
        'Tenda berfungsi sebagai tempat berlindung selama '
        'camping. Pemasangan yang tepat membantu menjaga '
        'kenyamanan dan melindungi pengguna dari kondisi cuaca.',
    sections: [
      GuideSection(
        title: 'Pilih permukaan tanah',
        content:
            'Cari tempat yang relatif datar, tidak tergenang, '
            'dan jauh dari pohon rapuh, tebing, serta jalur '
            'aliran air.',
      ),
      GuideSection(
        title: 'Siapkan komponen tenda',
        content:
            'Keluarkan badan tenda, rangka, pasak, tali '
            'pengencang, dan lapisan pelindung hujan. '
            'Pastikan seluruh komponen tersedia.',
      ),
      GuideSection(
        title: 'Pasang alas dan badan tenda',
        content:
            'Bentangkan alas tenda jika tersedia, kemudian '
            'letakkan badan tenda di atasnya. Pastikan alas '
            'tidak menonjol keluar dari bagian bawah tenda.',
      ),
      GuideSection(
        title: 'Rakit rangka tenda',
        content:
            'Sambungkan rangka sesuai petunjuk produk. '
            'Pasangkan rangka pada badan tenda hingga '
            'struktur tenda berdiri dengan stabil.',
      ),
      GuideSection(
        title: 'Pasang pasak dan pelindung hujan',
        content:
            'Kencangkan pasak dan tali sesuai petunjuk '
            'pemasangan. Pasang flysheet atau pelindung hujan '
            'tanpa menutup jalur ventilasi.',
      ),
      GuideSection(
        title: 'Periksa kembali kondisi tenda',
        content:
            'Pastikan rangka, pasak, tali, pintu, dan '
            'ventilasi berfungsi dengan baik sebelum '
            'tenda digunakan.',
      ),
      GuideSection(
        title: 'Bongkar dan simpan tenda',
        content:
            'Bersihkan tenda, lepaskan pasak dan rangka '
            'secara bertahap, lalu lipat sesuai petunjuk. '
            'Keringkan tenda sebelum disimpan untuk '
            'mencegah pertumbuhan jamur.',
      ),
    ],
    tip:
        'Cobalah mendirikan tenda di rumah sebelum '
        'berangkat camping. Ikuti petunjuk pemasangan '
        'sesuai jenis tenda yang digunakan.',
  ),

  // 4. Keamanan dan Cuaca
  CampingGuide(
    id: 'safety',
    title: 'Keamanan dan Cuaca',
    description:
        'Kenali risiko dan persiapkan langkah antisipasi.',
    label: 'KESELAMATAN',
    image: GuideAssets.safety,
    icon: Icons.health_and_safety_outlined,
    color: Color(0xFFB65A47),
    backgroundColor: Color(0xFFF8E1DE),
    introduction:
        'Keselamatan merupakan prioritas dalam kegiatan '
        'camping. Kondisi alam dan perubahan cuaca perlu '
        'diperhatikan sebelum maupun selama berkemah.',
    sections: [
      GuideSection(
        title: 'Periksa prakiraan cuaca',
        content:
            'Pantau prakiraan cuaca melalui sumber resmi '
            'seperti BMKG. Pertimbangkan untuk menunda '
            'perjalanan apabila terdapat peringatan cuaca '
            'ekstrem atau kondisi berbahaya.',
      ),
      GuideSection(
        title: 'Kenali kondisi lokasi',
        content:
            'Perhatikan kondisi tanah, pepohonan, sungai, '
            'tebing, serta jalur evakuasi. Hindari mendirikan '
            'tenda di lokasi yang berisiko banjir atau longsor.',
      ),
      GuideSection(
        title: 'Siapkan perlengkapan darurat',
        content:
            'Bawa kotak P3K, senter, peluit, power bank, '
            'obat pribadi, dan simpan nomor kontak pengelola '
            'serta layanan darurat setempat.',
      ),
      GuideSection(
        title: 'Waspadai hujan dan petir',
        content:
            'Apabila terjadi petir, segera menuju bangunan '
            'tertutup yang kokoh atau kendaraan beratap keras '
            'jika tersedia. Tenda tidak memberikan '
            'perlindungan yang aman dari sambaran petir.',
      ),
      GuideSection(
        title: 'Gunakan peralatan masak dengan aman',
        content:
            'Gunakan kompor camping di luar tenda dengan '
            'ventilasi terbuka dan jauh dari benda mudah '
            'terbakar. Jangan menggunakan kompor atau '
            'menyalakan api di dalam tenda.',
      ),
      GuideSection(
        title: 'Jaga komunikasi',
        content:
            'Informasikan lokasi dan rencana perjalanan '
            'kepada keluarga atau teman. Ketahui jalur '
            'keluar dan kontak pengelola area camping.',
      ),
    ],
    tip:
        'Jangan memaksakan kegiatan camping apabila '
        'kondisi cuaca atau lingkungan tidak aman.',
  ),

  // 5. Persiapan Camping
  CampingGuide(
    id: 'preparation',
    title: 'Persiapan Camping',
    description:
        'Rencanakan perjalanan dan kebutuhan camping.',
    label: 'PERENCANAAN',
    image: GuideAssets.preparation,
    icon: Icons.backpack_outlined,
    color: Color(0xFF657A38),
    backgroundColor: Color(0xFFEDF2DF),
    introduction:
        'Perencanaan sebelum camping membantu mengatur '
        'kebutuhan perlengkapan, biaya, waktu, dan '
        'kesiapan setiap peserta.',
    sections: [
      GuideSection(
        title: 'Tentukan destinasi dan durasi',
        content:
            'Pilih lokasi sesuai kemampuan peserta. '
            'Tentukan tanggal keberangkatan, lama berkemah, '
            'dan perkiraan waktu kembali.',
      ),
      GuideSection(
        title: 'Susun estimasi anggaran',
        content:
            'Perhitungkan biaya tiket masuk, camping, '
            'transportasi, konsumsi, penyewaan perlengkapan, '
            'serta dana cadangan untuk kebutuhan darurat.',
      ),
      GuideSection(
        title: 'Periksa kondisi fisik',
        content:
            'Pastikan seluruh peserta dalam kondisi sehat. '
            'Siapkan obat pribadi dan sesuaikan aktivitas '
            'dengan kemampuan masing-masing.',
      ),
      GuideSection(
        title: 'Siapkan makanan dan air minum',
        content:
            'Bawa makanan yang praktis, mudah disimpan, '
            'serta air minum yang cukup sesuai durasi '
            'dan kebutuhan peserta.',
      ),
      GuideSection(
        title: 'Periksa akses dan perizinan',
        content:
            'Pastikan lokasi camping dapat dikunjungi. '
            'Periksa ketentuan reservasi, izin masuk, '
            'fasilitas, dan peraturan pengelola.',
      ),
      GuideSection(
        title: 'Periksa perlengkapan sebelum berangkat',
        content:
            'Gunakan checklist untuk memastikan seluruh '
            'perlengkapan tersedia dan berfungsi dengan baik. '
            'Bagikan perlengkapan kelompok secara merata.',
      ),
    ],
    tip:
        'Lakukan pengecekan terakhir sebelum meninggalkan '
        'rumah agar tidak ada kebutuhan penting yang tertinggal.',
  ),
];
