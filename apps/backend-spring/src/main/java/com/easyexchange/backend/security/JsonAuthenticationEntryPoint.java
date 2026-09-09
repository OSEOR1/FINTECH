package com.easyexchange.backend.security;

import java.io.IOException;
import java.nio.charset.StandardCharsets;

import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.security.core.AuthenticationException;
import org.springframework.security.web.AuthenticationEntryPoint;
import org.springframework.stereotype.Component;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

/**
 * Answers an unauthenticated request with <b>401 and a JSON body</b>.
 *
 * <p>Spring Security's default for a stateless chain is an empty 403, which
 * is wrong twice over. 403 means "we know who you are and you still may
 * not"; a missing or expired token is 401, "we don't know who you are —
 * authenticate and try again". And the empty body left clients with nothing
 * to show, so the mobile app fell back to a generic "Une erreur est
 * survenue.".
 *
 * <p>The practical consequence was worse than the wording: the app refreshes
 * its access token when it sees a 401, so a 403 meant the refresh never
 * fired. Any session that outlived the one-hour access token was stranded on
 * an error screen with no way back except signing out — while a perfectly
 * good refresh token sat unused on the device.
 */
@Component
public class JsonAuthenticationEntryPoint implements AuthenticationEntryPoint {

    /**
     * Written literally rather than through an ObjectMapper: the payload is
     * a fixed string with nothing to escape, and hand-writing it keeps this
     * class from caring which Jackson generation is on the classpath —
     * Spring Boot 4 moved databind to {@code tools.jackson} while the
     * annotations stayed under {@code com.fasterxml}.
     */
    private static final byte[] BODY =
            "{\"detail\":\"Session expirée. Reconnectez-vous.\"}".getBytes(StandardCharsets.UTF_8);

    @Override
    public void commence(
            HttpServletRequest request,
            HttpServletResponse response,
            AuthenticationException authException) throws IOException {

        response.setStatus(HttpStatus.UNAUTHORIZED.value());
        response.setContentType(MediaType.APPLICATION_JSON_VALUE);
        response.setCharacterEncoding(StandardCharsets.UTF_8.name());
        response.setContentLength(BODY.length);
        response.getOutputStream().write(BODY);
    }
}
