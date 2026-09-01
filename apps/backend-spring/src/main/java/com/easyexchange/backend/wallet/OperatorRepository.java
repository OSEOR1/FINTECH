package com.easyexchange.backend.wallet;

import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface OperatorRepository extends JpaRepository<Operator, Long> {
    List<Operator> findAllByOrderByNameAsc();

    Optional<Operator> findBySlug(String slug);

    @Query("select distinct o from Operator o left join fetch o.plans order by o.name asc")
    List<Operator> findAllWithPlans();
}
