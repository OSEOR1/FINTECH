package com.easyexchange.backend.wallet.dto;

/** @param pin the transaction PIN, required whenever the user has one enabled. */
public record RechargeRequest(String method, String amount, String pin) {
}
