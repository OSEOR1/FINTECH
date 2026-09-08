package com.easyexchange.backend.wallet.dto;

/** @param pin the transaction PIN, required whenever the user has one enabled. */
public record TransferRequest(String phone, String name, String motif, String amount, String pin) {
}
