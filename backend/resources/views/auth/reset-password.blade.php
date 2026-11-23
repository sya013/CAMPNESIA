<!doctype html>
<html lang="id">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="referrer" content="no-referrer">
    <title>Atur ulang kata sandi CAMPNESIA</title>
</head>
<body>
<main>
    <h1>Atur ulang kata sandi</h1>
    @isset($message)<p role="status">{{ $message }}</p>@endisset
    @if ($errors->any())
        <ul role="alert">@foreach ($errors->all() as $error)<li>{{ $error }}</li>@endforeach</ul>
    @endif
    @unless ($success ?? false)
        <form method="POST" action="{{ route('password.update') }}">
            @csrf
            <input type="hidden" name="token" value="{{ $token }}">
            <p><label for="email">Email</label><br>
                <input id="email" name="email" type="email" autocomplete="email" maxlength="255" value="{{ old('email', $email) }}" required></p>
            <p><label for="password">Kata sandi baru</label><br>
                <input id="password" name="password" type="password" autocomplete="new-password" minlength="8" maxlength="128" aria-describedby="password-help" required></p>
            <p id="password-help">Gunakan 8–128 karakter.</p>
            <p><label for="password_confirmation">Konfirmasi kata sandi</label><br>
                <input id="password_confirmation" name="password_confirmation" type="password" autocomplete="new-password" minlength="8" maxlength="128" required></p>
            <button type="submit">Simpan kata sandi</button>
        </form>
    @endunless
</main>
</body>
</html>
