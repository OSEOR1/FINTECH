package com.easyexchange.backend.wallet;

import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.easyexchange.backend.user.User;
import com.easyexchange.backend.wallet.dto.InvoiceCreateRequest;
import com.easyexchange.backend.wallet.dto.InvoiceResponse;
import com.easyexchange.backend.wallet.dto.PayInvoiceRequest;
import com.easyexchange.backend.wallet.dto.PayInvoiceResponse;

import jakarta.validation.Valid;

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

    @PostMapping("/invoices/")
    @ResponseStatus(HttpStatus.CREATED)
    public InvoiceResponse create(@AuthenticationPrincipal User user, @Valid @RequestBody InvoiceCreateRequest request) {
        return walletService.createInvoice(user, request);
    }

    @PostMapping("/invoices/{invoiceId}/pay/")
    public PayInvoiceResponse pay(
            @AuthenticationPrincipal User user,
            @PathVariable Long invoiceId,
            @RequestBody(required = false) PayInvoiceRequest request) {
        return walletService.payInvoice(user, invoiceId, request == null ? null : request.method());
    }
}
