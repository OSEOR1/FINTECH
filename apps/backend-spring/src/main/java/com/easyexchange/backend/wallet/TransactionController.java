package com.easyexchange.backend.wallet;

import java.util.List;

import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.easyexchange.backend.account.Account;
import com.easyexchange.backend.account.ActiveAccount;
import com.easyexchange.backend.user.User;
import com.easyexchange.backend.wallet.dto.TransactionResponse;

@RestController
@RequestMapping("/api/transactions")
public class TransactionController {

    private final TransactionRepository transactionRepository;

    public TransactionController(TransactionRepository transactionRepository) {
        this.transactionRepository = transactionRepository;
    }

    /**
     * @param scope     "user" (default) for everything the person owns, or
     *                  "account" for just the active account's rows.
     * @param includeMoves internal jar/sub-account moves are hidden by
     *                  default: they are the same money changing pocket, so
     *                  showing them in the history would read as spending
     *                  that never happened.
     */
    @GetMapping("/")
    public List<TransactionResponse> list(
            @AuthenticationPrincipal User user,
            @ActiveAccount Account account,
            @RequestParam(name = "scope", required = false, defaultValue = "user") String scope,
            @RequestParam(name = "include_moves", required = false, defaultValue = "false") boolean includeMoves) {

        List<Transaction> rows = "account".equalsIgnoreCase(scope)
                ? transactionRepository.findByAccountOrderByCreatedAtDesc(account)
                : transactionRepository.findByOwnerOrderByCreatedAtDesc(user);

        return rows.stream()
                .filter(tx -> includeMoves || tx.getKind() != Transaction.Kind.MOVE)
                .map(TransactionResponse::from)
                .toList();
    }
}
