package com.wxapp.common;

import com.wxapp.security.AuthUser;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;

public final class SecurityUtil {

  private SecurityUtil() {}

  public static AuthUser currentUser() {
    Authentication auth = SecurityContextHolder.getContext().getAuthentication();
    if (auth == null || !(auth.getPrincipal() instanceof AuthUser u)) {
      throw new BusinessException(401, "未登录");
    }
    return u;
  }
}
