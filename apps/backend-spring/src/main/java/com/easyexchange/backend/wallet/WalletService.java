package com.easyexchange.backend.wallet;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.format.DateTimeParseException;
import java.util.Optional;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.easyexchange.backend.account.Account;
import com.easyexchange.backend.account.AccountRepository;
import com.easyexchange.backend.account.AccountService;
import com.easyexchange.backend.common.ApiException;
import com.easyexchange.backend.common.Money;
import com.easyexchange.backend.common.RefGenerator;
import com.easyexchange.backend.security.PinService;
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

    /**
     * Africa/Lome is UTC+0 year-round, but naming the zone makes the daily
     * cap mean "the user's day" rather than "the server's day" if this ever
     * runs somewhere else.
     */
    private static final ZoneId ZONE = ZoneId.of("Africa/Lome");

    /**
     * The sentinel that means "take it out of the easyExchange balance".
     * Anything else names a funding source outside the wallet.
     */
    public static final String WALLET_BALANCE_METHOD = "Solde easyExchange";

    /** Prefix the client uses when paying out of a jar: "Caisse — Loyer". */
    public static final String JAR_METHOD_PREFIX = "Caisse — ";

    private final UserRepository userRepository;
    private final AccountRepository accountRepository;
    private final AccountService accountService;
    private final ContactRepository contactRepository;
    private final TransactionRepository transactionRepository;
    private final InvoiceRepository invoiceRepository;
    private final CreditPlanRepository creditPlanRepository;
    private final LimitPolicy limits;
    private final PinService pinService;

    public WalletService(
            UserRepository userRepository,
            AccountRepository accountRepository,
            AccountService accountService,
            ContactRepository contactRepository,
            TransactionRepository transactionRepository,
            InvoiceRepository invoiceRepository,
            CreditPlanRepository creditPlanRepository,
            LimitPolicy limits,
            PinService pinService) {
        this.userRepository = userRepository;
        this.accountRepository = accountRepository;
        this.accountService = accountService;
        this.contactRepository = contactRepository;
        this.transactionRepository = transactionRepository;
        this.invoiceRepository = invoiceRepository;
        this.creditPlanRepository = creditPlanRepository;
        this.limits = limits;
        this.pinService = pinService;
    }

    // --- Shared plumbing -----------------------------------------------------

    private static Instant startOfToday() {
        return LocalDate.now(ZONE).atStartOfDay(ZONE).toInstant();
    }

    private BigDecimal parseAmount(String raw, String errorMessage) {
        if (raw == null || raw.isBlank()) {
            throw ApiException.badRequest(errorMessage);
        }
        BigDecimal amount;
        try {
            amount = new BigDecimal(raw.trim());
        } catch (NumberFormatException e) {
            throw ApiException.badRequest(errorMessage);
        }
        if (amount.signum() <= 0) {
            throw ApiException.badRequest(errorMessage);
        }
        return amount;
    }

    private void checkOutboundCap(User user, BigDecimal total) {
        BigDecimal cap = limits.dailyOutboundCap(user);
        BigDecimal today = transactionRepository.sumOutboundSince(user, startOfToday());
        if (limits.wouldExceed(cap, today, total)) {
            throw ApiException.badRequest(
                    "Plafond journalier atteint. Il vous reste %s FCFA aujourd'hui."
                            .formatted(Money.format(limits.remaining(cap, today))));
        }
    }

    private void checkInboundCap(User user, BigDecimal amount) {
        BigDecimal cap = limits.dailyInboundCap(user);
        BigDecimal today = transactionRepository.sumInboundSince(user, startOfToday());
        if (limits.wouldExceed(cap, today, amount)) {
            throw ApiException.badRequest(
                    "Plafond de dépôt journalier atteint. Il vous reste %s FCFA aujourd'hui."
                            .formatted(Money.format(limits.remaining(cap, today))));
        }
    }

    private void debit(Account account, BigDecimal amount) {
        if (account.getBalance().compareTo(amount) < 0) {
            throw ApiException.badRequest("Solde insuffisant.");
        }
        account.setBalance(account.getBalance().subtract(amount));
        accountRepository.save(account);
    }

    private void credit(Account account, BigDecimal amount) {
        account.setBalance(account.getBalance().add(amount));
        accountRepository.save(account);
    }

    private Transaction row(
            User owner, Account account, Transaction.Kind kind, String label,
            String meta, BigDecimal amount, Transaction.Status status, String ref) {
        Transaction tx = new Transaction();
        tx.setOwner(owner);
        tx.setAccount(account);
        tx.setKind(kind);
        tx.setLabel(label);
        // Never a relative time — the client formats createdAt.
        tx.setMeta(meta == null ? "" : meta);
        tx.setAmount(amount);
        tx.setStatus(status);
        tx.setRef(ref);
        return transactionRepository.save(tx);
    }

    /**
     * Records a fee as its own ledger row.
     *
     * <p>Fees used to be subtracted from the balance and left out of the
     * ledger entirely, so the sum of a user's transactions never equalled
     * their balance — off by exactly the fees they had paid. Every fee now
     * appears, which is what makes a statement reconcile.
     */
    private void chargeFee(User owner, Account account, BigDecimal fee, String label, String parentRef) {
        if (fee == null || fee.signum() <= 0) {
            return;
        }
        debit(account, fee);
        row(owner, account, Transaction.Kind.FEE, label, "Réf. " + parentRef,
                fee.negate(), Transaction.Status.VALIDATED, parentRef + "-FEE");
    }

    private UserResponse userResponse(User user) {
        return UserResponse.from(user, accountService.totalBalance(user));
    }

    // --- Recharge ------------------------------------------------------------

    @Transactional
    public RechargeResponse recharge(User user, Account account, RechargeRequest request) {
        String method = request.method() == null ? "" : request.method().trim();
        BigDecimal amount = parseAmount(request.amount(), "Montant ou méthode invalide.");
        if (method.isEmpty()) {
            throw ApiException.badRequest("Montant ou méthode invalide.");
        }
        if (account.isJar()) {
            throw ApiException.badRequest("Rechargez un compte, puis alimentez votre caisse depuis celui-ci.");
        }
        pinService.requirePin(user, request.pin());
        // A recharge is a deposit from outside, so it is bounded by the KYC
        // tier the user was already being shown on the KYC screen. Without
        // this the endpoint mints money.
        checkInboundCap(user, amount);

        credit(account, amount);

        String prefix = method.length() >= 3 ? method.substring(0, 3).toUpperCase() : method.toUpperCase();
        String ref = RefGenerator.generate(prefix);
        Transaction tx = row(user, account, Transaction.Kind.RECHARGE, "Recharge " + method,
                method, amount, Transaction.Status.VALIDATED, ref);

        return new RechargeResponse(ref, userResponse(user), TransactionResponse.from(tx));
    }

    // --- Withdraw ------------------------------------------------------------

    @Transactional
    public WithdrawResponse withdraw(User user, Account account, WithdrawRequest request) {
        String method = request.method() == null ? "" : request.method().trim();
        BigDecimal amount = parseAmount(request.amount(), "Montant ou méthode invalide.");
        if (method.isEmpty()) {
            throw ApiException.badRequest("Montant ou méthode invalide.");
        }

        pinService.requirePin(user, request.pin());

        BigDecimal fee = LimitPolicy.WITHDRAWAL_FEE;
        BigDecimal total = amount.add(fee);
        if (account.getBalance().compareTo(total) < 0) {
            throw ApiException.badRequest("Solde insuffisant.");
        }
        checkOutboundCap(user, total);

        String ref = RefGenerator.generate("WDR");
        debit(account, amount);
        Transaction tx = row(user, account, Transaction.Kind.WITHDRAWAL, "Retrait vers " + method,
                method, amount.negate(), Transaction.Status.VALIDATED, ref);
        chargeFee(user, account, fee, "Frais de retrait", ref);

        return new WithdrawResponse(
                ref, Money.format(total), userResponse(user), TransactionResponse.from(tx));
    }

    // --- Transfer ------------------------------------------------------------

    /**
     * Sends money to someone else.
     *
     * <p>When the destination phone belongs to an easyExchange user, their
     * main account is credited and they get a {@code TRANSFER_IN} row. That
     * did not used to happen: the sender was debited, a contact was created,
     * one outbound row was written, and the money simply left the system —
     * {@code TRANSFER_IN} was declared in the enum and produced by nothing.
     */
    @Transactional
    public TransferResponse transfer(User user, Account account, TransferRequest request) {
        String phone = request.phone() == null ? "" : request.phone().trim();
        String name = request.name() == null ? "" : request.name().trim();
        String motif = request.motif() == null ? "" : request.motif().trim();
        BigDecimal amount = parseAmount(request.amount(), "Destinataire ou montant invalide.");
        if (phone.isEmpty()) {
            throw ApiException.badRequest("Destinataire ou montant invalide.");
        }

        pinService.requirePin(user, request.pin());

        BigDecimal fee = LimitPolicy.TRANSFER_FEE;
        BigDecimal total = amount.add(fee);
        if (account.getBalance().compareTo(total) < 0) {
            throw ApiException.badRequest("Solde insuffisant.");
        }
        checkOutboundCap(user, total);

        Optional<User> recipient = userRepository.findByPhone(phone)
                .filter(other -> !other.getId().equals(user.getId()));
        if (recipient.isEmpty() && phone.equals(user.getPhone())) {
            throw ApiException.badRequest("Vous ne pouvez pas vous envoyer de l'argent à vous-même.");
        }

        Contact contact = contactRepository.findByOwnerAndPhone(user, phone)
                .orElseGet(() -> contactRepository.save(
                        new Contact(user, name.isEmpty() ? phone : name, phone, "Nouveau contact")));

        String ref = RefGenerator.generate("TRF");
        debit(account, amount);
        Transaction tx = row(user, account, Transaction.Kind.TRANSFER_OUT,
                "Transfert vers " + contact.getName(), motif, amount.negate(),
                Transaction.Status.VALIDATED, ref);
        chargeFee(user, account, fee, "Frais de transfert", ref);

        // Internal transfer: the other side is a real account, so credit it.
        recipient.ifPresent(other -> {
            Account theirs = accountService.primaryAccount(other);
            credit(theirs, amount);
            Transaction inbound = new Transaction();
            inbound.setOwner(other);
            inbound.setAccount(theirs);
            inbound.setCounterAccount(account);
            inbound.setKind(Transaction.Kind.TRANSFER_IN);
            inbound.setLabel("Reçu de " + user.getName());
            inbound.setMeta(motif);
            inbound.setAmount(amount);
            inbound.setStatus(Transaction.Status.VALIDATED);
            inbound.setRef(ref + "-IN");
            transactionRepository.save(inbound);
            tx.setCounterAccount(theirs);
            transactionRepository.save(tx);
        });

        return new TransferResponse(
                ref, Money.format(total), ContactResponse.from(contact),
                userResponse(user), TransactionResponse.from(tx));
    }

    // --- Invoices ------------------------------------------------------------

    /**
     * Settles a bill.
     *
     * <p>Two genuinely different things can happen here, and conflating them
     * was the worst defect in the old implementation:
     *
     * <ul>
     * <li><b>Paid from a balance</b> — the wallet, or a jar. Money moves, and
     * the ledger records a debit that really happened.</li>
     * <li><b>Settled outside easyExchange</b> — the user paid by card at the
     * counter and is telling us so. No money moves through us, so the ledger
     * row is written for <b>zero</b> and flagged. Previously this wrote a
     * full negative amount for a debit that never occurred, which meant the
     * transaction history stopped agreeing with the balance and any invoice
     * could be cleared for free.</li>
     * </ul>
     */
    @Transactional
    public PayInvoiceResponse payInvoice(
            User user, Account activeAccount, Long invoiceId, String method, String pin) {
        Invoice invoice = invoiceRepository.findByIdAndOwner(invoiceId, user)
                .orElseThrow(() -> ApiException.notFound("Facture introuvable."));
        if (invoice.getStatus() == Invoice.Status.PAID) {
            throw ApiException.badRequest("Facture déjà payée.");
        }
        if (invoice.getDirection() == Invoice.Direction.RECEIVABLE) {
            throw ApiException.badRequest(
                    "Cette facture est à encaisser, pas à payer. Marquez-la comme encaissée.");
        }

        String paymentMethod = (method == null || method.isBlank()) ? WALLET_BALANCE_METHOD : method.trim();
        Account source = resolveFundingAccount(user, activeAccount, paymentMethod);

        String ref = RefGenerator.generate(refPrefix(invoice.getProvider()));
        Transaction tx;

        if (source != null) {
            // Only a real debit needs the PIN: telling us you already paid a
            // bill by card at the counter moves none of our money.
            pinService.requirePin(user, pin);
            if (source.getBalance().compareTo(invoice.getAmount()) < 0) {
                throw ApiException.badRequest("Solde insuffisant sur « %s ».".formatted(source.getLabel()));
            }
            checkOutboundCap(user, invoice.getAmount());
            debit(source, invoice.getAmount());
            tx = row(user, source, Transaction.Kind.BILL, invoice.getLabel(),
                    source.isJar() ? "Payé depuis « %s »".formatted(source.getLabel()) : paymentMethod,
                    invoice.getAmount().negate(), Transaction.Status.PAID, ref);
            invoice.setSettledExternally(false);
        } else {
            // Nothing moved through us. Record it as a zero-value marker so
            // the bill has a receipt without the ledger claiming a debit.
            tx = row(user, activeAccount, Transaction.Kind.BILL, invoice.getLabel(),
                    "Réglée hors easyExchange · " + paymentMethod,
                    BigDecimal.ZERO, Transaction.Status.PAID, ref);
            invoice.setSettledExternally(true);
        }

        invoice.setStatus(Invoice.Status.PAID);
        invoice.setPaidAt(Instant.now());
        invoice.setPaidMethod(paymentMethod);
        invoice.setPaidRef(ref);
        invoiceRepository.save(invoice);

        scheduleNextOccurrence(invoice);

        return new PayInvoiceResponse(
                ref, InvoiceResponse.from(invoice), userResponse(user), TransactionResponse.from(tx));
    }

    /**
     * Which balance a payment method draws on, or {@code null} when the
     * method is external and no balance of ours is involved.
     */
    private Account resolveFundingAccount(User user, Account activeAccount, String method) {
        if (WALLET_BALANCE_METHOD.equalsIgnoreCase(method)) {
            return activeAccount.isJar() ? accountService.primaryAccount(user) : activeAccount;
        }
        if (method.startsWith(JAR_METHOD_PREFIX)) {
            String label = method.substring(JAR_METHOD_PREFIX.length()).trim();
            return accountService.listActive(user).stream()
                    .filter(Account::isJar)
                    .filter(a -> a.getLabel().equalsIgnoreCase(label))
                    .findFirst()
                    .orElseThrow(() -> ApiException.badRequest("Caisse « %s » introuvable.".formatted(label)));
        }
        return null;
    }

    /** A paid recurring bill immediately queues the next one. */
    private void scheduleNextOccurrence(Invoice paid) {
        if (paid.getRecurrence() == null || paid.getRecurrence() == Invoice.Recurrence.NONE) {
            return;
        }
        LocalDate base = paid.getDueOn() == null ? LocalDate.now(ZONE) : paid.getDueOn();
        LocalDate next = paid.getRecurrence().next(base);
        if (next == null) {
            return;
        }

        Invoice copy = new Invoice();
        copy.setOwner(paid.getOwner());
        copy.setAccount(paid.getAccount());
        copy.setProvider(paid.getProvider());
        copy.setCategory(paid.getCategory());
        copy.setLabel(paid.getLabel());
        copy.setAmount(paid.getAmount());
        copy.setDueOn(next);
        copy.setStatus(Invoice.Status.DUE);
        copy.setDirection(paid.getDirection());
        copy.setRecurrence(paid.getRecurrence());
        copy.setRecurredFromId(paid.getId());
        copy.setColorKey(paid.getColorKey());
        copy.setRef(RefGenerator.generate(refPrefix(paid.getProvider())));
        invoiceRepository.save(copy);
    }

    private static final String[] INVOICE_COLOR_KEYS = { "brand", "rose", "cyan", "indigo", "amber", "emerald", "sky" };

    private static String refPrefix(String provider) {
        String cleaned = provider == null ? "" : provider.trim();
        if (cleaned.isEmpty()) {
            return "INV";
        }
        String prefix = cleaned.length() >= 4 ? cleaned.substring(0, 4) : cleaned;
        return prefix.toUpperCase();
    }

    /**
     * There's no biller API to pull bills from — the user is the one who
     * knows they owe CEET/YAS/whoever, so they log it here themselves, then
     * pay it through whichever method they like. A business can also log a
     * bill in the other direction, to be collected rather than paid.
     */
    @Transactional
    public InvoiceResponse createInvoice(User user, Account account, InvoiceCreateRequest request) {
        BigDecimal amount = parseAmount(request.amount(), "Montant invalide.");
        String provider = request.provider() == null ? "" : request.provider().trim();
        String category = request.category() == null ? "" : request.category().trim();
        if (provider.isEmpty()) {
            throw ApiException.badRequest("Le fournisseur est requis.");
        }
        if (category.isEmpty()) {
            throw ApiException.badRequest("La catégorie est requise.");
        }
        String label = (request.label() == null || request.label().isBlank())
                ? "Facture " + provider + " — " + category
                : request.label().trim();

        Invoice invoice = new Invoice();
        invoice.setOwner(user);
        invoice.setAccount(account);
        invoice.setProvider(provider);
        invoice.setCategory(category);
        invoice.setLabel(label);
        invoice.setAmount(amount);
        invoice.setDueOn(parseDueDate(request.dueDate()));
        invoice.setStatus(Invoice.Status.DUE);
        invoice.setDirection(Invoice.Direction.fromWire(request.direction()));
        invoice.setRecurrence(Invoice.Recurrence.fromWire(request.recurrence()));
        invoice.setColorKey(INVOICE_COLOR_KEYS[
                Math.floorMod(provider.toLowerCase().hashCode(), INVOICE_COLOR_KEYS.length)]);
        invoice.setRef(RefGenerator.generate(refPrefix(provider)));

        return InvoiceResponse.from(invoiceRepository.save(invoice));
    }

    /** Lets a user fix an invoice they mistyped, instead of living with it forever. */
    @Transactional
    public InvoiceResponse updateInvoice(User user, Long invoiceId, InvoiceCreateRequest request) {
        Invoice invoice = invoiceRepository.findByIdAndOwner(invoiceId, user)
                .orElseThrow(() -> ApiException.notFound("Facture introuvable."));
        if (invoice.getStatus() == Invoice.Status.PAID) {
            throw ApiException.badRequest("Une facture payée ne peut plus être modifiée.");
        }
        if (request.provider() != null && !request.provider().isBlank()) {
            invoice.setProvider(request.provider().trim());
        }
        if (request.category() != null && !request.category().isBlank()) {
            invoice.setCategory(request.category().trim());
        }
        if (request.label() != null && !request.label().isBlank()) {
            invoice.setLabel(request.label().trim());
        }
        if (request.amount() != null && !request.amount().isBlank()) {
            invoice.setAmount(parseAmount(request.amount(), "Montant invalide."));
        }
        if (request.dueDate() != null && !request.dueDate().isBlank()) {
            invoice.setDueOn(parseDueDate(request.dueDate()));
        }
        if (request.recurrence() != null) {
            invoice.setRecurrence(Invoice.Recurrence.fromWire(request.recurrence()));
        }
        return InvoiceResponse.from(invoiceRepository.save(invoice));
    }

    @Transactional
    public void deleteInvoice(User user, Long invoiceId) {
        Invoice invoice = invoiceRepository.findByIdAndOwner(invoiceId, user)
                .orElseThrow(() -> ApiException.notFound("Facture introuvable."));
        if (invoice.getStatus() == Invoice.Status.PAID) {
            throw ApiException.badRequest("Une facture payée reste à l'historique.");
        }
        invoiceRepository.delete(invoice);
    }

    private LocalDate parseDueDate(String raw) {
        if (raw == null || raw.isBlank()) {
            throw ApiException.badRequest("L'échéance est requise.");
        }
        try {
            return LocalDate.parse(raw.trim());
        } catch (DateTimeParseException e) {
            throw ApiException.badRequest("L'échéance doit être au format AAAA-MM-JJ.");
        }
    }

    // --- Credit plans --------------------------------------------------------

    @Transactional
    public BuyPlanResponse buyPlan(User user, Account account, Long planId, String pin) {
        CreditPlan plan = creditPlanRepository.findById(planId)
                .orElseThrow(() -> ApiException.notFound("Forfait introuvable."));
        pinService.requirePin(user, pin);
        if (account.getBalance().compareTo(plan.getPrice()) < 0) {
            throw ApiException.badRequest("Solde insuffisant.");
        }
        checkOutboundCap(user, plan.getPrice());

        String ref = RefGenerator.generate("CRD");
        debit(account, plan.getPrice());
        Transaction tx = row(user, account, Transaction.Kind.CREDIT, plan.getLabel(),
                plan.getDetail(), plan.getPrice().negate(), Transaction.Status.VALIDATED, ref);

        return new BuyPlanResponse(ref, userResponse(user), TransactionResponse.from(tx));
    }
}
