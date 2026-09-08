package com.easyexchange.backend.config;

import java.math.BigDecimal;
import java.util.Map;

import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.easyexchange.backend.common.Money;
import com.easyexchange.backend.user.User;
import com.easyexchange.backend.wallet.LimitPolicy;

/**
 * Fees and limits, served rather than hardcoded.
 *
 * <p>These numbers previously lived in four places at once — backend
 * constants, the mobile app's mock data, a screen-level constant, and a
 * literal string in French copy. Changing the fee on the server left the app
 * quoting the old one and charging the new one. There is now one source.
 */
@RestController
@RequestMapping("/api/config")
public class WalletConfigController {

    private final LimitPolicy limits;

    public WalletConfigController(LimitPolicy limits) {
        this.limits = limits;
    }

    @GetMapping("/")
    public Map<String, Object> config(@AuthenticationPrincipal User user) {
        BigDecimal outbound = limits.dailyOutboundCap(user);
        BigDecimal inbound = limits.dailyInboundCap(user);
        return Map.of(
                "transfer_fee", Money.format(LimitPolicy.TRANSFER_FEE),
                "withdrawal_fee", Money.format(LimitPolicy.WITHDRAWAL_FEE),
                // null means "no ceiling at this KYC level"
                "daily_outbound_cap", outbound == null ? "" : Money.format(outbound),
                "daily_inbound_cap", inbound == null ? "" : Money.format(inbound),
                "kyc_level", user.getKycLevel() == null ? 1 : user.getKycLevel());
    }
}
