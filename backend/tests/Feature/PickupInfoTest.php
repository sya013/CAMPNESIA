<?php

namespace Tests\Feature;

use App\Filament\Pages\Settings;
use App\Models\BusinessSetting;
use App\Models\User;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Livewire\Livewire;
use Tests\TestCase;

class PickupInfoTest extends TestCase
{
    use LazilyRefreshDatabase;

    public function test_pickup_info_defaults_to_null_and_never_exposes_private_settings(): void
    {
        $empty = ['pickup_address' => null, 'operating_hours' => null, 'pickup_notes' => null, 'admin_contact' => null];
        $this->getJson('/api/v1/pickup-info')->assertOk()->assertExactJson(['data' => $empty]);
        BusinessSetting::factory()->create(['id' => 1]);
        $this->getJson('/api/v1/pickup-info')->assertOk()->assertExactJson(['data' => $empty]);
        $this->postJson('/api/v1/pickup-info', [])->assertStatus(405);
    }

    public function test_admin_can_save_reload_and_clear_each_pickup_field_without_changing_bank_settings(): void
    {
        $this->actingAs(User::factory()->create(['role' => 'admin']));
        $settings = BusinessSetting::factory()->create(['id' => 1, 'bank_account' => '1234567890']);
        $data = ['pickup_address' => 'Alamat untuk pengujian', 'operating_hours' => 'Jam operasional untuk pengujian',
            'pickup_notes' => 'Catatan untuk pengujian', 'admin_contact' => 'Kontak untuk pengujian'];
        $component = Livewire::test(Settings::class);
        foreach ($data as $key => $value) {
            $component->assertSet('form.'.$key, null)->set('form.'.$key, $value);
        }
        $component->call('saveForm')->assertHasNoErrors()->assertSee('Perubahan telah disimpan.');
        $this->getJson('/api/v1/pickup-info')->assertExactJson(['data' => $data]);
        $reloaded = Livewire::test(Settings::class);
        foreach ($data as $key => $value) {
            $reloaded->assertSet('form.'.$key, $value)->set('form.'.$key, '');
        }
        $reloaded->call('saveForm')->assertHasNoErrors();
        foreach (array_keys($data) as $key) {
            $this->assertNull($settings->fresh()->getAttribute($key));
        }
        $this->assertSame('1234567890', $settings->fresh()->bank_account);
    }

    public function test_pickup_fields_are_validated_and_customer_cannot_edit_them(): void
    {
        $this->actingAs(User::factory()->create(['role' => 'admin']));
        Livewire::test(Settings::class)->set('form.admin_contact', str_repeat('a', 256))
            ->set('form.pickup_address', str_repeat('a', 2001))->call('saveForm')
            ->assertHasErrors(['form.admin_contact', 'form.pickup_address']);
        $this->assertDatabaseCount('business_settings', 0);
        $this->actingAs(User::factory()->create(['role' => 'customer']));
        Livewire::test(Settings::class)->assertForbidden();
        $this->get(Settings::getUrl())->assertForbidden();
    }
}
