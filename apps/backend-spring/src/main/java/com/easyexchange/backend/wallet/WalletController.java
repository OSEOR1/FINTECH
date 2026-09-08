package com.easyexchange.backend.wallet;

import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.easyexchange.backend.account.Account;
import com.easyexchange.backend.account.ActiveAccount;
import com.easyexchange.backend.user.User;
import com.easyexchange.backend.wallet.dto.RechargeRequest;
import com.easyexchange.backend.wallet.dto.RechargeResponse;
import com.easyexchange.backend.wallet.dto.TransferRequest;
import com.easyexchange.backend.wallet.dto.TransferResponse;
import com.easyexchange.backend.wallet.dto.WithdrawRequest;
import com.easyexchange.backend.wallet.dto.WithdrawResponse;

/**
 * Money in and out of one account.
 *
 * <p>Which account is decided by {@link ActiveAccount} — the
 * {@code X-Account-Id} header, or the caller's main account when it is
 * absent, which is what keeps pre-sub-account clients working.
 */
@RestController
@RequestMapping("/api/wallet")
public class WalletController {

    private final WalletService walletService;

    public WalletController(WalletService walletService) {
        this.walletService = walletService;
    }

    @PostMapping("/recharge/")
    public RechargeResponse recharge(
            @AuthenticationPrincipal User user,
            @ActiveAccount Account account,
            @RequestBody RechargeRequest request) {
        return walletService.recharge(user, account, request);
    }

    @PostMapping("/withdraw/")
    public WithdrawResponse withdraw(
            @AuthenticationPrincipal User user,
            @ActiveAccount Account account,
            @RequestBody WithdrawRequest request) {
        return walletService.withdraw(user, account, request);
    }

    @PostMapping("/transfer/")
    public TransferResponse transfer(
            @AuthenticationPrincipal User user,
            @ActiveAccount Account account,
            @RequestBody TransferRequest request) {
        return walletService.transfer(user, account, request);
    }
}
