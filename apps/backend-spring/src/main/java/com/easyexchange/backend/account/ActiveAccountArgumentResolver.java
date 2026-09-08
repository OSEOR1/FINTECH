package com.easyexchange.backend.account;

import org.springframework.core.MethodParameter;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Component;
import org.springframework.web.bind.support.WebDataBinderFactory;
import org.springframework.web.context.request.NativeWebRequest;
import org.springframework.web.method.support.HandlerMethodArgumentResolver;
import org.springframework.web.method.support.ModelAndViewContainer;

import com.easyexchange.backend.common.ApiException;
import com.easyexchange.backend.user.User;

/**
 * The single place an account id from a client is turned into an
 * {@link Account}, and therefore the single place ownership is enforced.
 */
@Component
public class ActiveAccountArgumentResolver implements HandlerMethodArgumentResolver {

    public static final String HEADER = "X-Account-Id";

    private final AccountService accountService;

    public ActiveAccountArgumentResolver(AccountService accountService) {
        this.accountService = accountService;
    }

    @Override
    public boolean supportsParameter(MethodParameter parameter) {
        return parameter.hasParameterAnnotation(ActiveAccount.class)
                && Account.class.isAssignableFrom(parameter.getParameterType());
    }

    @Override
    public Object resolveArgument(
            MethodParameter parameter,
            ModelAndViewContainer mavContainer,
            NativeWebRequest webRequest,
            WebDataBinderFactory binderFactory) {

        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || !(auth.getPrincipal() instanceof User user)) {
            throw ApiException.unauthorized("Authentification requise.");
        }

        String raw = webRequest.getHeader(HEADER);
        if (raw == null || raw.isBlank()) {
            return accountService.primaryAccount(user);
        }

        long accountId;
        try {
            accountId = Long.parseLong(raw.trim());
        } catch (NumberFormatException e) {
            throw ApiException.badRequest("Compte invalide.");
        }

        Account account = accountService.ownedAccount(user, accountId);
        if (account.isArchived()) {
            throw ApiException.badRequest("Ce compte est clôturé.");
        }
        return account;
    }
}
