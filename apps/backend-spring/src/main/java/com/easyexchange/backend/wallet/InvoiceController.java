package com.easyexchange.backend.wallet;

import java.util.List;

import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.easyexchange.backend.user.User;
import com.easyexchange.backend.wallet.dto.InvoiceResponse;
import com.easyexchange.backend.wallet.dto.PayInvoiceResponse;

@RestController
@RequestMapping("/api")
public class InvoiceController {

    private final InvoiceRepository invoiceRepository;
    private final WalletService walletService;

    public InvoiceController(InvoiceRepository invoiceRepository, WalletService walletService) {
        this.invoiceRepository = invoiceRepository;
        this.walletService = walletService;
    }

    @GetMapping("/invoices/")
    public List<InvoiceResponse> list(@AuthenticationPrincipal User user) {
        return invoiceRepository.findByOwnerOrderByStatusAscDueDateAsc(user).stream()
                .map(InvoiceResponse::from).toList();
    }

    @PostMapping("/invoices/{invoiceId}/pay/")
    public PayInvoiceResponse pay(@AuthenticationPrincipal User user, @PathVariable Long invoiceId) {
        return walletService.payInvoice(user, invoiceId);
    }
}
