package com.wxapp.controller;

import com.wxapp.common.ApiResult;
import com.wxapp.dto.AuthResponse;
import com.wxapp.dto.LoginRequest;
import com.wxapp.dto.RegisterRequest;
import com.wxapp.service.AuthService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/auth")
@RequiredArgsConstructor
public class AuthController {
  private final AuthService authService;

  @PostMapping("/register")
  public ApiResult<AuthResponse> register(@Valid @RequestBody RegisterRequest req) {
    return ApiResult.ok(authService.register(req));
  }

  @PostMapping("/login")
  public ApiResult<AuthResponse> login(@Valid @RequestBody LoginRequest req) {
    return ApiResult.ok(authService.login(req));
  }
}
