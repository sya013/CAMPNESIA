import '../../../models/camping_destination.dart';

const List<CampingDestination> campingDestinations = [
  // Ranca Upas
  CampingDestination(
    id: '1',
    name: 'Ranca Upas',
    location: 'Ciwidey, Bandung, Jawa Barat',
    image: 'assets/images/destinations/ranca_upas.jpg',
    ticketPrice: 40000,
    priceLabel: 'Estimasi tiket camping',
    priceUnit: '/orang',
    additionalCost: 'Belum termasuk penyewaan perlengkapan.',
    rating: 4.6,
    ratingSource: 'Top-Rated.Online',
    difficulty: 'Mudah',
    description:
        'Ranca Upas menawarkan pengalaman berkemah di tengah '
        'hamparan rumput hijau dengan udara pegunungan yang sejuk. '
        'Pemandangan alam dan suasana yang tenang menjadikan '
        'destinasi ini cocok untuk camping bersama keluarga, '
        'teman, maupun pemula.',
    facilities: [
      'Area camping',
      'Toilet',
      'Area parkir',
      'Warung makan',
      'Mushola',
      'Air bersih',
      'Penyewaan tenda',
    ],
  ),

  // Ranu Kumbolo
  CampingDestination(
    id: '2',
    name: 'Ranu Kumbolo',
    location: 'Lumajang, Jawa Timur',
    image: 'assets/images/destinations/ranu_kumbolo.jpg',
    ticketPrice: 78000,
    priceLabel: 'Estimasi biaya pendakian',
    priceUnit: '/orang (2 hari)',
    additionalCost:
        'Tarif hari kerja. Belum termasuk transportasi, '
        'pendamping, dan perlengkapan camping.',
    rating: 4.8,
    ratingSource: 'Google Maps melalui Jawa Pos, 2025',
    difficulty: 'Sulit',
    description:
        'Ranu Kumbolo merupakan danau di kawasan Gunung Semeru '
        'yang dikelilingi perbukitan hijau dan pemandangan alam '
        'yang indah. Destinasi ini dikenal dengan panorama '
        'matahari terbit dan suasana berkemah di tepi danau. '
        'Perjalanan menuju lokasi membutuhkan persiapan fisik '
        'serta perlengkapan pendakian yang memadai.',
    facilities: ['Area camping'],
    informationSource: 'Referensi biaya detikJatim, Juli 2026',
  ),

  // Bedengan
  CampingDestination(
    id: '3',
    name: 'Bedengan',
    location: 'Dau, Malang, Jawa Timur',
    image: 'assets/images/destinations/bedengan.jpg',
    ticketPrice: 15000,
    priceLabel: 'Estimasi tiket masuk',
    priceUnit: '/orang',
    additionalCost: 'Biaya camping Rp 35.000/tenda/malam.',
    rating: 4.6,
    ratingSource: 'Santuy Club',
    difficulty: 'Mudah',
    description:
        'Bumi Perkemahan Bedengan menawarkan suasana hutan '
        'pinus yang asri, aliran sungai, dan udara yang sejuk. '
        'Destinasi ini cocok untuk kegiatan camping bersama '
        'keluarga, teman, maupun komunitas.',
    facilities: [
      'Area camping',
      'Toilet',
      'Area parkir',
      'Penyewaan perlengkapan camping',
    ],
    informationSource: 'Situs Desa Selorejo',
  ),

  // Gunung Puntang
  CampingDestination(
    id: '4',
    name: 'Gunung Puntang',
    location: 'Cimaung, Bandung, Jawa Barat',
    image: 'assets/images/destinations/gunung_puntang.jpg',
    ticketPrice: 35000,
    priceLabel: 'Estimasi biaya camping',
    priceUnit: '/orang/malam',
    additionalCost:
        'Biaya masuk kawasan dan fasilitas tambahan '
        'perlu dikonfirmasi kepada pengelola.',
    rating: 4.5,
    ratingSource: 'ApaBuka',
    difficulty: 'Mudah',
    description:
        'Bumi Perkemahan Gunung Puntang menawarkan pengalaman '
        'berkemah di tengah hutan pinus dengan udara sejuk, '
        'aliran sungai, dan pemandangan pegunungan. '
        'Area perkemahan di kaki gunung cocok untuk camping '
        'bersama teman, keluarga, maupun pemula.',
    facilities: ['Area camping', 'Toilet', 'Area parkir', 'Warung makan'],
  ),
];
