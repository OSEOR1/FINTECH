package com.easyexchange.backend.account;

import java.math.BigDecimal;
import java.time.Year;
import java.util.List;
import java.util.concurrent.ThreadLocalRandom;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.easyexchange.backend.account.dto.AccountCreateRequest;
import com.easyexchange.backend.account.dto.AccountResponse;
import com.easyexchange.backend.account.dto.AccountUpdateRequest;
import com.easyexchange.backend.account.dto.MoveRequest;
import com.easyexchange.backend.account.dto.MoveResponse;
import com.easyexchange.backend.common.ApiException;
import com.easyexchange.backend.common.Money;
import com.easyexchange.backend.common.RefGenerator;
import com.easyexchange.backend.user.AccountType;
import com.easyexchange.backend.user.User;
import com.easyexchange.backend.wallet.Transaction;
import com.easyexchange.backend.wallet.TransactionRepository;

@Service
public class AccountService {

    private final AccountRepository accountRepository;
    private final TransactionRepository transactionRepository;

    /**
     * Caps are configuration rather than constants because the right number
     * is a product decision that will change, and because a business plainly
     * needs more headroom than an individual.
     */
    @Value("${app.accounts.max-sub-personal:1}")
    private int maxSubPersonal;

    @Value("${app.accounts.max-sub-business:5}")
    private int maxSubBusiness;

    @Value("${app.accounts.max-jars:10}")
    private int maxJars;

    public AccountService(AccountRepository accountRepository, TransactionRepository transactionRepository) {
        this.accountRepository = accountRepository;
        this.transactionRepository = transactionRepository;
    }

    // --- Lookups -------------------------------------------------------------

    public List<Account> listActive(User user) {
        return accountRepository.findByOwnerAndArchivedFalseOrderByKindAscIdAsc(user);
    }

    public List<AccountResponse> listActiveResponses(User user) {
        return listActive(user).stream().map(AccountResponse::from).toList();
    }

    /**
     * The account a request targets when it doesn't say. Self-heals: a user
     * created before accounts existed and somehow missed the backfill gets
     * their MAIN account here rather than a 500.
     */
    @Transactional
    public Account primaryAccount(User user) {
        return accountRepository.findByOwnerAndKind(user, AccountKind.MAIN)
                .orElseGet(() -> createMainAccount(user, user.getAccountNumber(), BigDecimal.ZERO));
    }

    public Account ownedAccount(User user, Long accountId) {
        return accountRepository.findByIdAndOwner(accountId, user)
                .orElseThrow(() -> ApiException.notFound("Compte introuvable."));
    }

    /** The sum a user actually owns, across every pocket. */
    public BigDecimal totalBalance(User user) {
        return listActive(user).stream()
                .map(Account::getBalance)
                .reduce(BigDecimal.ZERO, BigDecimal::add);
    }

    // --- Creation ------------------------------------------------------------

    @Transactional
    public Account createMainAccount(User user, String accountNumber, BigDecimal openingBalance) {
        Account account = new Account();
        account.setOwner(user);
        account.setKind(AccountKind.MAIN);
        account.setLabel("Compte principal");
        account.setAccountNumber(accountNumber == null || accountNumber.isBlank()
                ? generateAccountNumber()
                : accountNumber);
        account.setBalance(openingBalance == null ? BigDecimal.ZERO : openingBalance);
        account.setColorKey("brand");
        account.setIconKey("wallet");
        return accountRepository.save(account);
    }

    @Transactional
    public AccountResponse create(User user, AccountCreateRequest request) {
        AccountKind kind = AccountKind.fromCreatableWire(request.kind());
        String label = request.label() == null ? "" : request.label().trim();
        if (label.isEmpty()) {
            throw ApiException.badRequest("Le nom est requis.");
        }

        enforceCap(user, kind);

        Account account = new Account();
        account.setOwner(user);
        account.setKind(kind);
        account.setLabel(label);
        account.setBalance(BigDecimal.ZERO);
        account.setColorKey(blankTo(request.colorKey(), kind == AccountKind.JAR ? "emerald" : "indigo"));
        account.setIconKey(blankTo(request.iconKey(), kind == AccountKind.JAR ? "savings" : "wallet"));

        // Only an addressable account gets a number; a jar deliberately has
        // none, which is what stops anything outside the app paying into it.
        if (kind.isAddressable()) {
            account.setAccountNumber(generateAccountNumber());
        }

        if (request.targetAmount() != null && !request.targetAmount().isBlank()) {
            if (kind != AccountKind.JAR) {
                throw ApiException.badRequest("Un objectif ne s'applique qu'à une caisse.");
            }
            account.setTargetAmount(parsePositive(request.targetAmount(), "Objectif invalide."));
        }

        return AccountResponse.from(accountRepository.save(account));
    }

    private void enforceCap(User user, AccountKind kind) {
        long existing = accountRepository.countByOwnerAndKindAndArchivedFalse(user, kind);
        if (kind == AccountKind.JAR) {
            if (existing >= maxJars) {
                throw ApiException.badRequest("Vous avez atteint la limite de %d caisses.".formatted(maxJars));
            }
            return;
        }
        int max = user.getAccountType() == AccountType.BUSINESS ? maxSubBusiness : maxSubPersonal;
        if (existing >= max) {
            throw ApiException.badRequest(max == 1
                    ? "Vous ne pouvez ouvrir qu'un seul compte secondaire."
                    : "Vous avez atteint la limite de %d comptes secondaires.".formatted(max));
        }
    }

    // --- Mutation ------------------------------------------------------------

    @Transactional
    public AccountResponse update(User user, Long accountId, AccountUpdateRequest request) {
        Account account = ownedAccount(user, accountId);
        if (request.label() != null && !request.label().isBlank()) {
            account.setLabel(request.label().trim());
        }
        if (request.colorKey() != null && !request.colorKey().isBlank()) {
            account.setColorKey(request.colorKey().trim());
        }
        if (request.iconKey() != null && !request.iconKey().isBlank()) {
            account.setIconKey(request.iconKey().trim());
        }
        if (request.targetAmount() != null) {
            if (request.targetAmount().isBlank()) {
                account.setTargetAmount(null);
            } else if (!account.isJar()) {
                throw ApiException.badRequest("Un objectif ne s'applique qu'à une caisse.");
            } else {
                account.setTargetAmount(parsePositive(request.targetAmount(), "Objectif invalide."));
            }
        }
        return AccountResponse.from(accountRepository.save(account));
    }

    /**
     * Closes an account, sweeping whatever is left back to MAIN first.
     *
     * <p>The sweep is the whole point: there must be no path where closing
     * something strands money on an unreachable row.
     */
    @Transactional
    public List<AccountResponse> close(User user, Long accountId) {
        Account account = ownedAccount(user, accountId);
        if (account.isMain()) {
            throw ApiException.badRequest("Le compte principal ne peut pas être clôturé.");
        }
        if (account.isArchived()) {
            throw ApiException.badRequest("Ce compte est déjà clôturé.");
        }

        Account main = primaryAccount(user);
        if (account.getBalance().signum() > 0) {
            moveInternal(user, account, main, account.getBalance(),
                    "Clôture de " + account.getLabel());
        }

        account.setArchived(true);
        accountRepository.save(account);
        return listActiveResponses(user);
    }

    @Transactional
    public MoveResponse move(User user, MoveRequest request) {
        if (request.fromAccountId().equals(request.toAccountId())) {
            throw ApiException.badRequest("Choisissez deux comptes différents.");
        }
        Account from = ownedAccount(user, request.fromAccountId());
        Account to = ownedAccount(user, request.toAccountId());
        if (from.isArchived() || to.isArchived()) {
            throw ApiException.badRequest("Ce compte est clôturé.");
        }
        BigDecimal amount = parsePositive(request.amount(), "Montant invalide.");

        String ref = moveInternal(user, from, to, amount,
                "%s → %s".formatted(from.getLabel(), to.getLabel()));
        return new MoveResponse(ref, listActiveResponses(user));
    }

    /**
     * The one place money moves between two accounts of the same person.
     *
     * <p>Written as a matched pair of rows — one out, one in — under
     * {@link Transaction.Kind#MOVE}, which the wallet history filters out by
     * default. It is not income and not spending; it is the same money in a
     * different pocket, and letting it show up as either would make every
     * total in the app wrong.
     */
    @Transactional
    public String moveInternal(User user, Account from, Account to, BigDecimal amount, String label) {
        if (from.getBalance().compareTo(amount) < 0) {
            throw ApiException.badRequest("Solde insuffisant sur « %s ».".formatted(from.getLabel()));
        }

        from.setBalance(from.getBalance().subtract(amount));
        to.setBalance(to.getBalance().add(amount));
        accountRepository.save(from);
        accountRepository.save(to);

        String ref = RefGenerator.generate("MOV");
        transactionRepository.save(
                ledgerRow(user, from, to, Transaction.Kind.MOVE, label, amount.negate(), ref));
        transactionRepository.save(
                ledgerRow(user, to, from, Transaction.Kind.MOVE, label, amount, ref + "-IN"));
        return ref;
    }

    private Transaction ledgerRow(
            User user, Account account, Account counter, Transaction.Kind kind,
            String label, BigDecimal amount, String ref) {
        Transaction tx = new Transaction();
        tx.setOwner(user);
        tx.setAccount(account);
        tx.setCounterAccount(counter);
        tx.setKind(kind);
        tx.setLabel(label);
        tx.setAmount(amount);
        tx.setStatus(Transaction.Status.VALIDATED);
        tx.setRef(ref);
        return tx;
    }

    // --- Helpers -------------------------------------------------------------

    private static String blankTo(String value, String fallback) {
        return value == null || value.isBlank() ? fallback : value.trim();
    }

    private static BigDecimal parsePositive(String raw, String message) {
        if (raw == null || raw.isBlank()) {
            throw ApiException.badRequest(message);
        }
        BigDecimal value;
        try {
            value = new BigDecimal(raw.trim());
        } catch (NumberFormatException e) {
            throw ApiException.badRequest(message);
        }
        if (value.signum() <= 0) {
            throw ApiException.badRequest(message);
        }
        return value;
    }

    private String generateAccountNumber() {
        String accountNumber;
        do {
            int suffix = ThreadLocalRandom.current().nextInt(0, 1_000_000);
            accountNumber = "EX-%d-%06d".formatted(Year.now().getValue(), suffix);
        } while (accountRepository.existsByAccountNumber(accountNumber));
        return accountNumber;
    }

    /** Formats a balance for a message — kept here so callers don't reach for Money directly. */
    public static String display(BigDecimal amount) {
        return Money.format(amount);
    }
}
