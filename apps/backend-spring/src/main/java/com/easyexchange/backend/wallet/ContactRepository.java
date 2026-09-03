package com.easyexchange.backend.wallet;

import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;

import com.easyexchange.backend.user.User;

public interface ContactRepository extends JpaRepository<Contact, Long> {
    List<Contact> findByOwnerOrderByNameAsc(User owner);

    Optional<Contact> findByOwnerAndPhone(User owner, String phone);

    void deleteByOwner(User owner);
}
