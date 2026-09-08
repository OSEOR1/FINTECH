package com.easyexchange.backend.account;

import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.easyexchange.backend.account.dto.AccountCreateRequest;
import com.easyexchange.backend.account.dto.AccountResponse;
import com.easyexchange.backend.account.dto.AccountUpdateRequest;
import com.easyexchange.backend.account.dto.MoveRequest;
import com.easyexchange.backend.account.dto.MoveResponse;
import com.easyexchange.backend.user.User;

import jakarta.validation.Valid;

@RestController
@RequestMapping("/api/accounts")
public class AccountController {

    private final AccountService accountService;

    public AccountController(AccountService accountService) {
        this.accountService = accountService;
    }

    /** Every pocket the user owns: the main account, sub-accounts, jars. */
    @GetMapping("/")
    public List<AccountResponse> list(@AuthenticationPrincipal User user) {
        return accountService.listActiveResponses(user);
    }

    @PostMapping("/")
    @ResponseStatus(HttpStatus.CREATED)
    public AccountResponse create(
            @AuthenticationPrincipal User user,
            @Valid @RequestBody AccountCreateRequest request) {
        return accountService.create(user, request);
    }

    @PatchMapping("/{accountId}/")
    public AccountResponse update(
            @AuthenticationPrincipal User user,
            @PathVariable Long accountId,
            @Valid @RequestBody AccountUpdateRequest request) {
        return accountService.update(user, accountId, request);
    }

    /**
     * Closes an account. Whatever is left sweeps back to the main account
     * first, so this can never strand money.
     */
    @DeleteMapping("/{accountId}/")
    public List<AccountResponse> close(@AuthenticationPrincipal User user, @PathVariable Long accountId) {
        return accountService.close(user, accountId);
    }

    /** Moves money between two of the caller's own accounts. */
    @PostMapping("/move/")
    public MoveResponse move(@AuthenticationPrincipal User user, @Valid @RequestBody MoveRequest request) {
        return accountService.move(user, request);
    }
}
