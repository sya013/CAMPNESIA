<?php

namespace App\Notifications;

use Illuminate\Notifications\Messages\MailMessage;
use Illuminate\Notifications\Notification;

class ResetCustomerPassword extends Notification
{
    public function __construct(public string $token) {}

    /**
     * Get the notification's delivery channels.
     *
     * @return array<int, string>
     */
    public function via(object $notifiable): array
    {
        return ['mail'];
    }

    /**
     * Get the mail representation of the notification.
     */
    public function toMail(object $notifiable): MailMessage
    {
        $path = route('password.reset', ['token' => $this->token, 'email' => $notifiable->getEmailForPasswordReset()], absolute: false);

        return (new MailMessage)->subject('Atur ulang kata sandi CAMPNESIA')
            ->view('mail.reset-password', ['resetUrl' => rtrim(config('app.url'), '/').$path,
                'expiresInMinutes' => config('auth.passwords.users.expire')]);
    }
}
