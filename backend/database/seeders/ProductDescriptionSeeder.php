<?php

namespace Database\Seeders;

use App\Models\Product;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;

class ProductDescriptionSeeder extends Seeder
{
    public function run(): void
    {
        $updated = DB::transaction(function (): int {
            $count = 0;

            foreach (Product::query()->with('category')->lockForUpdate()->get() as $product) {
                if (trim((string) $product->description) !== '') {
                    continue;
                }

                $product->description = $this->descriptionFor($product);
                $product->save();
                $count++;
            }

            return $count;
        });

        $this->command?->info('Selesai. Deskripsi '.$updated.' produk telah dilengkapi.');
    }

    private function descriptionFor(Product $product): string
    {
        $name = $product->name;
        $key = strtolower($name);
        $details = [
            'capitan' => 'Alat penjepit untuk membantu mengangkat dan membalik bahan makanan saat memasak di area camping.',
            'cooking set' => 'Perangkat masak untuk menyiapkan makanan selama berkemah. Sesuaikan jumlah alat dengan kebutuhan rombongan dan periksa kelengkapannya saat pengambilan.',
            'gas + tabung' => 'Pilihan gas beserta tabung untuk kebutuhan memasak saat camping. Pastikan sambungannya sesuai dengan kompor yang digunakan.',
            'gas portable baru' => 'Gas portable untuk kebutuhan bahan bakar kompor selama kegiatan luar ruang. Periksa kecocokan jenis tabung dengan kompor sebelum digunakan.',
            'gas refill' => 'Pilihan isi ulang gas untuk kebutuhan memasak selama berkemah. Konfirmasikan jenis tabung dan kecocokan kompor kepada admin.',
            'gelas' => 'Wadah minum untuk melengkapi kebutuhan makan dan minum di lokasi camping atau piknik. Bersihkan setelah digunakan dan simpan bersama perlengkapan makan.',
            'kompor koper' => 'Kompor dengan wadah berbentuk koper untuk kebutuhan memasak di lokasi camping. Gunakan pada permukaan stabil di area terbuka dengan sirkulasi udara yang baik.',
            'kompor kotak' => 'Kompor berbentuk kotak untuk menyiapkan makanan dan minuman saat berkemah. Pastikan bahan bakar sesuai dan gunakan di area terbuka.',
            'kompor windproof' => 'Pilihan kompor windproof untuk kebutuhan memasak di alam terbuka. Letakkan pada permukaan stabil dan sesuaikan penggunaannya dengan kondisi angin.',
            '2 kursi + meja + 1 tripod bluetooth' => 'Paket berisi dua kursi, satu meja, dan satu tripod Bluetooth untuk bersantai sekaligus mengambil foto bersama di lokasi piknik atau camping.',
            '2 kursi + meja' => 'Paket dua kursi dan satu meja untuk tempat duduk serta meletakkan makanan atau perlengkapan saat piknik dan camping.',
            '2 kursi' => 'Pilihan dua kursi untuk bersantai berdua di lokasi camping atau piknik. Tempatkan pada permukaan yang rata dan stabil.',
            'kursi' => 'Tempat duduk untuk beristirahat, menikmati pemandangan, atau berkumpul di area camping. Gunakan pada permukaan yang rata dan stabil.',
            'tripod bluetooth' => 'Tripod untuk membantu menempatkan ponsel saat mengambil foto atau video bersama. Periksa kesesuaian penjepit dan koneksi Bluetooth dengan perangkatmu.',
            'headlamp' => 'Lampu yang dipasang di kepala untuk membantu penerangan sambil menjaga kedua tangan tetap bebas. Berguna saat menyiapkan perlengkapan atau berjalan di area camping pada malam hari.',
            'lampu bakpao' => 'Lampu camping berbentuk bakpao untuk membantu menerangi area istirahat dan aktivitas malam. Periksa sumber daya serta cara pemasangannya saat pengambilan.',
            'lampu lentera' => 'Lampu lentera untuk penerangan di area berkumpul atau tempat beristirahat saat berkemah. Letakkan atau pasang sesuai petunjuk penggunaan.',
            'kupluk & syal' => 'Pilihan kupluk dan syal untuk menutup bagian kepala serta leher saat beraktivitas dalam cuaca sejuk. Cocok sebagai pelengkap pakaian camping.',
            'sarung tangan' => 'Pelengkap pakaian untuk menutup tangan selama kegiatan luar ruang. Sesuaikan ukuran dan jenisnya dengan aktivitas yang direncanakan.',
            'termos' => 'Wadah minuman untuk dibawa saat perjalanan atau berkemah. Pastikan tutup terpasang rapat dan bersihkan setelah digunakan.',
            'tiang flysheet' => 'Tiang penyangga untuk membantu mendirikan flysheet di area camping. Sesuaikan pemasangan dengan ukuran flysheet dan kondisi lokasi.',
            'tempat telur' => 'Wadah untuk menata telur yang dibawa sebagai bahan makanan saat camping. Susun bersama logistik dengan hati-hati agar tidak tertekan barang lain.',
            'sleeping bag ultralight' => 'Pilihan kantong tidur ultralight untuk melengkapi perlengkapan istirahat saat camping. Sesuaikan dengan kondisi cuaca dan kebutuhan perjalananmu.',
            'sleeping bag polar bulu' => 'Pilihan kantong tidur polar bulu untuk melengkapi kenyamanan beristirahat di tempat camping. Gunakan bersama alas tidur dan jaga tetap kering.',
            'sleeping bag mummy' => 'Kantong tidur model mummy untuk perlengkapan istirahat selama berkemah. Sesuaikan ruang gerak dan kenyamanannya sebelum memulai perjalanan.',
            'rompi vester' => 'Rompi sebagai pelengkap pakaian untuk kegiatan camping dan perjalanan luar ruang. Padukan dengan pakaian lain sesuai kondisi cuaca.',
            'matras spons' => 'Alas tidur berbahan spons untuk memberi lapisan antara tubuh dan permukaan tanah atau lantai tenda saat beristirahat.',
            'matras alumunium foil' => 'Matras dengan lapisan aluminium foil sebagai alas tambahan di tempat beristirahat. Letakkan di atas permukaan yang rata dan bebas benda tajam.',
            'kantong air minum portable' => 'Wadah portable untuk membawa persediaan air minum selama kegiatan luar ruang. Pastikan penutup rapat dan bersihkan sebelum serta sesudah digunakan.',
            'kacamata las (scvn)' => 'Pilihan kacamata model las SCVN sebagai aksesori kegiatan luar ruang. Konfirmasikan fungsi dan kesesuaiannya kepada admin sebelum digunakan.',
            'kacamata biasa' => 'Pilihan kacamata untuk melengkapi perlengkapan kegiatan luar ruang. Periksa kenyamanan bingkai dan kondisi lensa saat pengambilan.',
            'kacamata running' => 'Pilihan kacamata untuk menemani aktivitas lari dan perjalanan luar ruang. Pastikan bingkai terasa pas dan pandangan tetap nyaman saat bergerak.',
            'foot warmer' => 'Perlengkapan penghangat kaki untuk melengkapi kebutuhan saat cuaca dingin. Ikuti petunjuk penggunaan dan periksa kenyamanan selama pemakaian.',
            'body warmer' => 'Perlengkapan penghangat tubuh untuk kegiatan dalam cuaca dingin. Gunakan sesuai petunjuk pemakaian produk.',
            'emergency blanket' => 'Selimut darurat sebagai pelengkap perlengkapan siaga saat kegiatan luar ruang. Simpan di bagian tas yang mudah dijangkau dan ikuti petunjuk penggunaannya.',
            'baselayer' => 'Lapisan pakaian dasar untuk dipadukan dengan pakaian luar selama kegiatan camping atau pendakian. Pilih ukuran yang nyaman dan sesuaikan dengan cuaca.',
            'baterai' => 'Sumber daya pengganti untuk perlengkapan elektronik selama camping. Konfirmasikan ukuran, tipe, dan jumlah yang sesuai dengan perangkatmu.',
            'footprint' => 'Alas tambahan di bawah tenda untuk membantu memisahkan lantai tenda dari permukaan tanah. Sesuaikan ukuran dengan tenda dan rapikan sebelum pemasangan.',
            'jas hujan ponco' => 'Jas hujan model ponco sebagai perlengkapan menghadapi hujan selama kegiatan luar ruang. Atur pemakaian agar tidak mengganggu langkah dan gerakan.',
            'jaket windproof' => 'Pilihan jaket windproof untuk lapisan luar saat beraktivitas di area berangin. Sesuaikan ukuran dan padukan dengan pakaian sesuai kondisi cuaca.',
            'jaket uv' => 'Pilihan jaket UV untuk melengkapi pakaian saat beraktivitas di luar ruang pada siang hari. Sesuaikan ukuran dengan kenyamanan bergerak.',
            'jaket sherpa eiger' => 'Pilihan jaket Sherpa Eiger sebagai lapisan pakaian saat camping dalam cuaca sejuk. Pastikan ukurannya sesuai agar nyaman dipadukan dengan pakaian lain.',
            'jaket dakron' => 'Pilihan jaket dakron untuk melengkapi pakaian saat berkemah dalam cuaca sejuk. Sesuaikan ukuran dan lapisan pakaian dengan kebutuhan perjalanan.',
            'jaket anak' => 'Jaket anak untuk melengkapi pakaian saat camping bersama keluarga. Periksa kesesuaian ukuran dan kenyamanan anak sebelum digunakan.',
            'celana kain panjang' => 'Celana panjang untuk melengkapi pakaian saat camping dan perjalanan luar ruang. Pilih ukuran yang memberi ruang gerak nyaman.',
            'celana cargo' => 'Celana model cargo untuk kegiatan camping dan perjalanan luar ruang. Sesuaikan ukuran agar nyaman saat berjalan, duduk, dan bergerak.',
            'celana pendek' => 'Celana pendek untuk kegiatan santai di lokasi camping atau piknik. Sesuaikan penggunaannya dengan cuaca dan kondisi jalur.',
            'sandal gunung' => 'Sandal gunung untuk melengkapi alas kaki selama kegiatan luar ruang. Periksa kesesuaian ukuran serta kenyamanan tali sebelum digunakan.',
            'sepatu trail run' => 'Pilihan sepatu trail run untuk aktivitas lari di jalur luar ruang. Sesuaikan ukuran dan kenyamanan dengan kondisi lintasan yang akan dilalui.',
        ];

        if (isset($details[$key])) {
            return $details[$key];
        }

        if (str_starts_with($key, 'carrier')) {
            return $name.'. Tas untuk membawa pakaian, logistik, dan perlengkapan pendakian. Atur barang sesuai kebutuhan perjalanan dan sesuaikan tali agar nyaman dipakai.';
        }

        if (str_starts_with($key, 'hydropack')) {
            return $name.'. Pilihan tas untuk membawa kebutuhan minum dan barang kecil saat kegiatan luar ruang. Konfirmasikan kelengkapan wadah air serta selangnya saat pengambilan.';
        }

        if (str_starts_with($key, 'daypack') || str_starts_with($key, 'backpack')) {
            return $name.'. Tas untuk membawa bekal, pakaian, dan barang pribadi saat perjalanan atau kegiatan luar ruang. Sesuaikan isi dengan kapasitas tas dan kebutuhan aktivitas.';
        }

        if (str_starts_with($key, 'rain bag cover')) {
            return $name.'. Penutup tas sebagai lapisan tambahan saat menghadapi hujan dan percikan air. Sesuaikan kapasitas dengan tas serta pastikan penutup terpasang rapi.';
        }

        if (str_starts_with($key, 'tracking pole') || str_starts_with($key, 'trekking pole')) {
            return $name.'. Tongkat untuk membantu tumpuan dan keseimbangan saat berjalan di jalur pendakian. Sesuaikan pegangan dan cara penggunaan dengan kondisi jalur.';
        }

        if (str_starts_with($key, 'hammock')) {
            return $name.'. Tempat beristirahat gantung untuk bersantai di area camping. Pasang pada titik penyangga yang kokoh dan periksa pemasangannya sebelum digunakan.';
        }

        if (str_starts_with($key, 'flysheet')) {
            return $name.'. Lembaran peneduh untuk membuat area bersantai atau menata perlengkapan di tempat camping. Sesuaikan pemasangan dengan ukuran area dan kondisi cuaca.';
        }

        if (str_starts_with($key, 'kupluk')) {
            return $name.'. Penutup kepala untuk melengkapi pakaian saat camping dalam cuaca sejuk. Sesuaikan pemakaian agar tetap nyaman selama beraktivitas.';
        }

        if (str_starts_with($key, 'topi')) {
            return $name.'. Aksesori penutup kepala untuk menemani perjalanan, camping, dan kegiatan luar ruang. Sesuaikan ukuran agar nyaman dipakai saat bergerak.';
        }

        if (str_starts_with($key, 'jaket')) {
            return $name.'. Lapisan pakaian luar untuk kegiatan camping dan perjalanan. Sesuaikan ukuran serta lapisan pakaian dengan cuaca di tempat tujuan.';
        }

        if (str_starts_with($key, 'sepatu')) {
            return $name.'. Pilihan alas kaki untuk perjalanan dan kegiatan luar ruang. Periksa ukuran, kenyamanan pijakan, serta kondisi sol sebelum digunakan.';
        }

        if (str_contains($key, 'tenda')) {
            return $name.'. Perlengkapan tempat beristirahat saat camping. Pilih lokasi pemasangan yang rata dan sesuaikan kapasitas dengan jumlah anggota rombongan.';
        }

        if (str_contains($key, 'sleeping bag')) {
            return $name.'. Kantong tidur untuk melengkapi kebutuhan istirahat selama berkemah. Gunakan bersama alas tidur dan sesuaikan dengan cuaca di lokasi camping.';
        }

        return $name.'. Perlengkapan kategori '.($product->category?->name ?? 'camping').' untuk melengkapi kebutuhan kegiatan luar ruang. Periksa kondisi dan kelengkapannya saat pengambilan sebelum memulai perjalanan.';
    }
}
