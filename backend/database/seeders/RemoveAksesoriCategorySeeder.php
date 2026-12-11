<?php

namespace Database\Seeders;

use App\Models\Category;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;

class RemoveAksesoriCategorySeeder extends Seeder
{
    public function run(): void
    {
        $deleted = DB::transaction(function (): int {
            $categories = Category::query()
                ->where(function ($query): void {
                    $query->whereIn('slug', ['aksesori', 'aksesoris', 'perlengkapan-tidur'])
                        ->orWhereRaw('LOWER(TRIM(name)) IN (?, ?, ?)', ['aksesori', 'aksesoris', 'perlengkapan tidur']);
                })
                ->lockForUpdate()
                ->get();

            foreach ($categories as $category) {
                foreach ($category->products()->lockForUpdate()->get() as $product) {
                    $isCookingEquipment = $product->slug === 'kompor-portable';
                    $target = Category::query()->firstOrCreate(
                        ['slug' => $isCookingEquipment ? 'alat-masak' : 'alat-pendukung'],
                        ['name' => $isCookingEquipment ? 'Alat Masak' : 'Alat Pendukung', 'is_active' => true],
                    );

                    $product->category()->associate($target);
                    $product->save();
                    $this->command?->info($product->name.' dipindahkan ke '.$target->name.'.');
                }

                $category->delete();
            }

            return $categories->count();
        });

        $this->command?->info('Selesai. '.$deleted.' kategori Aksesori/Aksesoris dan Perlengkapan Tidur dihapus tanpa menghapus produk.');
    }
}
