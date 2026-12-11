<?php

namespace App\Notifications;

use Illuminate\Notifications\Notification;

class OrderPaymentReviewed extends Notification
{
    /**
     * @param array{type: string, order_id: string, title: string, message: string} $details
     */
    public function __construct(public array $details)
    {
    }

    public function via(object $notifiable): array
    {
        return ['database'];
    }

    public function toArray(object $notifiable): array
    {
        return $this->details;
    }
}
