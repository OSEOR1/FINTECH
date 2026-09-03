package com.easyexchange.backend.team;

import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.easyexchange.backend.common.ApiException;
import com.easyexchange.backend.team.dto.TeamMemberCreateRequest;
import com.easyexchange.backend.team.dto.TeamMemberResponse;
import com.easyexchange.backend.user.User;

import jakarta.validation.Valid;

@RestController
@RequestMapping("/api/team")
public class TeamMemberController {

    private final TeamMemberRepository teamMemberRepository;

    public TeamMemberController(TeamMemberRepository teamMemberRepository) {
        this.teamMemberRepository = teamMemberRepository;
    }

    @GetMapping("/")
    public List<TeamMemberResponse> list(@AuthenticationPrincipal User user) {
        return teamMemberRepository.findByOwnerOrderByCreatedAtDesc(user).stream().map(TeamMemberResponse::from).toList();
    }

    @PostMapping("/")
    @ResponseStatus(HttpStatus.CREATED)
    public TeamMemberResponse invite(@AuthenticationPrincipal User user, @Valid @RequestBody TeamMemberCreateRequest request) {
        TeamMember member = new TeamMember(user, request.name(), request.email(), request.role());
        return TeamMemberResponse.from(teamMemberRepository.save(member));
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void remove(@AuthenticationPrincipal User user, @PathVariable Long id) {
        TeamMember member = teamMemberRepository.findByIdAndOwner(id, user)
                .orElseThrow(() -> ApiException.notFound("Membre introuvable."));
        teamMemberRepository.delete(member);
    }
}
