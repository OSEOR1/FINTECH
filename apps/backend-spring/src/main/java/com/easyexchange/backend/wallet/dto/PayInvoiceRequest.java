package com.easyexchange.backend.wallet.dto;

/**
 * @param method Optional. Omit it (or send "Solde easyExchange") to pay from
 *               the account balance. "Caisse — &lt;nom&gt;" pays out of that
 *               jar. Anything else names an external method, in which case
 *               no money moves through easyExchange and the invoice is
 *               recorded as settled elsewhere.
 * @param pin    the transaction PIN, required whenever a balance is debited.
 */
public record PayInvoiceRequest(String method, String pin) {
}
