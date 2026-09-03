package com.easyexchange.backend.wallet.dto;

/** {@code method} is optional: omit it (or send "Solde easyExchange") to pay
 * from the wallet balance as before; any other value pays directly via that
 * external method instead, without touching the balance. */
public record PayInvoiceRequest(String method) {
}
