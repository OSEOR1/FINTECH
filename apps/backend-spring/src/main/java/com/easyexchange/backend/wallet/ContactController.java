package com.easyexchange.backend.wallet;

import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.easyexchange.backend.user.User;
import com.easyexchange.backend.wallet.dto.ContactCreateRequest;
import com.easyexchange.backend.wallet.dto.ContactResponse;

import jakarta.validation.Valid;

@RestController
@RequestMapping("/api/contacts")
public class ContactController {

    private final ContactRepository contactRepository;

    public ContactController(ContactRepository contactRepository) {
        this.contactRepository = contactRepository;
    }

    @GetMapping("/")
    public List<ContactResponse> list(@AuthenticationPrincipal User user) {
        return contactRepository.findByOwnerOrderByNameAsc(user).stream().map(ContactResponse::from).toList();
    }

    @PostMapping("/")
    @ResponseStatus(HttpStatus.CREATED)
    public ContactResponse create(@AuthenticationPrincipal User user, @Valid @RequestBody ContactCreateRequest request) {
        Contact contact = new Contact(user, request.name(), request.phone(), request.accountRef() == null ? "" : request.accountRef());
        return ContactResponse.from(contactRepository.save(contact));
    }
}
