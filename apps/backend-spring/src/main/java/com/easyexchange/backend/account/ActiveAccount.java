package com.easyexchange.backend.account;

import java.lang.annotation.ElementType;
import java.lang.annotation.Retention;
import java.lang.annotation.RetentionPolicy;
import java.lang.annotation.Target;

/**
 * Injects the {@link Account} this request is acting on.
 *
 * <p>Resolved from the {@code X-Account-Id} header, falling back to the
 * caller's MAIN account when the header is absent — which is what keeps
 * every client written before sub-accounts existed working unchanged.
 *
 * <p>The ownership check lives in {@link ActiveAccountArgumentResolver} and
 * nowhere else. No controller should ever take an account id from a path or
 * a body and look it up itself; doing that is how you get an IDOR.
 */
@Target(ElementType.PARAMETER)
@Retention(RetentionPolicy.RUNTIME)
public @interface ActiveAccount {
}
