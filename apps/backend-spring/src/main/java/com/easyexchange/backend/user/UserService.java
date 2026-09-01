package com.easyexchange.backend.user;

import java.time.Year;
import java.util.concurrent.ThreadLocalRandom;

import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

import com.easyexchange.backend.common.ApiException;
import com.easyexchange.backend.user.dto.RegisterRequest;
import com.easyexchange.backend.user.dto.UpdateProfileRequest;

@Service
public class UserService {

    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;

    public UserService(UserRepository userRepository, PasswordEncoder passwordEncoder) {
        this.userRepository = userRepository;
        this.passwordEncoder = passwordEncoder;
    }

    public User register(RegisterRequest request) {
        if (userRepository.existsByEmail(request.email())) {
            throw ApiException.badRequest("Un compte existe déjà avec cet email.");
        }
        if (userRepository.existsByPhone(request.phone())) {
            throw ApiException.badRequest("Un compte existe déjà avec ce numéro de téléphone.");
        }

        User user = new User();
        user.setName(request.name());
        user.setEmail(request.email());
        user.setPhone(request.phone());
        user.setPassword(passwordEncoder.encode(request.password()));
        user.setAccountNumber(generateAccountNumber());
        return userRepository.save(user);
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
}
