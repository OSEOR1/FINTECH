package com.easyexchange.backend.user.dto;

public record UpdateProfileRequest(String name, String email, String phone, String language) {
}
