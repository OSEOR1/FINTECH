package com.easyexchange.backend.user;

import java.time.Year;
import java.util.concurrent.ThreadLocalRandom;

import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.easyexchange.backend.account.AccountRepository;
import com.easyexchange.backend.account.AccountService;
import com.easyexchange.backend.apikeys.ApiKeyRepository;
import com.easyexchange.backend.common.ApiException;
import com.easyexchange.backend.team.TeamMemberRepository;
import com.easyexchange.backend.user.dto.RegisterRequest;
import com.easyexchange.backend.user.dto.UpdateProfileRequest;
import com.easyexchange.backend.wallet.ContactRepository;
import com.easyexchange.backend.wallet.InvoiceRepository;
import com.easyexchange.backend.wallet.TransactionRepository;

@Service
public class UserService {

    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;
    private final ContactRepository contactRepository;
    private final TransactionRepository transactionRepository;
    private final InvoiceRepository invoiceRepository;
    private final TeamMemberRepository teamMemberRepository;
    private final ApiKeyRepository apiKeyRepository;
    private final AccountRepository accountRepository;
    private final AccountService accountService;

    public UserService(
            UserRepository userRepository,
            PasswordEncoder passwordEncoder,
            ContactRepository contactRepository,
            TransactionRepository transactionRepository,
            InvoiceRepository invoiceRepository,
            TeamMemberRepository teamMemberRepository,
            ApiKeyRepository apiKeyRepository,
            AccountRepository accountRepository,
            AccountService accountService) {
        this.userRepository = userRepository;
        this.passwordEncoder = passwordEncoder;
        this.contactRepository = contactRepository;
        this.transactionRepository = transactionRepository;
        this.invoiceRepository = invoiceRepository;
        this.teamMemberRepository = teamMemberRepository;
        this.apiKeyRepository = apiKeyRepository;
        this.accountRepository = accountRepository;
        this.accountService = accountService;
    }

    public User register(RegisterRequest request) {
        if (userRepository.existsByEmail(request.email())) {
            throw ApiException.badRequest("Un compte existe déjà avec cet email.");
        }
        if (userRepository.existsByPhone(request.phone())) {
            throw ApiException.badRequest("Un compte existe déjà avec ce numéro de téléphone.");
        }

        AccountType accountType = AccountType.fromWire(request.accountType());
        if (accountType == AccountType.BUSINESS && (request.companyName() == null || request.companyName().isBlank())) {
            throw ApiException.badRequest("Le nom de l'entreprise est requis pour un compte professionnel.");
        }

        User user = new User();
        user.setName(request.name());
        user.setEmail(request.email());
        user.setPhone(request.phone());
        user.setPassword(passwordEncoder.encode(request.password()));
        user.setAccountNumber(generateAccountNumber());
        user.setAccountType(accountType);
        user.setCompanyName(accountType == AccountType.BUSINESS ? request.companyName().trim() : null);
        User saved = userRepository.save(user);

        // Every user needs somewhere for money to sit from the first second.
        // The main account carries the same number as the user, so an
        // account number is still one thing rather than two.
        accountService.createMainAccount(saved, saved.getAccountNumber(), java.math.BigDecimal.ZERO);
        return saved;
    }

    private String generateAccountNumber() {
        String accountNumber;
        do {
            int suffix = ThreadLocalRandom.current().nextInt(0, 1_000_000);
            accountNumber = "EX-%d-%06d".formatted(Year.now().getValue(), suffix);
        } while (userRepository.existsByAccountNumber(accountNumber));
        return accountNumber;
    }

    public User getByEmail(String email) {
        return userRepository.findByEmail(email)
                .orElseThrow(() -> ApiException.badRequest("Utilisateur introuvable."));
    }

    public User authenticate(String email, String rawPassword) {
        User user = userRepository.findByEmail(email)
                .orElseThrow(() -> ApiException.badRequest("Identifiants invalides."));
        if (!passwordEncoder.matches(rawPassword, user.getPassword())) {
            throw ApiException.badRequest("Identifiants invalides.");
        }
        return user;
    }

    /** Re-checks a logged-in user's password — used before letting them
     * take an irreversible action (deleting their account). */
    public void verifyPassword(User user, String rawPassword) {
        if (rawPassword == null || !passwordEncoder.matches(rawPassword, user.getPassword())) {
            throw ApiException.badRequest("Mot de passe incorrect.");
        }
    }

    public User updateProfile(User user, UpdateProfileRequest request) {
        if (request.name() != null) {
            user.setName(request.name());
        }
        if (request.email() != null) {
            user.setEmail(request.email());
        }
        if (request.phone() != null) {
            user.setPhone(request.phone());
        }
        if (request.language() != null) {
            user.setLanguage(request.language());
        }
        return userRepository.save(user);
    }

    private static final java.util.Set<String> TOGGLEABLE_FIELDS = java.util.Set.of(
            "pin_enabled", "two_fa_enabled", "notifications_enabled");

    public User toggleSecurity(User user, String key) {
        if (!TOGGLEABLE_FIELDS.contains(key)) {
            throw ApiException.badRequest("Champ non modifiable.");
        }
        switch (key) {
            case "pin_enabled" -> user.setPinEnabled(!user.isPinEnabled());
            case "two_fa_enabled" -> user.setTwoFaEnabled(!user.isTwoFaEnabled());
            case "notifications_enabled" -> user.setNotificationsEnabled(!user.isNotificationsEnabled());
            default -> throw ApiException.badRequest("Champ non modifiable.");
        }
        return userRepository.save(user);
    }

    /** Irreversible: wipes every row this account owns (contacts,
     * transactions, invoices, team, API keys, accounts) before removing the account
     * itself — there's no FK cascade at the DB level, so it's done here.
     * Callers must verify the password themselves first. */
    @Transactional
    public void deleteAccount(User user) {
        contactRepository.deleteByOwner(user);
        transactionRepository.deleteByOwner(user);
        invoiceRepository.deleteByOwner(user);
        teamMemberRepository.deleteByOwner(user);
        apiKeyRepository.deleteByOwner(user);
        accountRepository.deleteByOwner(user);
        userRepository.delete(user);
    }
}
