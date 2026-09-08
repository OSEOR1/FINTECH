package com.easyexchange.backend.account.dto;

import java.util.List;

public record MoveResponse(String ref, List<AccountResponse> accounts) {
}
