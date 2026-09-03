package com.easyexchange.backend.user;

public enum AccountType {
    PERSONAL,
    BUSINESS;

    public static AccountType fromWire(String raw) {
        if (raw == null || raw.isBlank()) {
            return PERSONAL;
        }
        return "business".equalsIgnoreCase(raw.trim()) ? BUSINESS : PERSONAL;
    }

    public String toWire() {
        return this == BUSINESS ? "business" : "personal";
    }
}
