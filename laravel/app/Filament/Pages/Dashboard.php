<?php

namespace App\Filament\Pages;

use App\Services\DashboardReport;
use Filament\Facades\Filament;
use Illuminate\Contracts\Support\Htmlable;
use Illuminate\Database\QueryException;
use Livewire\Attributes\Computed;
use Livewire\Attributes\Locked;
use Livewire\Attributes\Validate;
use Symfony\Component\HttpFoundation\StreamedResponse;

class Dashboard extends \Filament\Pages\Dashboard
{
    protected string $view = 'filament.pages.rental-desk';

    protected static ?string $navigationLabel = 'Dashboard';

    protected static string|\UnitEnum|null $navigationGroup = 'Operasional';

    protected static ?int $navigationSort = 10;

    #[Validate('required|in:7,30,90,365')]
    public string $period = '30';

    #[Locked]
    public ?string $exportError = null;

    public static function canAccess(): bool
    {
        return auth()->user()?->canAccessPanel(Filament::getPanel('admin')) ?? false;
    }

    public function getHeading(): string|Htmlable
    {
        return '';
    }

    public function getTitle(): string|Htmlable
    {
        return 'Dashboard operasional';
    }

    #[Computed]
    public function report(): ?array
    {
        $days = in_array($this->period, ['7', '30', '90', '365'], true) ? (int) $this->period : 30;

        try {
            return app(DashboardReport::class)->build($days);
        } catch (QueryException $exception) {
            report($exception);

            return null;
        }
    }

    public function updatedPeriod(): void
    {
        $this->validateOnly('period');
        unset($this->report);
    }

    public function refreshReport(): void
    {
        $this->exportError = null;
        unset($this->report);
    }

    public function resetPeriod(): void
    {
        $this->period = '365';
        $this->resetValidation('period');
        unset($this->report);
    }

    protected function messages(): array
    {
        return ['period.in' => 'Pilih periode 7, 30, 90, atau 365 hari.'];
    }

    public function exportCsv(): ?StreamedResponse
    {
        abort_unless(auth()->user()?->canAccessPanel(Filament::getPanel('admin')), 403);
        $this->validateOnly('period');
        $days = (int) $this->period;
        $this->exportError = null;
        $file = fopen('php://temp/maxmemory:2097152', 'w+');

        try {
            fwrite($file, "\xEF\xBB\xBF");
            fputcsv($file, ['Nomor pesanan', 'Tanggal dibuat', 'Pelanggan', 'Mulai sewa', 'Selesai sewa', 'Status', 'Total rupiah', 'Catatan'], ',', '"', '');
            foreach (app(DashboardReport::class)->orders($days)->with('user:id,name')->lazyById(500) as $order) {
                $cells = [$order->order_number, $order->created_at->format('Y-m-d H:i'), $order->user?->name ?? '',
                    $order->start_date->toDateString(), $order->end_date->toDateString(), $order->status, $order->total_price, $order->notes ?? ''];
                $cells = array_map(static function (mixed $cell): mixed {
                    return is_string($cell) && preg_match('/^[\s]*[=+\-@]/u', $cell) ? "'".$cell : $cell;
                }, $cells);
                fputcsv($file, $cells, ',', '"', '');
            }
        } catch (QueryException $exception) {
            fclose($file);
            report($exception);
            $this->exportError = 'Ekspor belum berhasil. Periksa koneksi database, lalu coba Ekspor CSV lagi.';

            return null;
        }

        rewind($file);

        return response()->streamDownload(function () use ($file): void {
            fpassthru($file);
            fclose($file);
        }, 'campnesia-pesanan-'.$days.'hari-'.today()->format('Ymd').'.csv', ['Content-Type' => 'text/csv; charset=UTF-8']);
    }
}
