<x-filament-panels::page>
    @php
        $module = static::MODULE;
        $descriptions = [
            'favorites' => null,
            'stock' => 'Periksa stok fisik, reservasi tertinggi, dan sisa kapasitas pada tanggal sewa.',
            'pricing' => 'Tarif sewa per hari dalam rupiah. Harga pesanan tetap dihitung di server.',
            'calendar' => 'Jadwal pengambilan dan pengembalian pesanan yang dikonfirmasi atau sedang disewa.',
            'todo' => 'Daftar pekerjaan pribadi untuk persiapan alat dan operasional harian.',
            'contacts' => 'Buku kontak bersama untuk pemasok, mitra, dan kebutuhan operasional.',
            'inbox' => 'Pesan internal antar-admin dan staf CAMPNESIA.',
            'invoices' => 'Rincian biaya sewa dari pesanan yang tersimpan. Invoice bukan bukti pembayaran.',
            'team' => 'Anggota admin dan staf yang memiliki akses panel CAMPNESIA.',
            'table' => 'Buku pesanan dengan pencarian, status, urutan, dan rincian transaksi.',
            'settings' => 'Identitas usaha yang ditampilkan pada invoice. Hanya admin yang dapat mengubahnya.',
            'ui-elements' => 'Komponen panel dan contoh interaksi. Kontrol di halaman ini tidak mengubah transaksi.',
        ];
    @endphp
    <div class="cw-page" x-data @keydown.escape.window="if ($wire.showForm) $wire.closeForm()">
        @if ($descriptions[$module])<p class="cw-description">{{ $descriptions[$module] }}</p>@endif
        <p class="cw-feedback" wire:loading.delay role="status">Memproses perubahan, tunggu sebentar.</p>
        <p class="cw-error" wire:offline role="alert">Koneksi terputus. Sambungkan kembali internet atau server lokal, lalu ulangi tindakan.</p>
        @if ($notice)<p class="cw-feedback" role="status">{{ $notice }}</p>@endif
        @if ($errors->any())
            <div class="cw-error" role="alert"><strong>Periksa kembali isian berikut.</strong><ul>@foreach ($errors->all() as $error)<li>{{ $error }}</li>@endforeach</ul></div>
        @endif

        @if (in_array($module, ['todo', 'contacts']))
            <div class="cw-actions cw-no-print"><button class="cw-primary" wire:click="openForm" wire:loading.attr="disabled">{{ ['todo' => 'Tambah tugas', 'contacts' => 'Tambah kontak', 'inbox' => 'Tulis pesan'][$module] }}</button></div>
        @endif

        @if ($showForm || $module === 'settings')
            <section class="cw-panel cw-no-print" aria-labelledby="cw-form-title" x-init="$el.querySelector('input,select,textarea')?.focus()">
                <h2 id="cw-form-title">{{ $module === 'settings' ? 'Identitas usaha' : ($module === 'inbox' ? 'Tulis pesan' : ($editingId ? __('admin.edit_data') : 'Tambah data')) }}</h2>
                <form wire:submit="saveForm" class="cw-form">
                    @if ($module === 'inbox')
                        @php
                            $members = collect();
                            $recipientError = false;
                            try {
                                $members = \App\Models\User::query()->whereIn('role', ['admin', 'staff'])->whereKeyNot(auth()->id())->orderBy('name')->get();
                            } catch (\Illuminate\Database\QueryException $exception) {
                                report($exception);
                                $recipientError = true;
                            }
                        @endphp
                        <label>Penerima<select aria-label="Penerima" wire:model="form.recipient_id" required><option value="">Pilih anggota tim</option>@foreach ($members as $member)<option value="{{ $member->id }}">{{ $member->name }} ({{ __('admin.roles.'.$member->role) }})</option>@endforeach</select></label>
                        @if($recipientError)<p class="cw-error cw-full" role="alert">Penerima belum dapat dimuat. Periksa koneksi database, lalu tutup dan buka kembali formulir.</p>@endif
                        <label>Subjek<input wire:model="form.subject" maxlength="255" required></label>
                        <label class="cw-full">Pesan<textarea wire:model="form.body" rows="6" maxlength="10000" required></textarea></label>
                        <p class="cw-muted cw-full">Pesan masuk ke akun tim di aplikasi ini. Pilihan penerima berasal dari akun admin/staf yang sudah terdaftar.</p>
                    @elseif ($module === 'todo')
                        <label>Judul tugas<input wire:model="form.title" maxlength="255" required></label>
                        <label>Tenggat (opsional)<input type="date" wire:model="form.due_date"></label>
                    @else
                        <label>Nama {{ $module === 'settings' ? 'usaha' : 'kontak' }}<input wire:model="form.name" maxlength="255" required></label>
                        @if ($module === 'contacts')<label>Perusahaan (opsional)<input wire:model="form.company" maxlength="255"></label>@endif
                        <label>{{ __('admin.email') }} (opsional)<input type="email" wire:model="form.email" maxlength="255"></label>
                        <label>Telepon (opsional)<input type="tel" wire:model="form.phone" maxlength="30"></label>
                        <label class="cw-full">Alamat (opsional)<textarea wire:model="form.address" maxlength="2000" rows="3"></textarea></label>
                        @if ($module === 'contacts')<label class="cw-full">Catatan (opsional)<textarea wire:model="form.notes" maxlength="5000" rows="3"></textarea></label>@else<label class="cw-full">Catatan akhir invoice (opsional)<textarea wire:model="form.invoice_footer" maxlength="2000" rows="3"></textarea></label>@endif
                        @if ($module === 'settings')
                            <h3 class="cw-full">Info pengambilan</h3>
                            <p class="cw-muted cw-full">Isian ini ditampilkan kepada pelanggan. Kosongkan informasi yang belum tersedia.</p>
                            <label class="cw-full">Alamat pengambilan (opsional)<textarea wire:model="form.pickup_address" maxlength="2000" rows="3"></textarea></label>
                            <label class="cw-full">Jam operasional (opsional)<textarea wire:model="form.operating_hours" maxlength="2000" rows="3"></textarea></label>
                            <label class="cw-full">Catatan pengambilan (opsional)<textarea wire:model="form.pickup_notes" maxlength="2000" rows="3"></textarea></label>
                            <label class="cw-full">Kontak admin (opsional)<input wire:model="form.admin_contact" maxlength="255"></label>
                        @endif
                    @endif
                    <div class="cw-actions cw-full"><button class="cw-primary" type="submit" wire:loading.attr="disabled">{{ $module === 'inbox' ? 'Kirim pesan internal' : 'Simpan' }}</button>@if ($module !== 'settings')<button type="button" wire:click="closeForm">Batal</button>@endif</div>
                </form>
            </section>
        @endif

        @if ($module === 'calendar')
            <section class="cw-panel">
                <form class="cw-toolbar" wire:submit="moveMonth(0)"><button type="button" wire:click="moveMonth(-1)" aria-label="Bulan sebelumnya">Sebelumnya</button><label>Bulan<input type="month" wire:model="month" min="2000-01" max="2099-12" required></label><button type="submit">Tampilkan</button><button type="button" wire:click="moveMonth(1)" aria-label="Bulan berikutnya">Berikutnya</button></form>
                <p class="cw-muted">Ambil dan kembali dapat terjadi pada hari yang sama. Klik jadwal untuk membuka pesanan terkait.</p>
                <div class="cw-calendar-scroll" tabindex="0" aria-label="Kalender sewa, geser mendatar pada layar kecil">
                    <div class="cw-calendar">
                        @foreach (['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'] as $day)<strong class="cw-day-name">{{ $day }}</strong>@endforeach
                        @foreach ($this->calendarDays as $day)
                            <section class="cw-day {{ $day['date']->isToday() ? 'cw-today' : '' }} {{ $day['date']->format('Y-m') !== $month ? 'cw-outside' : '' }}">
                                <h2><time datetime="{{ $day['date']->toDateString() }}">{{ $day['date']->format('j M') }}</time></h2>
                                @foreach ($day['events'] as $event)
                                    <a class="cw-event" href="{{ \App\Filament\Resources\Orders\OrderResource::getUrl('index', ['search' => $event->order_number]) }}">{{ $event->start_date->isSameDay($day['date']) ? 'Ambil' : '' }}{{ $event->start_date->isSameDay($day['date']) && $event->end_date->isSameDay($day['date']) ? ' & ' : '' }}{{ $event->end_date->isSameDay($day['date']) ? 'Kembali' : '' }}<strong>{{ $event->order_number }}</strong><span>{{ $event->user?->name }}</span></a>
                                @endforeach
                            </section>
                        @endforeach
                    </div>
                </div>
                @if (collect($this->calendarDays)->every(fn ($day) => $day['events']->isEmpty()))<p class="cw-empty">Belum ada pengambilan atau pengembalian terkonfirmasi pada bulan ini. Jadwal akan muncul setelah pesanan dikonfirmasi.</p>@endif
            </section>
        @elseif ($module === 'ui-elements')
            <div class="cw-showcase">
                <section class="cw-panel"><h2>Aksi dan umpan balik</h2><p>Tombol utama untuk menyimpan perubahan; tombol sekunder untuk membatalkan.</p><div class="cw-actions"><button class="cw-primary" wire:click="showDemoNotice">Tampilkan notifikasi</button><button disabled>Tidak tersedia</button></div><p class="cw-feedback" role="status">Contoh pesan berhasil dengan petunjuk yang jelas.</p><p class="cw-error">Contoh validasi: lengkapi judul sebelum menyimpan.</p></section>
                <section class="cw-panel"><h2>Pilihan dan status</h2><label class="cw-check"><input type="checkbox" wire:model.live="demoToggle"> Tandai contoh selesai</label><p aria-live="polite">Contoh {{ $demoToggle ? 'selesai' : 'belum selesai' }}.</p><label>Status contoh<select aria-label="Status contoh" wire:model.live="demoStatus">@foreach (\App\Models\Order::STATUSES as $key => $label)<option value="{{ $key }}">{{ $label }}</option>@endforeach</select></label><p>Status dipilih: {{ \App\Models\Order::STATUSES[$demoStatus] ?? 'Pilih status' }}</p><div class="cw-statuses">@foreach (\App\Models\Order::STATUSES as $key => $label)<span class="cn-status-label cn-status-{{ $key }}">{{ $label }}</span>@endforeach</div></section>
                <section class="cw-panel cw-full"><h2>Informasi yang dapat dilipat</h2><details><summary>Bagaimana biaya sewa dihitung?</summary><p>Tarif per hari × jumlah alat × jumlah hari sewa. Hari awal dan hari akhir termasuk dalam durasi. Nilai akhir dihitung oleh server ketika pesanan dibuat.</p></details><p class="cw-muted">Gunakan Tab dan Enter untuk mencoba kontrol, lalu ubah tema melalui menu akun untuk melihat kedua tampilan.</p></section>
            </div>
        @elseif (in_array($module, ['favorites', 'stock', 'inbox', 'invoices']))
            @if ($module === 'stock')
                <section class="cw-panel cw-no-print">
                    <form wire:submit="applyDates" class="cw-stock-dates">
                        {{ $this->rentalDates }}
                        <x-filament::button type="submit" color="primary" wire:loading.attr="disabled">Terapkan tanggal</x-filament::button>
                    </form>
                    <p class="cw-muted cw-applied-period" role="status">Periode diterapkan: {{ \App\Filament\TablePresentation::date($appliedStart) }}@if ($appliedEnd !== $appliedStart) sampai {{ \App\Filament\TablePresentation::date($appliedEnd) }}@endif, {{ (int) \Carbon\CarbonImmutable::parse($appliedStart)->diffInDays($appliedEnd) + 1 }} hari.</p>
                </section>
            @endif
            <div class="cw-no-print">{{ $this->table }}</div>
            @if ($this->dataError)
                <div class="cw-error" role="alert"><p>Data belum dapat dimuat. Periksa koneksi database, lalu coba lagi.</p><x-filament::button type="button" wire:click="$refresh">Coba lagi</x-filament::button></div>
            @endif
        @elseif ($module !== 'settings')
            @php
                $rows = $this->rows;
                $favorites = in_array($module, ['favorites', 'stock', 'pricing']) ? \App\Models\Favorite::query()->where('user_id', auth()->id())->pluck('product_id')->all() : [];
                $filters = match ($module) {
                    'favorites', 'stock', 'pricing' => ['all' => 'Semua produk', 'active' => 'Aktif', 'inactive' => 'Nonaktif'],
                    'todo' => ['all' => 'Semua tugas', 'open' => 'Belum selesai', 'done' => 'Selesai', 'starred' => 'Ditandai'],
                    'inbox' => ['all' => 'Semua pesan', 'received' => 'Diterima', 'sent' => 'Terkirim', 'unread' => 'Belum dibaca', 'starred' => 'Ditandai', 'archived' => 'Arsip'],
                    'invoices', 'table' => ['all' => 'Semua status', ...\App\Models\Order::STATUSES],
                    default => [],
                };
            @endphp
            <section class="cw-panel cw-no-print">
                <div class="cw-toolbar">
                    <label>Cari<input type="search" wire:model.live.debounce.300ms="search" maxlength="200" placeholder="{{ in_array($module, ['invoices', 'table']) ? 'Nomor pesanan' : ($module === 'inbox' ? 'Subjek pesan' : 'Nama atau judul') }}"></label>
                    @if ($filters)<label>Filter<select aria-label="Filter" wire:model.live="filter">@foreach ($filters as $value => $label)<option value="{{ $value }}">{{ $label }}</option>@endforeach</select></label>@endif
                    <label>Urutan<select aria-label="Urutan" wire:model.live="sort"><option value="newest">Terbaru</option><option value="oldest">Terlama</option>@if ($module !== 'inbox')<option value="name">{{ in_array($module, ['table', 'invoices']) ? 'Nomor ID' : 'Nama / judul' }}</option>@endif</select></label>
                    @if ($module === 'team' && auth()->user()->role === 'admin')<a class="cw-button" href="{{ \App\Filament\Resources\Users\UserResource::getUrl('index') }}">Kelola anggota tim</a>@endif
                    @if (in_array($module, ['favorites', 'pricing', 'stock']))<a class="cw-button" href="{{ \App\Filament\Resources\Products\ProductResource::getUrl('index') }}">Kelola produk</a>@endif
                </div>
                @if (in_array($module, ['stock', 'pricing']))
                    <form wire:submit="applyDates" class="cw-toolbar"><label>Mulai sewa<input type="date" wire:model="startDate" min="2000-01-01" max="2099-12-31" required></label><label>Selesai sewa<input type="date" wire:model="endDate" min="2000-01-01" max="2099-12-31" required></label><button type="submit">Terapkan tanggal</button></form>
                    <p class="cw-muted">Periode diterapkan: {{ $appliedStart }} sampai {{ $appliedEnd }}. Durasi {{ (int) \Carbon\CarbonImmutable::parse($appliedStart)->diffInDays($appliedEnd) + 1 }} hari (inklusif).</p>
                @endif
                @if ($rows->isEmpty())
                    <div class="cw-empty"><h2>{{ $search !== '' || $filter !== 'all' ? 'Tidak ada hasil yang sesuai' : 'Belum ada '.(['favorites' => 'produk favorit', 'stock' => 'produk', 'pricing' => 'tarif produk', 'todo' => 'tugas', 'contacts' => 'kontak', 'inbox' => 'pesan', 'invoices' => 'pesanan', 'table' => 'pesanan', 'team' => 'anggota tim'][$module]) }}</h2><p>{{ $search !== '' || $filter !== 'all' ? 'Coba kata pencarian lain atau kembalikan filter ke semua.' : match ($module) { 'favorites' => __('admin.favorites_help'), 'todo' => 'Pilih Tambah tugas untuk mencatat pekerjaan pertama.', 'contacts' => 'Pilih Tambah kontak untuk menyimpan kontak operasional.', 'inbox' => 'Pilih Tulis pesan untuk menghubungi anggota tim yang terdaftar.', 'stock', 'pricing' => 'Tambahkan alat dan tarif asli melalui Kelola produk.', default => 'Data akan muncul setelah transaksi atau anggota terkait ditambahkan.' } }}</p></div>
                @elseif (in_array($module, ['favorites', 'team']))
                    <div class="cw-card-grid">
                        @foreach ($rows as $row)
                            <article class="cw-card" wire:key="card-{{ $row->id }}">
                                @if ($module === 'favorites')
                                    @if ($row->image)<img src="{{ \Illuminate\Support\Facades\Storage::disk('public')->url($row->image) }}" alt="{{ $row->name }}" width="320" height="200" loading="lazy">@endif
                                    <p class="cw-muted">{{ $row->category?->name }}</p><h2>{{ $row->name }}</h2><p class="cw-price">Rp{{ number_format($row->price_per_day, 0, ',', '.') }} <small>/ hari</small></p><p>{{ $row->is_active ? 'Aktif' : 'Nonaktif' }} · Stok fisik {{ $row->stock }}</p><div class="cw-actions"><a class="cw-button" href="{{ \App\Filament\Resources\Products\ProductResource::getUrl('index', ['search' => $row->name]) }}">Lihat produk</a><button wire:click="toggleFavorite({{ $row->id }})">Hapus favorit</button></div>
                                @else
                                    <span class="cw-initial" aria-hidden="true">{{ mb_substr($row->name, 0, 1) }}</span><h2>{{ $row->name }}</h2><p>{{ __('admin.roles.'.$row->role) }}</p><a href="mailto:{{ $row->email }}">{{ $row->email }}</a>@if ($row->phone)<p>{{ $row->phone }}</p>@endif
                                @endif
                            </article>
                        @endforeach
                    </div>
                @else
                    <div class="cw-table-scroll" tabindex="0" aria-label="Daftar {{ $this->getTitle() }}, geser mendatar bila diperlukan">
                        <table class="cw-table"><thead><tr>
                            @if (in_array($module, ['stock', 'pricing']))<th>Produk / kategori</th><th>Tarif per hari</th>@if ($module === 'stock')<th>Stok fisik</th><th>Reservasi tertinggi</th><th>Tersedia</th>@else<th>Estimasi periode</th>@endif<th>Status</th><th>Aksi</th>
                            @elseif ($module === 'todo')<th>Tugas</th><th>Tenggat</th><th>Status</th><th>Aksi</th>
                            @elseif ($module === 'contacts')<th>Nama / perusahaan</th><th>Surel / telepon</th><th>Alamat</th><th>Aksi</th>
                            @elseif ($module === 'inbox')<th>Subjek</th><th>Dari / kepada</th><th>Tanggal</th><th>Status</th><th>Aksi</th>
                            @else<th>Nomor pesanan</th><th>Pelanggan</th><th>Tanggal sewa</th><th>Total</th><th>Status</th><th>Aksi</th>@endif
                        </tr></thead><tbody>
                        @foreach ($rows as $row)
                            <tr wire:key="row-{{ $row->id }}">
                                @if (in_array($module, ['stock', 'pricing']))
                                    <td><strong>{{ $row->name }}</strong><small>{{ $row->category?->name }}</small></td><td>Rp{{ number_format($row->price_per_day, 0, ',', '.') }}</td>
                                    @if ($module === 'stock')
                                        @php
                                            $reserved = $this->reserved($row->id);
                                        @endphp
                                        <td>{{ $row->stock }}</td><td>{{ $reserved }}</td><td><strong>{{ max(0, $row->stock - $reserved) }}</strong></td>
                                    @else<td>Rp{{ number_format($row->price_per_day * ((int) \Carbon\CarbonImmutable::parse($appliedStart)->diffInDays($appliedEnd) + 1), 0, ',', '.') }}<small>Untuk 1 unit</small></td>@endif
                                    <td>{{ $row->is_active ? 'Aktif' : 'Nonaktif' }}</td><td><button wire:click="toggleFavorite({{ $row->id }})">{{ in_array($row->id, $favorites) ? 'Hapus favorit' : 'Favoritkan' }}</button></td>
                                @elseif ($module === 'todo')
                                    <td><strong class="{{ $row->is_completed ? 'cw-complete' : '' }}">{{ $row->title }}</strong>@if ($row->is_starred)<small>Ditandai penting</small>@endif</td><td>{{ $row->due_date?->translatedFormat('d M Y') ?? 'Tanpa tenggat' }}@if ($row->due_date?->isBefore(today()) && ! $row->is_completed)<small>Lewat tenggat</small>@endif</td><td><button wire:click="toggleTask({{ $row->id }}, 'is_completed')" aria-pressed="{{ $row->is_completed ? 'true' : 'false' }}">{{ $row->is_completed ? 'Selesai' : 'Belum selesai' }}</button></td><td><div class="cw-actions"><button wire:click="toggleTask({{ $row->id }}, 'is_starred')" aria-pressed="{{ $row->is_starred ? 'true' : 'false' }}">{{ $row->is_starred ? 'Lepas tanda' : 'Tandai' }}</button><button wire:click="openForm({{ $row->id }})">{{ __('admin.edit') }}</button><button wire:click="deleteRecord({{ $row->id }})" wire:confirm="Hapus tugas ini?">Hapus</button></div></td>
                                @elseif ($module === 'contacts')
                                    <td><strong>{{ $row->name }}</strong><small>{{ $row->company }}</small></td><td>@if ($row->email)<a href="mailto:{{ $row->email }}">{{ $row->email }}</a>@endif<small>{{ $row->phone }}</small></td><td>{{ $row->address }}@if ($row->notes)<details><summary>Catatan</summary><p>{{ $row->notes }}</p></details>@endif</td><td><div class="cw-actions"><button wire:click="openForm({{ $row->id }})">{{ __('admin.edit') }}</button><button wire:click="deleteRecord({{ $row->id }})" wire:confirm="Hapus kontak ini dari buku kontak bersama?">Hapus</button></div></td>
                                @elseif ($module === 'inbox')
                                    <td><button class="cw-text-button" wire:click="openMessage({{ $row->id }})">{{ $row->message->subject }}</button>@if ($row->is_starred)<small>Ditandai</small>@endif</td><td>{{ $row->folder === 'received' ? 'Dari: '.($row->message->sender?->name ?? 'Akun dihapus') : 'Kepada: '.($row->message->recipient?->name ?? 'Akun dihapus') }}</td><td>{{ $row->created_at->format('d M Y H:i') }}</td><td>{{ $row->read_at ? 'Dibaca' : 'Belum dibaca' }}<small>{{ $row->folder === 'sent' ? 'Terkirim' : 'Diterima' }}</small></td><td><div class="cw-actions"><button wire:click="updateMessage({{ $row->id }}, 'star')">{{ $row->is_starred ? 'Lepas tanda' : 'Tandai' }}</button><button wire:click="updateMessage({{ $row->id }}, 'archive')">{{ $row->archived_at ? 'Pulihkan' : 'Arsipkan' }}</button>@if ($row->folder === 'received')<button wire:click="updateMessage({{ $row->id }}, 'unread')">Belum dibaca</button>@endif</div></td>
                                @else
                                    <td><strong>{{ $row->order_number }}</strong></td><td>{{ $row->user?->name }}</td><td>{{ $row->start_date->format('d M Y') }}<small>sampai {{ $row->end_date->format('d M Y') }}</small></td><td>Rp{{ number_format($row->total_price, 0, ',', '.') }}</td><td><span class="cn-status-label cn-status-{{ $row->status }}">{{ \App\Models\Order::STATUSES[$row->status] }}</span></td><td>@if ($module === 'invoices')<button wire:click="selectInvoice({{ $row->id }})">Buka invoice</button>@else<a class="cw-button" href="{{ \App\Filament\Resources\Orders\OrderResource::getUrl('index', ['search' => $row->order_number]) }}">Rincian pesanan</a>@endif</td>
                                @endif
                            </tr>
                        @endforeach
                        </tbody></table>
                    </div>
                @endif
                <nav class="cw-pagination" aria-label="{{ __('admin.pagination') }}"><p>{{ trans_choice('filament::components/pagination.overview', $rows->total(), ['first' => $rows->firstItem() ?? 0, 'last' => $rows->lastItem() ?? 0, 'total' => $rows->total()]) }}</p><div class="cw-actions"><button wire:click="previousPage" @disabled($rows->onFirstPage())>Sebelumnya</button><span>Halaman {{ $rows->currentPage() }} / {{ $rows->lastPage() }}</span><button wire:click="nextPage" @disabled(! $rows->hasMorePages())>Berikutnya</button></div></nav>
            </section>
        @endif

        @php
            $entry = $invoice = $business = null;
            $detailError = false;
            try {
                if ($module === 'inbox') {
                    $entry = $this->selectedMessage;
                } elseif ($module === 'invoices' && $this->invoice) {
                    $invoice = $this->invoice;
                    $business = \App\Models\BusinessSetting::query()->find(1);
                }
            } catch (\Illuminate\Database\QueryException $exception) {
                report($exception);
                $detailError = true;
            }
        @endphp
        @if($detailError)<div class="cw-error" role="alert"><p>Rincian belum dapat dimuat. Periksa koneksi database, lalu coba lagi.</p><x-filament::button wire:click="$refresh">Coba lagi</x-filament::button></div>@endif
        @if ($entry && ! $detailError)
            <article class="cw-panel" aria-labelledby="cw-message-title"><h2 id="cw-message-title">{{ $entry->message->subject }}</h2><p class="cw-muted">{{ $entry->message->sender?->name ?? 'Akun dihapus' }} kepada {{ $entry->message->recipient?->name ?? 'Akun dihapus' }} · {{ $entry->created_at->format('d M Y H:i') }}</p><p class="cw-message-body">{{ $entry->message->body }}</p></article>
        @endif
        @if ($invoice && ! $detailError)
            <article class="cw-panel cw-invoice" aria-labelledby="cw-invoice-title">
                <div class="cw-invoice-head"><div><p class="cw-muted">Dari</p><h2>{{ $business?->name ?? 'CAMPNESIA' }}</h2><p>{{ $business?->address }}</p><p>{{ $business?->email }} {{ $business?->phone }}</p></div><div><p class="cw-muted">Kepada</p><h2>{{ $invoice->user?->name }}</h2><p>{{ $invoice->user?->address }}</p><p>{{ $invoice->user?->email }}</p></div><div><h2 id="cw-invoice-title">Invoice {{ $invoice->order_number }}</h2><p>Dibuat {{ $invoice->created_at->format('d M Y') }}</p><p>{{ \App\Models\Order::STATUSES[$invoice->status] }}</p><p>Sewa {{ $invoice->start_date->format('d M Y') }} sampai {{ $invoice->end_date->format('d M Y') }}</p></div></div>
                <div class="cw-invoice-items">{{ $this->invoiceDetails }}</div>
                <p class="cw-invoice-total">Total {{ \App\Filament\TablePresentation::rupiah($invoice->total_price) }}</p><p>{{ $business?->invoice_footer }}</p><p class="cw-muted">Dokumen rincian sewa, bukan bukti pembayaran.</p><button class="cw-primary cw-no-print" type="button" x-on:click="window.print()">Cetak / simpan PDF</button>
            </article>
        @endif
    </div>
</x-filament-panels::page>
