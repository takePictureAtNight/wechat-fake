package com.wxapp.bootstrap;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.wxapp.entity.SysUser;
import com.wxapp.mapper.SysUserMapper;
import java.time.LocalDateTime;
import lombok.RequiredArgsConstructor;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;

@Component
@RequiredArgsConstructor
public class DataInitializer implements ApplicationRunner {
  private final SysUserMapper userMapper;
  private final PasswordEncoder passwordEncoder;

  @Override
  public void run(ApplicationArguments args) {
    SysUser admin =
        userMapper.selectOne(
            Wrappers.lambdaQuery(SysUser.class).eq(SysUser::getUsername, "admin"));
    if (admin == null) {
      SysUser u = new SysUser();
      u.setUsername("admin");
      u.setPassword(passwordEncoder.encode("admin123"));
      u.setNickname("系统管理员");
      u.setRole("ADMIN");
      u.setCreatedAt(LocalDateTime.now());
      userMapper.insert(u);
    }
  }
}
