package com.easyexchange.backend.team;

import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;

import com.easyexchange.backend.user.User;

public interface TeamMemberRepository extends JpaRepository<TeamMember, Long> {
    List<TeamMember> findByOwnerOrderByCreatedAtDesc(User owner);

    Optional<TeamMember> findByIdAndOwner(Long id, User owner);

    void deleteByOwner(User owner);
}
