package com.wxapp.controller;

import com.wxapp.common.ApiResult;
import com.wxapp.common.SecurityUtil;
import com.wxapp.dto.UpdateProfileRequest;
import com.wxapp.dto.UserBriefVo;
import com.wxapp.entity.SysUser;
import com.wxapp.mapper.SysUserMapper;
import jakarta.validation.Valid;
import java.util.HashMap;
import java.util.Map;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/me")
@RequiredArgsConstructor
public class UserController {
  private final SysUserMapper userMapper;

  @GetMapping
  public ApiResult<Map<String, Object>> me() {
    Long id = SecurityUtil.currentUser().getUserId();
    SysUser u = userMapper.selectById(id);
    Map<String, Object> m = new HashMap<>();
    m.put("user", new UserBriefVo(u.getId(), u.getUsername(), u.getNickname(), u.getAvatarUrl()));
    m.put("role", u.getRole());
    m.put("avatarUrl", u.getAvatarUrl());
    return ApiResult.ok(m);
  }

  @PutMapping("/profile")
  public ApiResult<Void> updateProfile(@Valid @RequestBody UpdateProfileRequest req) {
    Long id = SecurityUtil.currentUser().getUserId();
    SysUser u = userMapper.selectById(id);
    if (u == null) {
      return ApiResult.fail(404, "用户不存在");
    }
    if (req.getNickname() != null && !req.getNickname().trim().isEmpty()) {
      u.setNickname(req.getNickname().trim());
    }
    if (req.getAvatarUrl() != null) {
      u.setAvatarUrl(req.getAvatarUrl());
    }
    userMapper.updateById(u);
    return ApiResult.ok();
  }
}
