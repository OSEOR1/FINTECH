package com.easyexchange.backend.wallet;

import java.util.List;

import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.easyexchange.backend.user.User;
import com.easyexchange.backend.wallet.dto.KycLevelResponse;

@RestController
@RequestMapping("/api/kyc-levels")
public class KycLevelController {

    private final KycLevelRepository kycLevelRepository;

    public KycLevelController(KycLevelRepository kycLevelRepository) {
        this.kycLevelRepository = kycLevelRepository;
    }

    @GetMapping("/")
    public List<KycLevelResponse> list(@AuthenticationPrincipal User user) {
        return kycLevelRepository.findAllByOrderByLevelAsc().stream()
                .map(level -> KycLevelResponse.from(level, user)).toList();
    }
}
