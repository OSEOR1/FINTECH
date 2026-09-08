package com.easyexchange.backend.config;

import java.util.List;

import org.springframework.context.annotation.Configuration;
import org.springframework.web.method.support.HandlerMethodArgumentResolver;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

import com.easyexchange.backend.account.ActiveAccountArgumentResolver;

@Configuration
public class WebConfig implements WebMvcConfigurer {

    private final ActiveAccountArgumentResolver activeAccountArgumentResolver;

    public WebConfig(ActiveAccountArgumentResolver activeAccountArgumentResolver) {
        this.activeAccountArgumentResolver = activeAccountArgumentResolver;
    }

    @Override
    public void addArgumentResolvers(List<HandlerMethodArgumentResolver> resolvers) {
        resolvers.add(activeAccountArgumentResolver);
    }
}
