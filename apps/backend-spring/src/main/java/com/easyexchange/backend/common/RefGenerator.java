package com.easyexchange.backend.common;

import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.concurrent.ThreadLocalRandom;

public final class RefGenerator {

    private static final DateTimeFormatter DATE_FORMAT = DateTimeFormatter.ofPattern("yyyyMMdd");

    private RefGenerator() {
    }

    public static String generate(String prefix) {
        String datePart = LocalDate.now().format(DATE_FORMAT);
        int random = ThreadLocalRandom.current().nextInt(10000, 100000);
        return "%s-%s-%d".formatted(prefix, datePart, random);
    }
}
