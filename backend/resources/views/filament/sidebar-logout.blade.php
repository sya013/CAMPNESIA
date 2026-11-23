<form class="cw-logout" method="POST" action="{{ filament()->getLogoutUrl() }}">
    @csrf
    <button type="submit">{{ __('admin.logout') }}</button>
</form>
