package com.easyexchange.backend.wallet.dto;

import com.easyexchange.backend.wallet.Contact;

public record ContactResponse(Long id, String name, String phone, String accountRef, String initials) {
    public static ContactResponse from(Contact contact) {
        return new ContactResponse(
                contact.getId(), contact.getName(), contact.getPhone(), contact.getAccountRef(),
                contact.getInitials());
    }
}
