package com.easyexchange.backend.team.dto;

import com.easyexchange.backend.team.TeamMember;

public record TeamMemberResponse(
        Long id, String name, String email, String role, String initials, String status, java.time.Instant createdAt) {
    public static TeamMemberResponse from(TeamMember member) {
        return new TeamMemberResponse(
                member.getId(), member.getName(), member.getEmail(), member.getRole(), member.getInitials(),
                member.getStatus().name().toLowerCase(), member.getCreatedAt());
    }
}
