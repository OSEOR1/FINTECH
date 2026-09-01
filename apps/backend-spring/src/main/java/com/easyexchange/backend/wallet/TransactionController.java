package com.easyexchange.backend.wallet;

import java.util.List;

import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.easyexchange.backend.user.User;
import com.easyexchange.backend.wallet.dto.TransactionResponse;

@RestController
@RequestMapping("/api/transactions")
public class TransactionController {

    private final TransactionRepository transactionRepository;

    public TransactionController(TransactionRepository transactionRepository) {
        this.transactionRepository = transactionRepository;
    }

    @GetMapping("/")
    public List<TransactionResponse> list(@AuthenticationPrincipal User user) {
        return transactionRepository.findByOwnerOrderByCreatedAtDesc(user).stream()
                .map(TransactionResponse::from).toList();
    }
}
