<?php

namespace App\Providers\Filament;

use App\Filament\Pages\Dashboard;
use Filament\Enums\ThemeMode;
use Filament\Http\Middleware\Authenticate;
use Filament\Http\Middleware\AuthenticateSession;
use Filament\Http\Middleware\DisableBladeIconComponents;
use Filament\Http\Middleware\DispatchServingFilamentEvent;
use Filament\Navigation\NavigationGroup;
use Filament\Panel;
use Filament\PanelProvider;
use Filament\Support\Assets\Css;
use Filament\Support\Colors\Color;
use Filament\Support\Enums\Width;
use Filament\View\PanelsRenderHook;
use Filament\Widgets\AccountWidget;
use Illuminate\Cookie\Middleware\AddQueuedCookiesToResponse;
use Illuminate\Cookie\Middleware\EncryptCookies;
use Illuminate\Foundation\Http\Middleware\PreventRequestForgery;
use Illuminate\Routing\Middleware\SubstituteBindings;
use Illuminate\Session\Middleware\StartSession;
use Illuminate\View\Middleware\ShareErrorsFromSession;

class AdminPanelProvider extends PanelProvider
{
    public function panel(Panel $panel): Panel
    {
        return $panel
            ->default()
            ->id('admin')
            ->path('admin')
            ->login()
            ->brandName('CAMPNESIA')
            ->brandLogo(fn () => view('filament.brand'))
            ->brandLogoHeight('2.25rem')
            ->maxContentWidth(Width::Full)
            ->defaultThemeMode(ThemeMode::Light)
            ->darkMode()
            ->sidebarWidth('15.5rem')
            ->globalSearchKeyBindings(['ctrl+k', 'command+k'])
            ->navigationGroups([
                NavigationGroup::make('Operasional')->collapsible(false),
                NavigationGroup::make('Katalog')->collapsible(false),
                NavigationGroup::make('Pengaturan')->collapsible(false),
            ])
            ->renderHook(PanelsRenderHook::SIDEBAR_FOOTER, fn () => view('filament.sidebar-logout'))
            ->assets([
                Css::make('campnesia-desk', asset('css/campnesia-desk.css').'?v='.filemtime(public_path('css/campnesia-desk.css'))),
                Css::make('campnesia-dashstack', asset('css/campnesia-dashstack.css').'?v='.filemtime(public_path('css/campnesia-dashstack.css'))),
                Css::make('campnesia-workspace', asset('css/campnesia-workspace.css').'?v='.filemtime(public_path('css/campnesia-workspace.css'))),
            ])

            ->colors([
                'primary' => Color::hex('#24566a'),
            ])
            ->discoverResources(in: app_path('Filament/Resources'), for: 'App\Filament\Resources')
            ->discoverPages(in: app_path('Filament/Pages'), for: 'App\Filament\Pages')
            ->pages([
                Dashboard::class,
            ])
            ->discoverWidgets(in: app_path('Filament/Widgets'), for: 'App\Filament\Widgets')
            ->widgets([
                AccountWidget::class,

            ])
            ->middleware([
                EncryptCookies::class,
                AddQueuedCookiesToResponse::class,
                StartSession::class,
                AuthenticateSession::class,
                ShareErrorsFromSession::class,
                PreventRequestForgery::class,
                SubstituteBindings::class,
                DisableBladeIconComponents::class,
                DispatchServingFilamentEvent::class,
            ])
            ->authMiddleware([
                Authenticate::class,
            ]);
    }
}
