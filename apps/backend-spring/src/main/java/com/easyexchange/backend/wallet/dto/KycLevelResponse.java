package com.easyexchange.backend.wallet.dto;

import com.easyexchange.backend.user.User;
import com.easyexchange.backend.wallet.KycLevel;

public record KycLevelResponse(Integer level, String title, String detail, String status) {
    public static KycLevelResponse from(KycLevel kycLevel, User user) {
        String status;
        if (kycLevel.getLevel() < user.getKycLevel()) {
            status = "verified";
        } else if (kycLevel.getLevel().equals(user.getKycLevel())) {
            status = "active";
        } else {
            status = "incomplete";
        }
        return new KycLevelResponse(kycLevel.getLevel(), kycLevel.getTitle(), kycLevel.getDetail(), status);
    }
}
