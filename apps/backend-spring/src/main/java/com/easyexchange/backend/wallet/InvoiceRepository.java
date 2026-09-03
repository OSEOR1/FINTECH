package com.easyexchange.backend.wallet;

import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;

import com.easyexchange.backend.user.User;

public interface InvoiceRepository extends JpaRepository<Invoice, Long> {
    List<Invoice> findByOwnerOrderByStatusAscDueDateAsc(User owner);

    Optional<Invoice> findByIdAndOwner(Long id, User owner);

    void deleteByOwner(User owner);
}
