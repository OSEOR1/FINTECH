package com.easyexchange.backend.wallet;

import java.math.BigDecimal;

import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import com.easyexchange.backend.common.RefGenerator;
import com.easyexchange.backend.user.User;
import com.easyexchange.backend.user.UserRepository;

/**
 * Gives every freshly registered user a starter wallet + demo activity,
 * so their dashboard isn't empty on day one. Mirrors the Django
 * post_save signal that used to seed this data.
 */
@Component
public class DemoDataSeeder {

    private static final BigDecimal WELCOME_BALANCE = new BigDecimal("25000");
    private static final BigDecimal DEMO_INVOICE_AMOUNT = new BigDecimal("12500");

    private final UserRepository userRepository;
    private final ContactRepository contactRepository;
    private final TransactionRepository transactionRepository;
    private final InvoiceRepository invoiceRepository;

    public DemoDataSeeder(
            UserRepository userRepository,
            ContactRepository contactRepository,
            TransactionRepository transactionRepository,
            InvoiceRepository invoiceRepository) {
        this.userRepository = userRepository;
        this.contactRepository = contactRepository;
        this.transactionRepository = transactionRepository;
        this.invoiceRepository = invoiceRepository;
    }

    @Transactional
    public void seedWelcomeData(User user) {
        user.setBalance(WELCOME_BALANCE);
        userRepository.save(user);

        contactRepository.save(new Contact(user, "Koffi Mensah", "+228 90 12 34 56", "EX-2026-001182"));
        contactRepository.save(new Contact(user, "Ama Sena", "+228 91 22 45 09", "EX-2026-003390"));

        Transaction welcomeTx = new Transaction();
        welcomeTx.setOwner(user);
        welcomeTx.setKind(Transaction.Kind.RECHARGE);
        welcomeTx.setLabel("Recharge de bienvenue");
        welcomeTx.setMeta("À l'instant");
        welcomeTx.setAmount(WELCOME_BALANCE);
        welcomeTx.setStatus(Transaction.Status.VALIDATED);
        welcomeTx.setRef(RefGenerator.generate("WLC"));
        transactionRepository.save(welcomeTx);

        Invoice demoInvoice = new Invoice();
        demoInvoice.setOwner(user);
        demoInvoice.setProvider("CEET");
        demoInvoice.setCategory("Électricité");
        demoInvoice.setLabel("Facture CEET — exemple");
        demoInvoice.setAmount(DEMO_INVOICE_AMOUNT);
        demoInvoice.setDueDate("30 jours");
        demoInvoice.setStatus(Invoice.Status.DUE);
        demoInvoice.setRef(RefGenerator.generate("CEET"));
        demoInvoice.setColorKey("rose");
        invoiceRepository.save(demoInvoice);
    }
}
