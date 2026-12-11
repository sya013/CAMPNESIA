<?php

namespace Tests\Unit;

use App\Models\Category;
use App\Models\Order;
use App\Models\Product;
use App\Models\User;
use App\Policies\CategoryPolicy;
use App\Policies\OrderPolicy;
use App\Policies\ProductPolicy;
use App\Policies\UserPolicy;
use Filament\Panel;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

class AdminRoleTest extends TestCase
{
    public static function roles(): array
    {
        return [
            'admin' => ['admin', true],
            'customer' => ['customer', false],
            'retired staff role' => ['staff', false],
        ];
    }

    #[DataProvider('roles')]
    public function test_only_admin_can_use_the_panel_and_operational_permissions(string $role, bool $allowed): void
    {
        $user = new User;
        $user->role = $role;
        $panel = $this->createStub(Panel::class);
        $panel->method('getId')->willReturn('admin');
        $otherPanel = $this->createStub(Panel::class);
        $otherPanel->method('getId')->willReturn('other');

        $this->assertSame($allowed, $user->canAccessPanel($panel));
        $this->assertSame($allowed, (new ProductPolicy)->update($user, new Product));
        $this->assertSame($allowed, (new CategoryPolicy)->update($user, new Category));
        $this->assertSame($allowed, (new OrderPolicy)->changeStatus($user, new Order));
        $this->assertSame($allowed, (new UserPolicy)->create($user));
        $this->assertFalse($user->canAccessPanel($otherPanel));
    }
}
