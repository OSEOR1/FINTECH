package com.easyexchange.backend.wallet;

import java.math.BigDecimal;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.easyexchange.backend.common.ApiException;
import com.easyexchange.backend.common.RefGenerator;
import com.easyexchange.backend.user.User;
import com.easyexchange.backend.user.UserRepository;
import com.easyexchange.backend.user.dto.UserResponse;
import com.easyexchange.backend.wallet.dto.BuyPlanResponse;
import com.easyexchange.backend.wallet.dto.ContactResponse;
import com.easyexchange.backend.wallet.dto.InvoiceCreateRequest;
import com.easyexchange.backend.wallet.dto.InvoiceResponse;
import com.easyexchange.backend.wallet.dto.PayInvoiceResponse;
import com.easyexchange.backend.wallet.dto.RechargeRequest;
import com.easyexchange.backend.wallet.dto.RechargeResponse;
import com.easyexchange.backend.wallet.dto.TransactionResponse;
import com.easyexchange.backend.wallet.dto.TransferRequest;
import com.easyexchange.backend.wallet.dto.TransferResponse;
import com.easyexchange.backend.wallet.dto.WithdrawRequest;
import com.easyexchange.backend.wallet.dto.WithdrawResponse;

@Service
public class WalletService {

    private static final BigDecimal TRANSFER_FEE = new BigDecimal("250");
    private static final BigDecimal WITHDRAWAL_FEE = new BigDecimal("100");
    private static final BigDecimal DAILY_TRANSFER_LIMIT = new BigDecimal("200000");

    private final UserRepository userRepository;
    private final ContactRepository contactRepository;
    private final TransactionRepository transactionRepository;
    private final InvoiceRepository invoiceRepository;
    private final CreditPlanRepository creditPlanRepository;

    public WalletService(
            UserRepository userRepository,
            ContactRepository contactRepository,
            TransactionRepository transactionRepository,
            InvoiceRepository invoiceRepository,
            CreditPlanRepository creditPlanRepository) {
        this.userRepository = userRepository;
        this.contactRepository = contactRepository;
        this.transactionRepository = transactionRepository;
        this.invoiceRepository = invoiceRepository;
        this.creditPlanRepository = creditPlanRepository;
    }

    private BigDecimal parseAmount(String raw, String errorMessage) {
        if (raw == null || raw.isBlank()) {
            throw ApiException.badRequest(errorMessage);
        }
        BigDecimal amount;
        try {
            amount = new BigDecimal(raw);
        } catch (NumberFormatException e) {
            throw ApiException.badRequest(errorMessage);
        }
        if (amount.signum() <= 0) {
            throw ApiException.badRequest(errorMessage);
        }
        return amount;
    }

    @Transactional
    public RechargeResponse recharge(User user, RechargeRequest request) {
        String method = request.method() == null ? "" : request.method().trim();
        BigDecimal amount = parseAmount(request.amount(), "Montant ou méthode invalide.");
        if (method.isEmpty()) {
            throw ApiException.badRequest("Montant ou méthode invalide.");
        }

        user.setBalance(user.getBalance().add(amount));
        userRepository.save(user);

        String prefix = method.length() >= 3 ? method.substring(0, 3).toUpperCase() : method.toUpperCase();
        String ref = RefGenerator.generate(prefix);
        Transaction tx = new Transaction();
        tx.setOwner(user);
        tx.setKind(Transaction.Kind.RECHARGE);
        tx.setLabel("Recharge " + method);
        tx.setMeta("À l'instant");
        tx.setAmount(amount);
        tx.setStatus(Transaction.Status.VALIDATED);
        tx.setRef(ref);
        transactionRepository.save(tx);

        return new RechargeResponse(ref, UserResponse.from(user), TransactionResponse.from(tx));
    }

    @Transactional
    public WithdrawResponse withdraw(User user, WithdrawRequest request) {
        String method = request.method() == null ? "" : request.method().trim();
        BigDecimal amount = parseAmount(request.amount(), "Montant ou méthode invalide.");
        if (method.isEmpty()) {
            throw ApiException.badRequest("Montant ou méthode invalide.");
        }

        BigDecimal total = amount.add(WITHDRAWAL_FEE);
        if (user.getBalance().compareTo(total) < 0) {
            throw ApiException.badRequest("Solde insuffisant.");
        }

        user.setBalance(user.getBalance().subtract(total));
        userRepository.save(user);

        String ref = RefGenerator.generate("WDR");
        Transaction tx = new Transaction();
        tx.setOwner(user);
        tx.setKind(Transaction.Kind.WITHDRAWAL);
        tx.setLabel("Retrait vers " + method);
        tx.setMeta("À l'instant");
        tx.setAmount(amount.negate());
        tx.setStatus(Transaction.Status.VALIDATED);
        tx.setRef(ref);
        transactionRepository.save(tx);

        return new WithdrawResponse(
                ref, com.easyexchange.backend.common.Money.format(total), UserResponse.from(user),
                TransactionResponse.from(tx));
    }

    @Transactional
    public TransferResponse transfer(User user, TransferRequest request) {
        String phone = request.phone() == null ? "" : request.phone().trim();
        String name = request.name() == null ? "" : request.name().trim();
        String motif = request.motif() == null ? "" : request.motif().trim();
        BigDecimal amount = parseAmount(request.amount(), "Destinataire ou montant invalide.");
        if (phone.isEmpty()) {
            throw ApiException.badRequest("Destinataire ou montant invalide.");
        }
        if (amount.compareTo(DAILY_TRANSFER_LIMIT) > 0) {
            throw ApiException.badRequest("Le plafond journalier est dépassé.");
        }

        BigDecimal total = amount.add(TRANSFER_FEE);
        if (user.getBalance().compareTo(total) < 0) {
            throw ApiException.badRequest("Solde insuffisant.");
        }

        Contact contact = contactRepository.findByOwnerAndPhone(user, phone)
                .orElseGet(() -> {
                    Contact created = new Contact(user, name.isEmpty() ? phone : name, phone, "Nouveau contact");
                    return contactRepository.save(created);
                });

        user.setBalance(user.getBalance().subtract(total));
        userRepository.save(user);

        String ref = RefGenerator.generate("TRF");
        Transaction tx = new Transaction();
        tx.setOwner(user);
        tx.setKind(Transaction.Kind.TRANSFER_OUT);
        tx.setLabel("Transfert vers " + contact.getName());
        tx.setMeta(motif.isEmpty() ? "À l'instant" : motif);
        tx.setAmount(amount.negate());
        tx.setStatus(Transaction.Status.VALIDATED);
        tx.setRef(ref);
        transactionRepository.save(tx);

        return new TransferResponse(
                ref, com.easyexchange.backend.common.Money.format(total), ContactResponse.from(contact),
                UserResponse.from(user), TransactionResponse.from(tx));
    }

    private static final String WALLET_BALANCE_METHOD = "Solde easyExchange";

    /**
     * @param method How the bill is actually being settled. "Solde
     *               easyExchange" (or blank, for backward compatibility)
     *               debits the internal balance exactly like before; any
     *               other value (a mobile money operator, "Carte bancaire",
     *               a PayPal email, a crypto asset...) is treated as a
     *               direct external payment — the balance is left
     *               untouched, matching how Recharge never assumes the
     *               wallet is the funding source either.
     */
    @Transactional
    public PayInvoiceResponse payInvoice(User user, Long invoiceId, String method) {
        Invoice invoice = invoiceRepository.findByIdAndOwner(invoiceId, user)
                .orElseThrow(() -> ApiException.notFound("Facture introuvable."));
        if (invoice.getStatus() == Invoice.Status.PAID) {
            throw ApiException.badRequest("Facture déjà payée.");
        }

        String paymentMethod = (method == null || method.isBlank()) ? WALLET_BALANCE_METHOD : method.trim();
        boolean fromWallet = WALLET_BALANCE_METHOD.equalsIgnoreCase(paymentMethod);

        if (fromWallet) {
            if (user.getBalance().compareTo(invoice.getAmount()) < 0) {
                throw ApiException.badRequest("Solde insuffisant.");
            }
            user.setBalance(user.getBalance().subtract(invoice.getAmount()));
            userRepository.save(user);
        }

        invoice.setStatus(Invoice.Status.PAID);
        invoiceRepository.save(invoice);

        String prefix = invoice.getProvider().length() >= 4
                ? invoice.getProvider().substring(0, 4).toUpperCase()
                : invoice.getProvider().toUpperCase();
        String ref = RefGenerator.generate(prefix.isEmpty() ? "INV" : prefix);
        Transaction tx = new Transaction();
        tx.setOwner(user);
        tx.setKind(Transaction.Kind.BILL);
        tx.setLabel(invoice.getLabel());
        tx.setMeta(fromWallet ? "À l'instant" : "Payé via " + paymentMethod);
        tx.setAmount(invoice.getAmount().negate());
        tx.setStatus(Transaction.Status.PAID);
        tx.setRef(ref);
        transactionRepository.save(tx);

        return new PayInvoiceResponse(
                ref, InvoiceResponse.from(invoice), UserResponse.from(user), TransactionResponse.from(tx));
    }

    private static final String[] INVOICE_COLOR_KEYS = { "brand", "rose", "cyan", "indigo", "amber", "emerald", "sky" };

    /** There's no real biller API to pull bills from — the user is the one
     * who knows they owe CEET/YAS/whoever, so they log it here themselves,
     * then pay it through whichever method they like. */
    @Transactional
    public InvoiceResponse createInvoice(User user, InvoiceCreateRequest request) {
        BigDecimal amount = parseAmount(request.amount(), "Montant invalide.");
        String provider = request.provider().trim();
        String category = request.category().trim();
        String label = (request.label() == null || request.label().isBlank())
                ? "Facture " + provider + " — " + category
                : request.label().trim();

        Invoice invoice = new Invoice();
        invoice.setOwner(user);
        invoice.setProvider(provider);
        invoice.setCategory(category);
        invoice.setLabel(label);
        invoice.setAmount(amount);
        invoice.setDueDate(request.dueDate().trim());
        invoice.setStatus(Invoice.Status.DUE);
        invoice.setColorKey(INVOICE_COLOR_KEYS[Math.floorMod(provider.toLowerCase().hashCode(), INVOICE_COLOR_KEYS.length)]);

        String prefix = provider.length() >= 4 ? provider.substring(0, 4).toUpperCase() : provider.toUpperCase();
        invoice.setRef(RefGenerator.generate(prefix.isEmpty() ? "INV" : prefix));

        return InvoiceResponse.from(invoiceRepository.save(invoice));
    }

    @Transactional
    public BuyPlanResponse buyPlan(User user, Long planId) {
        CreditPlan plan = creditPlanRepository.findById(planId)
                .orElseThrow(() -> ApiException.notFound("Forfait introuvable."));
        if (user.getBalance().compareTo(plan.getPrice()) < 0) {
            throw ApiException.badRequest("Solde insuffisant.");
        }

        user.setBalance(user.getBalance().subtract(plan.getPrice()));
        userRepository.save(user);

        String ref = RefGenerator.generate("CRD");
        Transaction tx = new Transaction();
        tx.setOwner(user);
        tx.setKind(Transaction.Kind.CREDIT);
        tx.setLabel(plan.getLabel());
        tx.setMeta("À l'instant");
        tx.setAmount(plan.getPrice().negate());
        tx.setStatus(Transaction.Status.VALIDATED);
        tx.setRef(ref);
        transactionRepository.save(tx);

        return new BuyPlanResponse(ref, UserResponse.from(user), TransactionResponse.from(tx));
    }
}
