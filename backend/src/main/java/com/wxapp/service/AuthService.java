package com.wxapp.service;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.wxapp.common.BusinessException;
import com.wxapp.dto.AuthResponse;
import com.wxapp.dto.LoginRequest;
import com.wxapp.dto.RegisterRequest;
import com.wxapp.entity.SysUser;
import com.wxapp.mapper.SysUserMapper;
import com.wxapp.security.JwtService;
import java.time.LocalDateTime;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

@Service
public class AuthService {
  private final SysUserMapper userMapper;
  private final PasswordEncoder passwordEncoder;
  private final JwtService jwtService;

  public AuthService(
      SysUserMapper userMapper, PasswordEncoder passwordEncoder, JwtService jwtService) {
    this.userMapper = userMapper;
    this.passwordEncoder = passwordEncoder;
    this.jwtService = jwtService;
  }

  public AuthResponse register(RegisterRequest req) {
    Long cnt =
        userMapper.selectCount(Wrappers.lambdaQuery(SysUser.class).eq(SysUser::getUsername, req.getUsername()));
    if (cnt > 0) {
      throw new BusinessException(400, "用户名已存在");
    }
    SysUser u = new SysUser();
    u.setUsername(req.getUsername());
    u.setPassword(passwordEncoder.encode(req.getPassword()));
    u.setNickname(req.getNickname());
    u.setRole("USER");
    u.setCreatedAt(LocalDateTime.now());
    userMapper.insert(u);
    String token = jwtService.createToken(u.getId(), u.getUsername(), u.getRole());
    return new AuthResponse(token, u.getId(), u.getUsername(), u.getNickname(), u.getRole());
  }

  public AuthResponse login(LoginRequest req) {
    SysUser u =
        userMapper.selectOne(
            Wrappers.lambdaQuery(SysUser.class).eq(SysUser::getUsername, req.getUsername()));
    if (u == null || !passwordEncoder.matches(req.getPassword(), u.getPassword())) {
      throw new BusinessException(401, "用户名或密码错误");
    }
    String token = jwtService.createToken(u.getId(), u.getUsername(), u.getRole());
    return new AuthResponse(token, u.getId(), u.getUsername(), u.getNickname(), u.getRole());
  }
}
