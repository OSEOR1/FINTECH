package com.easyexchange.backend.wallet.dto;

public record TransferRequest(String phone, String name, String motif, String amount) {
}
