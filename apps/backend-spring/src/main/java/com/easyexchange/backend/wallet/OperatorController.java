package com.easyexchange.backend.wallet;

import java.util.List;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.security.core.annotation.AuthenticationPrincipal;

import com.easyexchange.backend.account.Account;
import com.easyexchange.backend.account.ActiveAccount;
import com.easyexchange.backend.user.User;
import com.easyexchange.backend.wallet.dto.BuyPlanRequest;
import com.easyexchange.backend.wallet.dto.BuyPlanResponse;
import com.easyexchange.backend.wallet.dto.OperatorResponse;

@RestController
@RequestMapping("/api")
public class OperatorController {

    private final OperatorRepository operatorRepository;
    private final WalletService walletService;

    public OperatorController(OperatorRepository operatorRepository, WalletService walletService) {
        this.operatorRepository = operatorRepository;
        this.walletService = walletService;
    }

    @GetMapping("/operators/")
    public List<OperatorResponse> list() {
        return operatorRepository.findAllWithPlans().stream().map(OperatorResponse::from).toList();
    }

    @PostMapping("/plans/{planId}/buy/")
    public BuyPlanResponse buy(
            @AuthenticationPrincipal User user,
            @ActiveAccount Account account,
            @PathVariable Long planId,
            @RequestBody(required = false) BuyPlanRequest request) {
        return walletService.buyPlan(user, account, planId, request == null ? null : request.pin());
    }
}
