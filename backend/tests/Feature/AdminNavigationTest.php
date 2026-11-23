<?php

namespace Tests\Feature;

use App\Models\User;
use Filament\Actions\CreateAction;
use Filament\Facades\Filament;
use Filament\Navigation\NavigationGroup;
use Filament\Navigation\NavigationItem;
use Illuminate\Support\Facades\Validator;
use Tests\TestCase;

class AdminNavigationTest extends TestCase
{
    public function test_admin_navigation_has_only_ordered_operational_menus_with_icons(): void
    {
        $this->actingAs(User::factory()->make(['role' => 'admin']));
        Filament::setCurrentPanel(Filament::getPanel('admin'));

        $groups = array_values(Filament::getNavigation());
        $this->assertSame(['Operasional', 'Katalog', 'Pengaturan'], array_map(fn (NavigationGroup $group): string => $group->getLabel(), $groups));
        $this->assertSame([
            ['Dashboard', 'Pesanan', 'Pembayaran', 'Invoice', 'Kotak Masuk'],
            ['Produk', 'Stok Produk', 'Favorit', 'Kategori'],
            ['Rekening', 'Pengguna'],
        ], array_map(fn (NavigationGroup $group): array => collect($group->getItems())->map(fn (NavigationItem $item): string => $item->getLabel())->values()->all(), $groups));

        foreach ($groups as $group) {
            foreach ($group->getItems() as $item) {
                $this->assertNotNull($item->getIcon());
            }
        }
    }

    public function test_staff_navigation_keeps_admin_only_menus_hidden(): void
    {
        $this->actingAs(User::factory()->make(['role' => 'staff']));
        Filament::setCurrentPanel(Filament::getPanel('admin'));

        $labels = collect(Filament::getNavigation())->flatMap(fn (NavigationGroup $group): array => collect($group->getItems())->map(fn (NavigationItem $item): string => $item->getLabel())->values()->all());
        $this->assertSame(['Dashboard', 'Pesanan', 'Invoice', 'Kotak Masuk', 'Produk', 'Stok Produk', 'Favorit', 'Kategori'], $labels->all());
    }

    public function test_indonesian_actions_pagination_search_and_validation_are_available(): void
    {
        $this->assertSame('id', app()->getLocale());
        $this->assertSame('Tambah Produk', CreateAction::make()->modelLabel('Produk')->getLabel());
        $this->assertSame('Ubah', __('filament-actions::edit.single.label'));
        $this->assertSame('Hapus', __('filament-actions::delete.single.label'));
        $this->assertSame('Cari…', __('filament-tables::table.fields.search.placeholder'));
        $this->assertSame('Per halaman', __('filament::components/pagination.fields.records_per_page.label'));
        $this->assertSame('Menampilkan 1–4 dari 4', trans_choice('filament::components/pagination.overview', 4, ['first' => 1, 'last' => 4, 'total' => 4]));
        $this->assertSame('Pelanggan', __('admin.roles.customer'));
        $this->assertSame('Judul wajib diisi.', Validator::make(['form' => ['title' => '']], ['form.title' => 'required'])->errors()->first('form.title'));
    }

    public function test_hidden_template_pages_keep_their_existing_routes(): void
    {
        foreach (['pricing', 'calendar', 'todo', 'contacts', 'ui-elements', 'team', 'data-table', 'settings'] as $slug) {
            $this->assertSame(url('/admin/'.$slug), route('filament.admin.pages.'.$slug));
        }
    }
}
