package com.easyexchange.backend.auth;

import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.easyexchange.backend.account.AccountService;
import com.easyexchange.backend.common.ApiException;
import com.easyexchange.backend.security.JwtService;
import com.easyexchange.backend.security.PinService;
import com.easyexchange.backend.user.User;
import com.easyexchange.backend.user.UserService;
import com.easyexchange.backend.user.dto.AccessTokenResponse;
import com.easyexchange.backend.user.dto.DeleteAccountRequest;
import com.easyexchange.backend.user.dto.LoginRequest;
import com.easyexchange.backend.user.dto.RegisterRequest;
import com.easyexchange.backend.user.dto.SetPinRequest;
import com.easyexchange.backend.user.dto.ToggleSecurityRequest;
import com.easyexchange.backend.user.dto.TokenPairResponse;
import com.easyexchange.backend.user.dto.TokenRefreshRequest;
import com.easyexchange.backend.user.dto.UpdateProfileRequest;
import com.easyexchange.backend.user.dto.UserResponse;

import jakarta.validation.Valid;

@RestController
@RequestMapping("/api/auth")
public class AuthController {

    private final UserService userService;
    private final JwtService jwtService;
    private final AccountService accountService;
    private final PinService pinService;

    public AuthController(
            UserService userService,
            JwtService jwtService,
            AccountService accountService,
            PinService pinService) {
        this.userService = userService;
        this.jwtService = jwtService;
        this.accountService = accountService;
        this.pinService = pinService;
    }

    /**
     * The balance is no longer a column on the user — it is the sum of their
     * accounts — so every response that carries one has to go through here.
     */
    private UserResponse present(User user) {
        return UserResponse.from(user, accountService.totalBalance(user));
    }

    @PostMapping("/register/")
    @ResponseStatus(HttpStatus.CREATED)
    @Transactional
    public RegisterResponse register(@Valid @RequestBody RegisterRequest request) {
        User user = userService.register(request);
        return new RegisterResponse(
                present(user), jwtService.generateAccessToken(user), jwtService.generateRefreshToken(user));
    }

    @PostMapping("/token/")
    public TokenPairResponse login(@Valid @RequestBody LoginRequest request) {
        User user = userService.authenticate(request.email(), request.password());
        return new TokenPairResponse(jwtService.generateAccessToken(user), jwtService.generateRefreshToken(user));
    }

    @PostMapping("/token/refresh/")
    public AccessTokenResponse refresh(@Valid @RequestBody TokenRefreshRequest request) {
        String token = request.refresh();
        if (!jwtService.isValid(token) || !jwtService.isRefreshToken(token)) {
            throw new ApiException(HttpStatus.UNAUTHORIZED, "Token invalide ou expiré.");
        }
        User user = userService.getByEmail(jwtService.extractSubject(token));
        return new AccessTokenResponse(jwtService.generateAccessToken(user));
    }

    @GetMapping("/me/")
    public UserResponse me(@AuthenticationPrincipal User user) {
        return present(user);
    }

    @PatchMapping("/me/")
    public UserResponse updateMe(@AuthenticationPrincipal User user, @RequestBody UpdateProfileRequest request) {
        return present(userService.updateProfile(user, request));
    }

    @PostMapping("/toggle-security/")
    public UserResponse toggleSecurity(@AuthenticationPrincipal User user, @RequestBody ToggleSecurityRequest request) {
        return present(userService.toggleSecurity(user, request.key()));
    }

    @DeleteMapping("/me/")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void deleteMe(@AuthenticationPrincipal User user, @Valid @RequestBody DeleteAccountRequest request) {
        userService.verifyPassword(user, request.password());
        userService.deleteAccount(user);
    }

    /**
     * Sets or changes the transaction PIN.
     *
     * <p>Guarded by the account password, because the PIN is what authorises
     * payments — letting a stolen session silently replace it would make it
     * worthless.
     */
    @PostMapping("/pin/")
    public PinStatusResponse setPin(@AuthenticationPrincipal User user, @Valid @RequestBody SetPinRequest request) {
        userService.verifyPassword(user, request.password());
        pinService.setPin(user, request.pin());
        return new PinStatusResponse(true, user.isPinEnabled());
    }

    /** Lets the client know whether to prompt for a PIN or to offer to set one. */
    @GetMapping("/pin/")
    public PinStatusResponse pinStatus(@AuthenticationPrincipal User user) {
        return new PinStatusResponse(pinService.hasPin(user), user.isPinEnabled());
    }

    public record PinStatusResponse(boolean pinSet, boolean pinEnabled) {
    }

    public record RegisterResponse(UserResponse user, String access, String refresh) {
    }
}
